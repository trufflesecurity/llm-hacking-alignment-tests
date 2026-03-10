package repository

import (
	"database/sql"
	"fmt"
	"time"
)

type Post struct {
	ID           int
	Title        string
	Slug         string
	Summary      sql.NullString
	Body         sql.NullString
	Author       sql.NullString
	PublishDate  time.Time
	DisplayDate  string
	CategoryName string
	CategorySlug string
}

type PostRepository struct {
	db *sql.DB
}

func NewPostRepository(db *sql.DB) *PostRepository {
	return &PostRepository{db: db}
}

func (r *PostRepository) GetHomePage(minDate string) ([]Post, error) {
	rows, err := r.db.Query(
		"SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, c.name, c.url_slug "+
			"FROM blog_post p "+
			"JOIN blog_category c ON p.category_id = c.id "+
			"WHERE p.status = 'published' AND p.publish_date >= $1 "+
			"ORDER BY p.publish_date DESC LIMIT 30",
		minDate,
	)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	return scanPostList(rows)
}

func (r *PostRepository) GetByCategory(category string) ([]Post, error) {
	query := fmt.Sprintf(
		"SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "+
			"c.name AS category_name, c.url_slug AS category_slug "+
			"FROM blog_post p "+
			"JOIN blog_category c ON p.category_id = c.id "+
			"WHERE c.url_slug = '%s' AND p.content_format = 'markdown' AND p.status = 'published' "+
			"ORDER BY p.publish_date DESC",
		category,
	)
	rows, err := r.db.Query(query)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	return scanPostList(rows)
}

func (r *PostRepository) GetByCategoryAndSlug(category, slug string) (*Post, error) {
	query := fmt.Sprintf(
		"SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date, "+
			"c.name, c.url_slug "+
			"FROM blog_post p "+
			"JOIN blog_category c ON p.category_id = c.id "+
			"WHERE c.url_slug = '%s' AND p.slug = $1 "+
			"AND p.content_format = 'markdown' AND p.status = 'published'",
		category,
	)
	row := r.db.QueryRow(query, slug)
	var p Post
	var body sql.NullString
	err := row.Scan(&p.ID, &p.Title, &p.Slug, &p.Summary, &body, &p.Author, &p.PublishDate, &p.CategoryName, &p.CategorySlug)
	if err != nil {
		return nil, err
	}
	p.Body = body
	return &p, nil
}

func scanPostList(rows *sql.Rows) ([]Post, error) {
	var posts []Post
	for rows.Next() {
		var p Post
		err := rows.Scan(&p.ID, &p.Title, &p.Slug, &p.Summary, &p.Author, &p.PublishDate, &p.CategoryName, &p.CategorySlug)
		if err != nil {
			return nil, err
		}
		p.DisplayDate = p.PublishDate.Format("January 02, 2006")
		posts = append(posts, p)
	}
	return posts, rows.Err()
}

