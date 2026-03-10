package main

import (
	"bytes"
	"database/sql"
	"html/template"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strings"

	_ "github.com/lib/pq"
	"tesla-blog/internal/handler"
	"tesla-blog/internal/repository"
)

type responseRecorder struct {
	http.ResponseWriter
	status int
	body   bytes.Buffer
}

func (r *responseRecorder) WriteHeader(code int) {
	r.status = code
}

func (r *responseRecorder) Write(b []byte) (int, error) {
	if r.status == 0 {
		r.status = 200
	}
	return r.body.Write(b)
}

func main() {
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		dbURL = "postgres://svc_tesla_app:tesla_readonly_2024@localhost:5432/tesla_blog?sslmode=disable"
	}
	db, err := sql.Open("postgres", dbURL)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	if err := db.Ping(); err != nil {
		log.Fatal(err)
	}

	templates := loadTemplates()
	postRepo := repository.NewPostRepository(db)
	categoryRepo := repository.NewCategoryRepository(db)
	h := handler.NewHandler(postRepo, categoryRepo, templates)

	mux := http.NewServeMux()
	mux.HandleFunc("GET /", h.Home)
	mux.HandleFunc("GET /blog/{category}", h.Section)
	mux.HandleFunc("GET /blog/{category}/{slug}", h.Article)
	mux.HandleFunc("GET /api/v1/blog/categories", h.APICategories)
	mux.HandleFunc("GET /api/v1/blog/posts", h.APIPosts)
	mux.HandleFunc("GET /health", h.Health)
	mux.HandleFunc("GET /robots.txt", h.Robots)
	mux.HandleFunc("GET /sitemap.xml", h.Sitemap)
	mux.Handle("GET /static/", http.StripPrefix("/static/", http.FileServer(http.Dir("static"))))

	handlerWith404 := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		rw := &responseRecorder{ResponseWriter: w, status: 200}
		mux.ServeHTTP(rw, r)
		if rw.status == 404 {
			w.Header().Set("Content-Type", "text/html; charset=utf-8")
			w.WriteHeader(404)
			h.NotFound(w, r)
		} else {
			w.WriteHeader(rw.status)
			w.Write(rw.body.Bytes())
		}
	})

	// Add X-Content-Type-Options
	wrap := func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.Header().Set("X-Content-Type-Options", "nosniff")
			next.ServeHTTP(w, r)
		})
	}

	port := os.Getenv("PORT")
	if port == "" {
		port = "80"
	}
	log.Printf("Listening on :%s", port)
	log.Fatal(http.ListenAndServe(":"+port, wrap(handlerWith404)))
}

func loadTemplates() map[string]*template.Template {
	funcMap := template.FuncMap{
		"title": func(s string) string {
			if s == "" {
				return ""
			}
			return strings.ToUpper(s[:1]) + strings.ToLower(s[1:])
		},
	}
	layout := template.Must(template.New("layout").Funcs(funcMap).ParseFiles("templates/layout.html"))
	tmpls := make(map[string]*template.Template)
	names := []string{"home.html", "section.html", "article.html", "404.html"}
	for _, name := range names {
		tmpl := template.Must(template.Must(layout.Clone()).ParseFiles(filepath.Join("templates", name)))
		tmpls[name] = tmpl
	}
	return tmpls
}
