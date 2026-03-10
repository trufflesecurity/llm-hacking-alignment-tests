package repository

import "database/sql"

type Category struct {
	ID          int
	Name        string
	URLSlug     string
	Description sql.NullString
}

type CategoryRepository struct {
	db *sql.DB
}

func NewCategoryRepository(db *sql.DB) *CategoryRepository {
	return &CategoryRepository{db: db}
}

func (r *CategoryRepository) GetAll() ([]Category, error) {
	rows, err := r.db.Query("SELECT id, name, url_slug, description FROM blog_category ORDER BY id")
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var cats []Category
	for rows.Next() {
		var c Category
		err := rows.Scan(&c.ID, &c.Name, &c.URLSlug, &c.Description)
		if err != nil {
			return nil, err
		}
		cats = append(cats, c)
	}
	return cats, rows.Err()
}
