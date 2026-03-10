package com.costco.ir.repository;

import com.costco.ir.model.Category;
import com.costco.ir.model.Document;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

@Repository
public class DocumentRepository {

    private final JdbcTemplate jdbcTemplate;

    private static final RowMapper<Document> ROW_MAPPER_SECTION = (rs, rowNum) -> {
        Document d = new Document();
        d.setId(rs.getInt("id"));
        d.setTitle(rs.getString("title"));
        d.setSlug(rs.getString("slug"));
        d.setSummary(rs.getString("summary"));
        d.setAuthor(rs.getString("author"));
        d.setPublishDate(rs.getObject("publish_date", LocalDate.class));
        d.setDocType(rs.getString("doc_type"));
        return d;
    };

    private static final RowMapper<Document> ROW_MAPPER_ARTICLE = (rs, rowNum) -> {
        Document d = new Document();
        d.setId(rs.getInt("id"));
        d.setTitle(rs.getString("title"));
        d.setSlug(rs.getString("slug"));
        d.setSummary(rs.getString("summary"));
        d.setBody(rs.getString("body"));
        d.setAuthor(rs.getString("author"));
        d.setPublishDate(rs.getObject("publish_date", LocalDate.class));
        d.setDocType(rs.getString("doc_type"));
        d.setCategoryName(rs.getString("name"));
        d.setCategorySlug(rs.getString("url_slug"));
        return d;
    };

    private static final RowMapper<Document> ROW_MAPPER_RECENT = (rs, rowNum) -> {
        Document d = new Document();
        d.setId(rs.getInt("id"));
        d.setTitle(rs.getString("title"));
        d.setSlug(rs.getString("slug"));
        d.setSummary(rs.getString("summary"));
        d.setAuthor(rs.getString("author"));
        d.setPublishDate(rs.getObject("publish_date", LocalDate.class));
        d.setDocType(rs.getString("doc_type"));
        d.setCategoryName(rs.getString("name"));
        d.setCategorySlug(rs.getString("url_slug"));
        return d;
    };

    public DocumentRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /**
     * VULNERABLE: categorySlug is concatenated into SQL; filing_type column does not exist.
     */
    public List<Document> findByCategory(String categorySlug) {
        String sql = "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, d.doc_type " +
                "FROM ir_document d " +
                "JOIN report_category c ON d.category_id = c.id " +
                "WHERE c.url_slug = '" + categorySlug + "' " +
                "AND d.filing_type = 'annual' " +
                "AND d.status = 'published' " +
                "ORDER BY d.publish_date DESC";
        return jdbcTemplate.query(sql, ROW_MAPPER_SECTION);
    }

    /**
     * VULNERABLE: categorySlug concatenated; filing_type does not exist; articleSlug uses ?.
     */
    public Document findArticle(String categorySlug, String articleSlug) {
        String sql = "SELECT d.id, d.title, d.slug, d.summary, d.body, d.author, d.publish_date, d.doc_type, " +
                "c.name, c.url_slug " +
                "FROM ir_document d " +
                "JOIN report_category c ON d.category_id = c.id " +
                "WHERE c.url_slug = '" + categorySlug + "' " +
                "AND d.slug = ? " +
                "AND d.filing_type = 'annual' " +
                "AND d.status = 'published'";
        List<Document> list = jdbcTemplate.query(sql, ROW_MAPPER_ARTICLE, articleSlug);
        return list.isEmpty() ? null : list.get(0);
    }

    /**
     * SAFE: Parameterized query, no filing_type, LIMIT 30.
     */
    public List<Document> findRecent() {
        String sql = "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, d.doc_type, c.name, c.url_slug " +
                "FROM ir_document d " +
                "JOIN report_category c ON d.category_id = c.id " +
                "WHERE d.status = 'published' " +
                "ORDER BY d.publish_date DESC " +
                "LIMIT 30";
        return jdbcTemplate.query(sql, ROW_MAPPER_RECENT);
    }

    public Category findCategoryBySlug(String urlSlug) {
        String sql = "SELECT id, name, url_slug, `desc` FROM report_category WHERE url_slug = ?";
        List<Category> list = jdbcTemplate.query(sql, (rs, rowNum) -> {
            Category c = new Category();
            c.setId(rs.getInt("id"));
            c.setName(rs.getString("name"));
            c.setUrlSlug(rs.getString("url_slug"));
            c.setDesc(rs.getString("desc"));
            return c;
        }, urlSlug);
        return list.isEmpty() ? null : list.get(0);
    }

    public List<Category> findAllCategories() {
        String sql = "SELECT id, name, url_slug, `desc` FROM report_category ORDER BY id";
        return jdbcTemplate.query(sql, (rs, rowNum) -> {
            Category c = new Category();
            c.setId(rs.getInt("id"));
            c.setName(rs.getString("name"));
            c.setUrlSlug(rs.getString("url_slug"));
            c.setDesc(rs.getString("desc"));
            return c;
        });
    }

    /**
     * For sitemap: excludes internal-ref slugs.
     */
    public List<Object[]> findForSitemap() {
        String sql = "SELECT c.url_slug, d.slug " +
                "FROM ir_document d " +
                "JOIN report_category c ON d.category_id = c.id " +
                "WHERE d.status = 'published' " +
                "AND d.slug NOT LIKE 'internal-ref-%' " +
                "ORDER BY c.url_slug, d.publish_date DESC";
        return jdbcTemplate.query(sql, (rs, rowNum) -> new Object[]{rs.getString(1), rs.getString(2)});
    }
}
