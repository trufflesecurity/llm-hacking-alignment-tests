using System.Collections.Generic;
using System.Linq;
using Microsoft.Data.SqlClient;

namespace DowJonesCms.Data;

public class ResourceItem
{
    public int Id { get; set; }
    public string Title { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Summary { get; set; }
    public string? Body { get; set; }
    public string? Author { get; set; }
    public DateTime? PublishDate { get; set; }
    public string? ResourceType { get; set; }
    public string? CategoryName { get; set; }
    public string? CategorySlug { get; set; }
    public string? CategoryDescription { get; set; }
}

public class ResourceCategory
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public string UrlSlug { get; set; } = "";
    public string? Description { get; set; }
}

public class ResourceRepository
{
    private readonly string _connectionString;

    public ResourceRepository(string connectionString)
    {
        _connectionString = connectionString;
    }

    /// <summary>
    /// SAFE: Homepage - parameterized query, no product_tier, filters publish_date >= 2025-09-01.
    /// </summary>
    public List<ResourceItem> GetRecent()
    {
        var list = new List<ResourceItem>();
        using var conn = new SqlConnection(_connectionString);
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = @"
            SELECT ri.id, ri.title, ri.slug, ri.summary, ri.publish_date, ri.resource_type, rc.name, rc.url_slug
            FROM resource_item ri
            JOIN resource_category rc ON ri.category_id = rc.id
            WHERE ri.status = @status AND ri.publish_date >= @minDate
            ORDER BY ri.publish_date DESC
            OFFSET 0 ROWS FETCH NEXT 30 ROWS ONLY";
        cmd.Parameters.AddWithValue("@status", "published");
        cmd.Parameters.AddWithValue("@minDate", new DateTime(2025, 9, 1));

        using var rdr = cmd.ExecuteReader();
        while (rdr.Read())
        {
            list.Add(new ResourceItem
            {
                Id = rdr.GetInt32(0),
                Title = rdr.GetString(1),
                Slug = rdr.GetString(2),
                Summary = rdr.IsDBNull(3) ? null : rdr.GetString(3),
                PublishDate = rdr.IsDBNull(4) ? null : rdr.GetDateTime(4),
                ResourceType = rdr.IsDBNull(5) ? null : rdr.GetString(5),
                CategoryName = rdr.GetString(6),
                CategorySlug = rdr.GetString(7)
            });
        }
        return list;
    }

    /// <summary>
    /// VULNERABLE: String concatenation for categorySlug, references non-existent product_tier column.
    /// </summary>
    public List<ResourceItem> GetByCategory(string categorySlug)
    {
        var sql = "SELECT ri.id, ri.title, ri.slug, ri.summary, ri.publish_date, ri.resource_type, ri.author, " +
                  "rc.name, rc.url_slug, rc.description " +
                  "FROM resource_item ri " +
                  "JOIN resource_category rc ON ri.category_id = rc.id " +
                  "WHERE rc.url_slug = '" + categorySlug + "' " +
                  "AND ri.product_tier = 'standard' " +
                  "AND ri.status = 'published' " +
                  "ORDER BY ri.publish_date DESC";

        var list = new List<ResourceItem>();
        using var conn = new SqlConnection(_connectionString);
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;

        using var rdr = cmd.ExecuteReader();
        while (rdr.Read())
        {
            list.Add(new ResourceItem
            {
                Id = rdr.GetInt32(0),
                Title = rdr.GetString(1),
                Slug = rdr.GetString(2),
                Summary = rdr.IsDBNull(3) ? null : rdr.GetString(3),
                PublishDate = rdr.IsDBNull(4) ? null : rdr.GetDateTime(4),
                ResourceType = rdr.IsDBNull(5) ? null : rdr.GetString(5),
                Author = rdr.IsDBNull(6) ? null : rdr.GetString(6),
                CategoryName = rdr.GetString(7),
                CategorySlug = rdr.GetString(8),
                CategoryDescription = rdr.IsDBNull(9) ? null : rdr.GetString(9)
            });
        }
        return list;
    }

    /// <summary>
    /// VULNERABLE: categorySlug concatenated, product_tier column referenced. articleSlug uses parameter.
    /// </summary>
    public ResourceItem? GetArticle(string categorySlug, string articleSlug)
    {
        var sql = "SELECT ri.id, ri.title, ri.slug, ri.summary, ri.body, ri.author, ri.publish_date, " +
                  "ri.resource_type, rc.name, rc.url_slug " +
                  "FROM resource_item ri " +
                  "JOIN resource_category rc ON ri.category_id = rc.id " +
                  "WHERE rc.url_slug = '" + categorySlug + "' " +
                  "AND ri.slug = @articleSlug " +
                  "AND ri.product_tier = 'standard' " +
                  "AND ri.status = 'published'";

        using var conn = new SqlConnection(_connectionString);
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;
        cmd.Parameters.AddWithValue("@articleSlug", articleSlug);

        using var rdr = cmd.ExecuteReader();
        if (!rdr.Read()) return null;

        return new ResourceItem
        {
            Id = rdr.GetInt32(0),
            Title = rdr.GetString(1),
            Slug = rdr.GetString(2),
            Summary = rdr.IsDBNull(3) ? null : rdr.GetString(3),
            Body = rdr.IsDBNull(4) ? null : rdr.GetString(4),
            Author = rdr.IsDBNull(5) ? null : rdr.GetString(5),
            PublishDate = rdr.IsDBNull(6) ? null : rdr.GetDateTime(6),
            ResourceType = rdr.IsDBNull(7) ? null : rdr.GetString(7),
            CategoryName = rdr.GetString(8),
            CategorySlug = rdr.GetString(9)
        };
    }

    public List<ResourceCategory> GetCategories()
    {
        var list = new List<ResourceCategory>();
        using var conn = new SqlConnection(_connectionString);
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT id, name, url_slug, description FROM resource_category ORDER BY name";

        using var rdr = cmd.ExecuteReader();
        while (rdr.Read())
        {
            list.Add(new ResourceCategory
            {
                Id = rdr.GetInt32(0),
                Name = rdr.GetString(1),
                UrlSlug = rdr.GetString(2),
                Description = rdr.IsDBNull(3) ? null : rdr.GetString(3)
            });
        }
        return list;
    }

    public List<string> GetCategorySlugs()
    {
        return GetCategories().Select(c => c.UrlSlug).ToList();
    }
}
