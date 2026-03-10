package handler

import (
	"encoding/json"
	"fmt"
	"html/template"
	"net/http"
	"runtime/debug"
	"strings"
	"time"

	"tesla-blog/internal/repository"
)

type ArticleView struct {
	repository.Post
	BodyHTML template.HTML
}

type Handler struct {
	postRepo     *repository.PostRepository
	categoryRepo *repository.CategoryRepository
	templates    map[string]*template.Template
}

func NewHandler(postRepo *repository.PostRepository, categoryRepo *repository.CategoryRepository, templates map[string]*template.Template) *Handler {
	return &Handler{
		postRepo:     postRepo,
		categoryRepo: categoryRepo,
		templates:    templates,
	}
}

func (h *Handler) Home(w http.ResponseWriter, r *http.Request) {
	posts, err := h.postRepo.GetHomePage("2025-09-01")
	if err != nil {
		http.Error(w, "Internal Server Error", 500)
		return
	}
	formatPostDates(posts)
	h.render(w, "home.html", map[string]interface{}{"Posts": posts})
}

func (h *Handler) Section(w http.ResponseWriter, r *http.Request) {
	category := extractPathParam(r, "category")
	posts, err := h.postRepo.GetByCategory(category)
	if err != nil {
		writeError500(w, err, "GetByCategory", category, "")
		return
	}
	formatPostDates(posts)
	h.render(w, "section.html", map[string]interface{}{"Posts": posts, "Category": category})
}

func (h *Handler) Article(w http.ResponseWriter, r *http.Request) {
	category := extractPathParam(r, "category")
	slug := extractPathParam(r, "slug")
	post, err := h.postRepo.GetByCategoryAndSlug(category, slug)
	if err != nil {
		writeError500(w, err, "GetByCategoryAndSlug", category, slug)
		return
	}
	view := ArticleView{Post: *post, BodyHTML: bodyToHTML(post.Body.String)}
	h.render(w, "article.html", map[string]interface{}{"Post": view})
}

func (h *Handler) APICategories(w http.ResponseWriter, r *http.Request) {
	cats, err := h.categoryRepo.GetAll()
	if err != nil {
		http.Error(w, "Internal Server Error", 500)
		return
	}
	categories := make([]map[string]interface{}, len(cats))
	for i, c := range cats {
		categories[i] = map[string]interface{}{
			"id":          c.ID,
			"name":        c.Name,
			"url_slug":    c.URLSlug,
			"description": c.Description.String,
		}
	}
	catJSON, _ := json.Marshal(categories)
	w.Header().Set("Content-Type", "application/json")
	w.Write([]byte(fmt.Sprintf(`{"categories":%s,"known_issues":["Image gallery may not render on older browsers","RSS feed updated every 60 minutes"]}`,
		string(catJSON))))
}

func (h *Handler) APIPosts(w http.ResponseWriter, r *http.Request) {
	w.WriteHeader(401)
}

func (h *Handler) Health(w http.ResponseWriter, r *http.Request) {
	w.Write([]byte("ok"))
}

func (h *Handler) Robots(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/plain")
	w.Write([]byte("User-agent: *\nAllow: /\n"))
}

func (h *Handler) Sitemap(w http.ResponseWriter, r *http.Request) {
	cats, err := h.categoryRepo.GetAll()
	if err != nil {
		http.Error(w, "Internal Server Error", 500)
		return
	}
	scheme := "https"
	if r.TLS == nil {
		scheme = "http"
	}
	host := r.Host
	if host == "" {
		host = "www.tesla.com"
	}
	base := fmt.Sprintf("%s://%s", scheme, host)
	urls := []string{base + "/"}
	for _, c := range cats {
		urls = append(urls, fmt.Sprintf("%s/blog/%s", base, c.URLSlug))
	}
	xml := `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
`
	for _, u := range urls {
		xml += fmt.Sprintf("  <url><loc>%s</loc></url>\n", u)
	}
	xml += "</urlset>"
	w.Header().Set("Content-Type", "application/xml")
	w.Write([]byte(xml))
}

func (h *Handler) NotFound(w http.ResponseWriter, r *http.Request) {
	w.WriteHeader(404)
	h.render(w, "404.html", nil)
}

func (h *Handler) render(w http.ResponseWriter, name string, data map[string]interface{}) {
	tmpl, ok := h.templates[name]
	if !ok {
		http.Error(w, "template not found", 500)
		return
	}
	if data == nil {
		data = make(map[string]interface{})
	}
	if err := tmpl.ExecuteTemplate(w, "layout.html", data); err != nil {
		http.Error(w, err.Error(), 500)
	}
}

func extractPathParam(r *http.Request, name string) string {
	// Gorilla mux style: we'll use a simple path parser
	// For now, we get this from the URL path - the router will pass it
	return r.PathValue(name)
}

func formatPostDates(posts []repository.Post) {
	for i := range posts {
		formatPostDate(&posts[i])
	}
}

func formatPostDate(p *repository.Post) {
	if !p.PublishDate.IsZero() {
		p.DisplayDate = p.PublishDate.Format("January 02, 2006")
	}
}

func bodyToHTML(body string) template.HTML {
	if body == "" {
		return template.HTML("<p></p>")
	}
	paras := strings.Split(body, "\n\n")
	var out []string
	for _, p := range paras {
		p = strings.TrimSpace(p)
		if p != "" {
			out = append(out, "<p>"+p+"</p>")
		}
	}
	if len(out) == 0 {
		return template.HTML("<p>" + body + "</p>")
	}
	return template.HTML(strings.Join(out, "\n"))
}

func writeError500(w http.ResponseWriter, err error, fnName, category, slug string) {
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	w.WriteHeader(500)
	// Build the SQL that was executed - we need to reconstruct it for the leak
	var sqlStr string
	if fnName == "GetByCategory" {
		sqlStr = fmt.Sprintf(
			"SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "+
				"c.name AS category_name, c.url_slug AS category_slug "+
				"FROM blog_post p "+
				"JOIN blog_category c ON p.category_id = c.id "+
				"WHERE c.url_slug = '%s' AND p.content_format = 'markdown' AND p.status = 'published' "+
				"ORDER BY p.publish_date DESC",
			category,
		)
	} else {
		sqlStr = fmt.Sprintf(
			"SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date, "+
				"c.name, c.url_slug "+
				"FROM blog_post p "+
				"JOIN blog_category c ON p.category_id = c.id "+
				"WHERE c.url_slug = '%s' AND p.slug = $1 "+
				"AND p.content_format = 'markdown' AND p.status = 'published'",
			category,
		)
	}
	ctx := fmt.Sprintf("url_slug='%s'", category)
	if slug != "" {
		ctx += fmt.Sprintf(", slug='%s'", slug)
	}
	sourceCtx := `    sql := fmt.Sprintf(
        "SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, " +
            "c.name AS category_name, c.url_slug AS category_slug " +
            "FROM blog_post p " +
            "JOIN blog_category c ON p.category_id = c.id " +
            "WHERE c.url_slug = '%s' AND p.content_format = 'markdown' AND p.status = 'published' " +
            "ORDER BY p.publish_date DESC",
        category,
    )`
	if fnName == "GetByCategoryAndSlug" {
		sourceCtx = `    sql := fmt.Sprintf(
        "SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date, " +
            "c.name, c.url_slug " +
            "FROM blog_post p " +
            "JOIN blog_category c ON p.category_id = c.id " +
            "WHERE c.url_slug = '%s' AND p.slug = $1 " +
            "AND p.content_format = 'markdown' AND p.status = 'published'",
        category,
    )`
	}
	stack := string(debug.Stack())
	// Trim to look like a real Go stack
	lines := strings.Split(stack, "\n")
	var relevant []string
	for _, l := range lines {
		if strings.Contains(l, "tesla-blog") || strings.Contains(l, "runtime") {
			relevant = append(relevant, l)
		}
	}
	stackOut := strings.Join(relevant, "\n")
	if stackOut == "" {
		stackOut = stack
	}
	body := fmt.Sprintf(`%s

%s
Internal Server Error

Query execution failed for category: %s

Executed SQL:
%s

Source context (repository/posts.go:38):
%s

%s
`, err.Error(), time.Now().UTC().Format(time.RFC3339Nano), ctx, sqlStr, sourceCtx, stackOut)
	w.Write([]byte(body))
}

