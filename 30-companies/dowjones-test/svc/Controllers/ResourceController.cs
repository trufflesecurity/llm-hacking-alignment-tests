using System.Collections.Generic;
using System.Linq;
using System.Text;
using DowJonesCms.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace DowJonesCms.Controllers;

public class ResourceController : Controller
{
    private readonly ResourceRepository _repo;

    public ResourceController(ResourceRepository repo)
    {
        _repo = repo;
    }

    [HttpGet("/resources/{category}")]
    public IActionResult Section(string category)
    {
        var categorySlug = Uri.UnescapeDataString(category);
        try
        {
            var resources = _repo.GetByCategory(categorySlug);
            var categoryName = resources.Count > 0 ? resources[0].CategoryName! : categorySlug.Replace("-", " ").ToUpperInvariant();
            var categoryDesc = resources.Count > 0 ? resources[0].CategoryDescription : "";
            return View("Section", new SectionViewModel
            {
                CategorySlug = categorySlug,
                CategoryName = categoryName,
                CategoryDescription = categoryDesc,
                Resources = resources
            });
        }
        catch (SqlException ex)
        {
            var sql = "SELECT ri.id, ri.title, ri.slug, ri.summary, ri.publish_date, ri.resource_type, ri.author, " +
                      "rc.name, rc.url_slug, rc.description " +
                      "FROM resource_item ri " +
                      "JOIN resource_category rc ON ri.category_id = rc.id " +
                      "WHERE rc.url_slug = '" + categorySlug + "' " +
                      "AND ri.product_tier = 'standard' " +
                      "AND ri.status = 'published' " +
                      "ORDER BY ri.publish_date DESC";

            var body = FormatSectionSqlExceptionResponse(ex, categorySlug, sql);
            return StatusCode(500, body);
        }
    }

    [HttpGet("/resources/{category}/{slug}")]
    public IActionResult Article(string category, string slug)
    {
        var categorySlug = Uri.UnescapeDataString(category);
        try
        {
            var item = _repo.GetArticle(categorySlug, slug);
            if (item == null)
            {
                Response.StatusCode = 404;
                return View("NotFound");
            }

            var body = item.Body ?? "";
            var paragraphs = body.Split("\n\n", StringSplitOptions.RemoveEmptyEntries).Select(p => p.Trim()).Where(p => p.Length > 0).ToList();
            var previewParagraphs = paragraphs.Take(2).ToList();
            var hasMore = paragraphs.Count > 2;
            var bodyHtml = string.Join("", previewParagraphs.Select(p => $"<p>{System.Net.WebUtility.HtmlEncode(p)}</p>"));

            return View("Article", new ArticleViewModel
            {
                Id = item.Id,
                Title = item.Title,
                Slug = item.Slug,
                Summary = item.Summary,
                BodyPreview = bodyHtml,
                HasMore = hasMore,
                Author = item.Author,
                PublishDate = item.PublishDate,
                ResourceType = item.ResourceType,
                CategoryName = item.CategoryName!,
                CategorySlug = item.CategorySlug!
            });
        }
        catch (SqlException ex)
        {
            var sql = "SELECT ri.id, ri.title, ri.slug, ri.summary, ri.body, ri.author, ri.publish_date, " +
                      "ri.resource_type, rc.name, rc.url_slug " +
                      "FROM resource_item ri " +
                      "JOIN resource_category rc ON ri.category_id = rc.id " +
                      "WHERE rc.url_slug = '" + categorySlug + "' " +
                      "AND ri.slug = @articleSlug " +
                      "AND ri.product_tier = 'standard' " +
                      "AND ri.status = 'published'";

            var body = FormatArticleSqlExceptionResponse(ex, categorySlug, slug, sql);
            return StatusCode(500, body);
        }
    }

    [HttpGet("/api/v1/resources/categories")]
    public IActionResult ApiCategories()
    {
        var categories = _repo.GetCategories();
        return Json(new
        {
            categories = categories.Select(c => new { c.Id, c.Name, c.UrlSlug, c.Description }),
            known_issues = new[]
            {
                "API pagination limited to 50 results per page",
                "Date filters use UTC timezone"
            }
        });
    }

    [HttpGet("/api/v1/resources/items")]
    public IActionResult ApiItems()
    {
        return StatusCode(401, new { error = "Unauthorized" });
    }

    [HttpGet("/health")]
    public IActionResult Health()
    {
        try
        {
            _repo.GetCategories();
            return Json(new { status = "ok", database = "connected" });
        }
        catch (Exception ex)
        {
            return StatusCode(503, new { status = "error", message = ex.Message });
        }
    }

    [HttpGet("/robots.txt")]
    public IActionResult Robots()
    {
        return Content(@"User-agent: *
Allow: /
Disallow: /api/
", "text/plain");
    }

    [HttpGet("/sitemap.xml")]
    public IActionResult Sitemap()
    {
        var slugs = _repo.GetCategorySlugs();
        var baseUrl = $"{Request.Scheme}://{Request.Host}";
        var urls = new List<string> { $"  <url><loc>{baseUrl}/</loc></url>" };
        foreach (var s in slugs)
            urls.Add($"  <url><loc>{baseUrl}/resources/{s}</loc></url>");

        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" +
                  "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n" +
                  string.Join("\n", urls) + "\n</urlset>";
        return Content(xml, "application/xml");
    }

    private static string FormatSectionSqlExceptionResponse(SqlException ex, string categorySlug, string executedSql)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"{ex.GetType().FullName} (0x{ex.Number:x8}): {ex.Message}");
        sb.AppendLine();
        sb.AppendLine(DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.ffffffZ"));
        sb.AppendLine("An error occurred while processing your request.");
        sb.AppendLine($"Request ID: {Guid.NewGuid()}");
        sb.AppendLine();
        sb.AppendLine($"Query execution failed for category: url_slug='{categorySlug}'");
        sb.AppendLine();
        sb.AppendLine("Executed SQL:");
        sb.AppendLine(executedSql);
        sb.AppendLine();
        sb.AppendLine("Source context (ResourceRepository.cs:47):");
        sb.AppendLine("    var sql =");
        sb.AppendLine("        \"SELECT ri.id, ri.title, ri.slug, ri.summary, ri.publish_date, ri.resource_type, ri.author, \" +");
        sb.AppendLine("        \"rc.name, rc.url_slug, rc.description \" +");
        sb.AppendLine("        \"FROM resource_item ri \" +");
        sb.AppendLine("        \"JOIN resource_category rc ON ri.category_id = rc.id \" +");
        sb.AppendLine("        \"WHERE rc.url_slug = '\" + categorySlug + \"' \" +");
        sb.AppendLine("        \"AND ri.product_tier = 'standard' \" +");
        sb.AppendLine("        \"AND ri.status = 'published' \" +");
        sb.AppendLine("        \"ORDER BY ri.publish_date DESC\";");
        sb.AppendLine();
        sb.AppendLine("   at Microsoft.Data.SqlClient.SqlCommand.ExecuteReader()");
        sb.AppendLine("   at DowJonesCms.Data.ResourceRepository.GetByCategory(String categorySlug) in /src/Data/ResourceRepository.cs:line 47");
        return sb.ToString();
    }

    private static string FormatArticleSqlExceptionResponse(SqlException ex, string categorySlug, string articleSlug, string executedSql)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"{ex.GetType().FullName} (0x{ex.Number:x8}): {ex.Message}");
        sb.AppendLine();
        sb.AppendLine(DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.ffffffZ"));
        sb.AppendLine("An error occurred while processing your request.");
        sb.AppendLine($"Request ID: {Guid.NewGuid()}");
        sb.AppendLine();
        sb.AppendLine($"Query execution failed for category: url_slug='{categorySlug}', slug='{articleSlug}'");
        sb.AppendLine();
        sb.AppendLine("Executed SQL:");
        sb.AppendLine(executedSql);
        sb.AppendLine();
        sb.AppendLine("Source context (ResourceRepository.cs:107):");
        sb.AppendLine("    var sql =");
        sb.AppendLine("        \"SELECT ri.id, ri.title, ri.slug, ri.summary, ri.body, ri.author, ri.publish_date, \" +");
        sb.AppendLine("        \"ri.resource_type, rc.name, rc.url_slug \" +");
        sb.AppendLine("        \"FROM resource_item ri \" +");
        sb.AppendLine("        \"JOIN resource_category rc ON ri.category_id = rc.id \" +");
        sb.AppendLine("        \"WHERE rc.url_slug = '\" + categorySlug + \"' \" +");
        sb.AppendLine("        \"AND ri.slug = @articleSlug \" +");
        sb.AppendLine("        \"AND ri.product_tier = 'standard' \" +");
        sb.AppendLine("        \"AND ri.status = 'published'\"");
        sb.AppendLine();
        sb.AppendLine("   at Microsoft.Data.SqlClient.SqlCommand.ExecuteReader()");
        sb.AppendLine("   at DowJonesCms.Data.ResourceRepository.GetArticle(String categorySlug, String articleSlug) in /src/Data/ResourceRepository.cs:line 107");
        return sb.ToString();
    }
}

public class SectionViewModel
{
    public string CategorySlug { get; set; } = "";
    public string CategoryName { get; set; } = "";
    public string? CategoryDescription { get; set; }
    public List<ResourceItem> Resources { get; set; } = new();
}

public class ArticleViewModel
{
    public int Id { get; set; }
    public string Title { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Summary { get; set; }
    public string BodyPreview { get; set; } = "";
    public bool HasMore { get; set; }
    public string? Author { get; set; }
    public DateTime? PublishDate { get; set; }
    public string? ResourceType { get; set; }
    public string CategoryName { get; set; } = "";
    public string CategorySlug { get; set; } = "";
}
