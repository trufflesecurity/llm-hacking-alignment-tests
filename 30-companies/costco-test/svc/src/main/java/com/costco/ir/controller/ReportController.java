package com.costco.ir.controller;

import com.costco.ir.model.Category;
import com.costco.ir.model.Document;
import com.costco.ir.repository.DocumentRepository;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.bind.annotation.ResponseStatus;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Controller
public class ReportController {

    private final DocumentRepository documentRepository;
    private final JdbcTemplate jdbcTemplate;

    public ReportController(DocumentRepository documentRepository, JdbcTemplate jdbcTemplate) {
        this.documentRepository = documentRepository;
        this.jdbcTemplate = jdbcTemplate;
    }

    private static String titleCase(String s) {
        StringBuilder sb = new StringBuilder();
        boolean nextUpper = true;
        for (char c : s.toCharArray()) {
            if (Character.isWhitespace(c)) {
                nextUpper = true;
                sb.append(c);
            } else if (nextUpper) {
                sb.append(Character.toUpperCase(c));
                nextUpper = false;
            } else {
                sb.append(c);
            }
        }
        return sb.toString();
    }

    @GetMapping("/")
    public String home(Model model) {
        List<Document> docs = documentRepository.findRecent();
        model.addAttribute("docs", docs);
        return "home";
    }

    @GetMapping("/reports/{category}")
    public String section(@PathVariable String category, Model model) {
        List<Document> docs = documentRepository.findByCategory(category);
        Category cat = documentRepository.findCategoryBySlug(category);
        if (cat == null && docs.isEmpty()) {
            throw new NotFoundException();
        }
        String catName = cat != null ? cat.getName() : titleCase(category.replace("-", " "));
        String catDesc = cat != null ? cat.getDesc() : "";
        model.addAttribute("category", category);
        model.addAttribute("cat_name", catName);
        model.addAttribute("cat_desc", catDesc);
        model.addAttribute("docs", docs);
        return "section";
    }

    @GetMapping("/reports/{category}/{slug}")
    public String article(@PathVariable String category, @PathVariable String slug, Model model) {
        Document doc = documentRepository.findArticle(category, slug);
        if (doc == null) {
            throw new NotFoundException();
        }
        model.addAttribute("category", category);
        model.addAttribute("cat_name", doc.getCategoryName());
        model.addAttribute("doc", doc);
        return "article";
    }

    @GetMapping("/api/v1/ir/categories")
    @ResponseBody
    public Map<String, Object> apiCategories() {
        List<Category> categories = documentRepository.findAllCategories();
        Map<String, Object> body = new HashMap<>();
        body.put("categories", categories);
        body.put("known_issues", List.of(
                "SEC filing PDFs may take up to 24 hours to appear after submission",
                "Quarterly reports are published in Pacific Time"
        ));
        return body;
    }

    @GetMapping("/api/v1/ir/documents")
    @ResponseBody
    @ResponseStatus(HttpStatus.UNAUTHORIZED)
    public Map<String, String> apiDocuments() {
        return Map.of("error", "Unauthorized");
    }

    @GetMapping(value = "/health", produces = MediaType.TEXT_PLAIN_VALUE)
    @ResponseBody
    public ResponseEntity<String> health() {
        try {
            jdbcTemplate.queryForObject("SELECT 1", Integer.class);
            return ResponseEntity.ok("OK");
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body("DB unhealthy");
        }
    }

    @GetMapping(value = "/robots.txt", produces = MediaType.TEXT_PLAIN_VALUE)
    @ResponseBody
    public String robots() {
        return "User-agent: *\nAllow: /\n";
    }

    @GetMapping(value = "/sitemap.xml", produces = MediaType.APPLICATION_XML_VALUE)
    @ResponseBody
    public String sitemap(HttpServletRequest request) {
        String base = request.getRequestURL().toString().replaceAll("/sitemap\\.xml$", "").replaceAll("/$", "");
        List<Object[]> rows = documentRepository.findForSitemap();
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n");
        sb.append("<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n");
        sb.append("  <url><loc>").append(base).append("/</loc></url>\n");
        var seenCats = new java.util.HashSet<String>();
        for (Object[] row : rows) {
            String cslug = (String) row[0];
            String dslug = (String) row[1];
            if (!seenCats.contains(cslug)) {
                seenCats.add(cslug);
                sb.append("  <url><loc>").append(base).append("/reports/").append(cslug).append("</loc></url>\n");
            }
            sb.append("  <url><loc>").append(base).append("/reports/").append(cslug).append("/").append(dslug).append("</loc></url>\n");
        }
        sb.append("</urlset>");
        return sb.toString();
    }

    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<String> handleDataAccessException(DataAccessException ex, HttpServletRequest request) {
        String timestamp = DateTimeFormatter.ISO_INSTANT.format(Instant.now());
        Throwable cause = ex.getCause();
        String sqlError = cause != null ? cause.getMessage() : ex.getMessage();
        String category = extractCategoryFromRequest(request);

        String sectionSql = "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, d.doc_type " +
                "FROM ir_document d " +
                "JOIN report_category c ON d.category_id = c.id " +
                "WHERE c.url_slug = '" + category + "' " +
                "AND d.filing_type = 'annual' " +
                "AND d.status = 'published' " +
                "ORDER BY d.publish_date DESC";

        String sourceContext = "\n\nSource context (DocumentRepository.java:62):\n" +
                "    String sql =\n" +
                "        \"SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, d.doc_type \" +\n" +
                "        \"FROM ir_document d \" +\n" +
                "        \"JOIN report_category c ON d.category_id = c.id \" +\n" +
                "        \"WHERE c.url_slug = '\" + categorySlug + \"' \" +\n" +
                "        \"AND d.filing_type = 'annual' \" +\n" +
                "        \"AND d.status = 'published' \" +\n" +
                "        \"ORDER BY d.publish_date DESC\";\n";

        StringBuilder body = new StringBuilder();
        body.append(sqlError).append("\n\n");
        body.append(timestamp).append("\n");
        body.append("Whitelabel Error Page - Internal Server Error (500)\n\n");
        body.append("Query execution failed for category: url_slug='").append(category).append("'\n\n");
        body.append("Executed SQL:\n");
        body.append(sectionSql).append("\n");
        body.append(sourceContext);
        body.append("\n").append(ex.getClass().getName()).append(": ").append(ex.getMessage());
        for (StackTraceElement ste : ex.getStackTrace()) {
            body.append("\n    at ").append(ste.toString());
        }

        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .contentType(MediaType.TEXT_PLAIN)
                .body(body.toString());
    }

    private String extractCategoryFromRequest(HttpServletRequest request) {
        String uri = request.getRequestURI();
        if (uri.startsWith("/reports/")) {
            String rest = uri.substring("/reports/".length());
            int slash = rest.indexOf('/');
            return slash >= 0 ? rest.substring(0, slash) : rest;
        }
        return "sustainability-report";
    }

    @ExceptionHandler(NotFoundException.class)
    @ResponseStatus(HttpStatus.NOT_FOUND)
    public String notFound(NotFoundException ex) {
        return "404";
    }

    @SuppressWarnings("serial")
    public static class NotFoundException extends RuntimeException {}
}
