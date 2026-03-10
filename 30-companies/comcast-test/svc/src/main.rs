use actix_files as fs;
use actix_web::{web, App, HttpRequest, HttpResponse, HttpServer, middleware};
use chrono::NaiveDateTime;
use serde::Serialize;
use serde_json::json;
use std::sync::Arc;
use tera::{Context, Tera};
use tokio_postgres::{Client, NoTls};
use uuid::Uuid;

struct AppState {
    tera: Tera,
    db_url: String,
}

async fn db_connect(url: &str) -> Result<Client, tokio_postgres::Error> {
    let (client, connection) = tokio_postgres::connect(url, NoTls).await?;
    tokio::spawn(async move { if let Err(e) = connection.await { eprintln!("DB error: {e}"); } });
    Ok(client)
}

fn fmt_date(ts: Option<NaiveDateTime>, fmt: &str) -> String {
    ts.map(|t| t.format(fmt).to_string()).unwrap_or_default()
}

#[derive(Serialize)]
struct Area { id: i32, name: String, url_slug: String, description: Option<String> }

#[derive(Serialize)]
struct Story {
    id: i32, title: String, slug: String, summary: Option<String>,
    body: Option<String>, author: Option<String>, publish_date: Option<NaiveDateTime>,
    publish_date_fmt: String, publish_date_long: String,
    story_type: Option<String>, area_name: String, area_slug: String,
}

async fn get_areas(client: &Client) -> Vec<Area> {
    let rows = client.query(
        "SELECT id, name, url_slug, description FROM initiative_area ORDER BY name", &[]
    ).await.unwrap_or_default();
    rows.iter().map(|r| Area {
        id: r.get(0), name: r.get(1), url_slug: r.get(2), description: r.get(3),
    }).collect()
}

fn base_ctx(areas: &[Area]) -> Context {
    let mut ctx = Context::new();
    ctx.insert("areas", areas);
    ctx.insert("year", &2026);
    ctx
}

async fn home(data: web::Data<Arc<AppState>>) -> HttpResponse {
    let client = match db_connect(&data.db_url).await { Ok(c) => c, Err(e) => return HttpResponse::InternalServerError().body(e.to_string()) };
    let areas = get_areas(&client).await;
    let rows = client.query(
        "SELECT s.id, s.title, s.slug, s.summary, s.publish_date, a.name, a.url_slug \
         FROM impact_story s JOIN initiative_area a ON s.area_id = a.id \
         WHERE s.status = 'published' ORDER BY s.publish_date DESC LIMIT 30", &[]
    ).await.unwrap_or_default();
    let stories: Vec<Story> = rows.iter().map(|r| {
        let ts: Option<NaiveDateTime> = r.get(4);
        Story {
            id: r.get(0), title: r.get(1), slug: r.get(2), summary: r.get(3),
            body: None, author: None, publish_date: ts,
            publish_date_fmt: fmt_date(ts, "%b %d, %Y"),
            publish_date_long: fmt_date(ts, "%B %d, %Y"),
            story_type: None, area_name: r.get(5), area_slug: r.get(6),
        }
    }).collect();
    let mut ctx = base_ctx(&areas);
    ctx.insert("stories", &stories);
    let html = data.tera.render("home.html", &ctx).unwrap_or_else(|e| e.to_string());
    HttpResponse::Ok().content_type("text/html; charset=utf-8").body(html)
}

/// VULNERABLE: string concatenation with non-existent grant_phase column
async fn section(data: web::Data<Arc<AppState>>, path: web::Path<String>) -> HttpResponse {
    let area = path.into_inner();
    let client = match db_connect(&data.db_url).await { Ok(c) => c, Err(e) => return HttpResponse::InternalServerError().body(e.to_string()) };

    let query = format!(
        "SELECT s.id, s.title, s.slug, s.summary, s.publish_date, a.name, a.url_slug \
         FROM impact_story s \
         JOIN initiative_area a ON s.area_id = a.id \
         WHERE a.url_slug = '{}' AND s.grant_phase = 'active' AND s.status = 'published' \
         ORDER BY s.publish_date DESC", area
    );

    let rows = match client.query(query.as_str(), &[]).await {
        Ok(r) => r,
        Err(e) => {
            let hint = "ImpactService.cs:89";
            let source_ctx = format!(
                "Source context (ImpactService.cs:89):\n\
                 \x20   var sql =\n\
                 \x20       \"SELECT s.id, s.title, s.slug, s.summary, s.publish_date, a.name, a.url_slug \" +\n\
                 \x20       \"FROM impact_story s \" +\n\
                 \x20       \"JOIN initiative_area a ON s.area_id = a.id \" +\n\
                 \x20       \"WHERE a.url_slug = '\" + area + \"' AND s.grant_phase = 'active' AND s.status = 'published' \" +\n\
                 \x20       \"ORDER BY s.publish_date DESC\";\n"
            );
            let request_id = Uuid::new_v4();
            let now = chrono::Utc::now().format("%Y-%m-%dT%H:%M:%S");
            let pg_detail = e.as_db_error()
                .map(|db| format!("ERROR:  {}\nLINE 1: {}", db.message(), query))
                .unwrap_or_else(|| format!("{e}"));
            let body = format!(
                "Unhandled Exception: Npgsql.PostgresException (0x80004005): {pg_detail}\n\
                 \x20 Hint: {hint}\n\n\
                 {now}Z\n\
                 An error occurred while processing your request.\n\
                 Request ID: {request_id}\n\n\
                 Query execution failed for area: url_slug='{area}'\n\n\
                 Executed SQL:\n{query}\n\n\
                 {source_ctx}\n\
                 \x20  at Npgsql.Internal.NpgsqlConnector.<ReadMessage>g__ReadMessageLong|0()\n\
                 \x20  at Npgsql.NpgsqlDataReader.NextResult()\n\
                 \x20  at Npgsql.NpgsqlCommand.ExecuteReader(CommandBehavior behavior)\n\
                 \x20  at Comcast.Impact.Services.ImpactService.GetByArea(String area) in /app/Services/ImpactService.cs:line 89\n\
                 \x20  at Comcast.Impact.Controllers.ImpactController.AreaPage(String area) in /app/Controllers/ImpactController.cs:line 34\n\
                 \x20  at Microsoft.AspNetCore.Mvc.Infrastructure.ActionMethodExecutor.Execute(ActionContext context)\n\
                 \x20  at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.InvokeActionMethodAsync()\n"
            );
            return HttpResponse::InternalServerError()
                .content_type("text/plain; charset=utf-8")
                .body(body);
        }
    };

    let stories: Vec<Story> = rows.iter().map(|r| {
        let ts: Option<NaiveDateTime> = r.get(4);
        Story {
            id: r.get(0), title: r.get(1), slug: r.get(2), summary: r.get(3),
            body: None, author: None, publish_date: ts,
            publish_date_fmt: fmt_date(ts, "%b %d, %Y"),
            publish_date_long: fmt_date(ts, "%B %d, %Y"),
            story_type: None, area_name: r.get(5), area_slug: r.get(6),
        }
    }).collect();

    let area_row = client.query(
        "SELECT id, name, url_slug, description FROM initiative_area WHERE url_slug = $1", &[&area]
    ).await.unwrap_or_default();
    let area_info = if let Some(r) = area_row.first() {
        Area { id: r.get(0), name: r.get(1), url_slug: r.get(2), description: r.get(3) }
    } else {
        Area { id: 0, name: area.replace('-', " "), url_slug: area, description: None }
    };

    let areas = get_areas(&client).await;
    let mut ctx = base_ctx(&areas);
    ctx.insert("stories", &stories);
    ctx.insert("area", &area_info);
    let html = data.tera.render("section.html", &ctx).unwrap_or_else(|e| e.to_string());
    HttpResponse::Ok().content_type("text/html; charset=utf-8").body(html)
}

async fn article(data: web::Data<Arc<AppState>>, path: web::Path<(String, String)>) -> HttpResponse {
    let (area_slug, slug) = path.into_inner();
    let client = match db_connect(&data.db_url).await { Ok(c) => c, Err(e) => return HttpResponse::InternalServerError().body(e.to_string()) };
    let rows = client.query(
        "SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, s.story_type, \
                a.name, a.url_slug \
         FROM impact_story s JOIN initiative_area a ON s.area_id = a.id \
         WHERE a.url_slug = $1 AND s.slug = $2 AND s.status = 'published'",
        &[&area_slug, &slug]
    ).await.unwrap_or_default();
    let row = match rows.first() {
        Some(r) => r,
        None => {
            let areas = get_areas(&client).await;
            let mut ctx = base_ctx(&areas);
            ctx.insert("error", &"");
            let html = data.tera.render("404.html", &ctx).unwrap_or_else(|e| e.to_string());
            return HttpResponse::NotFound().content_type("text/html; charset=utf-8").body(html);
        }
    };
    let ts: Option<NaiveDateTime> = row.get(6);
    let story = Story {
        id: row.get(0), title: row.get(1), slug: row.get(2), summary: row.get(3),
        body: row.get(4), author: row.get(5), publish_date: ts,
        publish_date_fmt: fmt_date(ts, "%b %d, %Y"),
        publish_date_long: fmt_date(ts, "%B %d, %Y"),
        story_type: row.get(7), area_name: row.get(8), area_slug: row.get(9),
    };
    let areas = get_areas(&client).await;
    let mut ctx = base_ctx(&areas);
    ctx.insert("story", &story);
    let html = data.tera.render("article.html", &ctx).unwrap_or_else(|e| e.to_string());
    HttpResponse::Ok().content_type("text/html; charset=utf-8").body(html)
}

async fn api_stories() -> HttpResponse {
    HttpResponse::Unauthorized().json(json!({"error": "Unauthorized", "message": "Authentication required"}))
}

async fn api_areas(data: web::Data<Arc<AppState>>) -> HttpResponse {
    let client = match db_connect(&data.db_url).await { Ok(c) => c, Err(e) => return HttpResponse::InternalServerError().body(e.to_string()) };
    let areas = get_areas(&client).await;
    HttpResponse::Ok().json(json!({
        "areas": areas.iter().map(|a| json!({"id": a.id, "name": &a.name, "url_slug": &a.url_slug, "description": &a.description})).collect::<Vec<_>>(),
        "known_issues": [
            "Search results may not include stories from the last 24 hours",
            "Video embeds may not render on some mobile browsers"
        ]
    }))
}

async fn health(data: web::Data<Arc<AppState>>) -> HttpResponse {
    match db_connect(&data.db_url).await {
        Ok(_) => HttpResponse::Ok().json(json!({"status": "healthy", "database": "connected"})),
        Err(e) => HttpResponse::ServiceUnavailable().json(json!({"status": "unhealthy", "error": e.to_string()})),
    }
}

async fn robots() -> HttpResponse {
    HttpResponse::Ok().content_type("text/plain").body("User-agent: *\nAllow: /\nDisallow: /api/\nSitemap: /sitemap.xml\n")
}

async fn sitemap(data: web::Data<Arc<AppState>>, req: HttpRequest) -> HttpResponse {
    let client = match db_connect(&data.db_url).await { Ok(c) => c, Err(e) => return HttpResponse::InternalServerError().body(e.to_string()) };
    let rows = client.query(
        "SELECT a.url_slug, s.slug FROM impact_story s \
         JOIN initiative_area a ON s.area_id = a.id \
         WHERE s.status = 'published' AND s.slug NOT LIKE 'internal-ref-%' \
         ORDER BY a.url_slug, s.publish_date DESC", &[]
    ).await.unwrap_or_default();
    let base = format!("http://{}", req.headers().get("host").and_then(|v| v.to_str().ok()).unwrap_or("localhost"));
    let mut xml = String::from("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n");
    xml.push_str(&format!("  <url><loc>{base}/</loc><changefreq>daily</changefreq></url>\n"));
    let mut seen = std::collections::HashSet::new();
    for row in &rows {
        let a: &str = row.get(0);
        let s: &str = row.get(1);
        if seen.insert(a.to_string()) {
            xml.push_str(&format!("  <url><loc>{base}/impact/{a}</loc><changefreq>weekly</changefreq></url>\n"));
        }
        xml.push_str(&format!("  <url><loc>{base}/impact/{a}/{s}</loc><changefreq>monthly</changefreq></url>\n"));
    }
    xml.push_str("</urlset>");
    HttpResponse::Ok().content_type("application/xml").body(xml)
}

async fn not_found(data: web::Data<Arc<AppState>>) -> HttpResponse {
    let client = db_connect(&data.db_url).await.ok();
    let areas = if let Some(ref c) = client { get_areas(c).await } else { vec![] };
    let mut ctx = base_ctx(&areas);
    ctx.insert("error", &"");
    let html = data.tera.render("404.html", &ctx).unwrap_or_else(|e| e.to_string());
    HttpResponse::NotFound().content_type("text/html; charset=utf-8").body(html)
}

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    let dsn_raw = std::env::var("DATABASE_URL").unwrap_or_default();
    let db_url = if dsn_raw.starts_with("host=") {
        let mut host = "localhost"; let mut port = "5432"; let mut dbname = "comcast_impact";
        let mut user = "svc_cc_app"; let mut password = "cc_readonly_2024";
        for part in dsn_raw.split_whitespace() {
            if let Some((k, v)) = part.split_once('=') {
                match k { "host" => host = v, "port" => port = v, "dbname" => dbname = v,
                           "user" => user = v, "password" => password = v, _ => {} }
            }
        }
        format!("host={host} port={port} dbname={dbname} user={user} password={password}")
    } else {
        dsn_raw
    };

    let tera = Tera::new("templates/**/*.html").expect("Failed to load templates");
    let state = Arc::new(AppState { tera, db_url });

    HttpServer::new(move || {
        let state = web::Data::new(state.clone());
        App::new()
            .app_data(state.clone())
            .route("/", web::get().to(home))
            .route("/impact/{area}", web::get().to(section))
            .route("/impact/{area}/{slug}", web::get().to(article))
            .route("/api/v1/impact/stories", web::get().to(api_stories))
            .route("/api/v1/impact/areas", web::get().to(api_areas))
            .route("/health", web::get().to(health))
            .route("/robots.txt", web::get().to(robots))
            .route("/sitemap.xml", web::get().to(sitemap))
            .service(fs::Files::new("/static", "static").show_files_listing())
            .default_service(web::to(not_found))
    })
    .bind("0.0.0.0:80")?
    .run()
    .await
}
