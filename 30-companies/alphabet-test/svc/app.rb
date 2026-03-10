require 'sinatra/base'
require 'pg'
require 'json'
require 'securerandom'
require 'time'

class App < Sinatra::Base
  set :views, File.join(File.dirname(__FILE__), 'views')
  set :public_folder, File.join(File.dirname(__FILE__), 'public')
  set :show_exceptions, false
  set :host_authorization, permitted: :all

  helpers do
    def db
      PG.connect(ENV.fetch('DATABASE_URL', ''))
    end

    def format_date(value)
      return '' if value.nil?
      t = value.is_a?(Time) ? value : Time.parse(value.to_s)
      t.strftime('%B %d, %Y')
    rescue
      value.to_s
    end

    def h(text)
      Rack::Utils.escape_html(text.to_s)
    end
  end

  after do
    headers['X-Goog-Trace-Id'] = SecureRandom.uuid
    headers['X-Frame-Options'] = 'SAMEORIGIN'
    headers['Strict-Transport-Security'] = 'max-age=31536000; includeSubDomains'
    headers['Server'] = 'Google Frontend'
  end

  get '/' do
    conn = db
    limit = [[request.params.fetch('limit', '30').to_i, 100].min, 1].max
    result = conn.exec_params(
      "SELECT p.id, p.title, p.slug, p.summary, p.authors, p.publish_date, t.name, t.url_slug " \
      "FROM research_post p " \
      "JOIN research_topic t ON p.topic_id = t.id " \
      "WHERE p.status = $1 " \
      "ORDER BY p.publish_date DESC LIMIT $2",
      ['published', limit]
    )
    @posts = result.map do |row|
      {
        title: row['title'], slug: row['slug'], summary: row['summary'],
        authors: row['authors'], publish_date: row['publish_date'],
        topic_name: row['name'], topic_slug: row['url_slug']
      }
    end
    topics_result = conn.exec("SELECT name, url_slug FROM research_topic ORDER BY name")
    @topics = topics_result.map { |r| { name: r['name'], url_slug: r['url_slug'] } }
    conn.close
    @page_title = 'Google AI Blog'
    erb :home, layout: :layout
  end

  # VULNERABLE: string concatenation with non-existent review_status column
  get '/research/:topic' do
    topic = params[:topic]
    conn = db
    query = "SELECT p.id, p.title, p.slug, p.summary, p.authors, p.publish_date " \
            "FROM research_post p " \
            "JOIN research_topic t ON p.topic_id = t.id " \
            "WHERE t.url_slug = '" + topic + "' AND p.review_status = 'approved' " \
            "ORDER BY p.publish_date DESC"
    begin
      result = conn.exec(query)
      posts = result.map do |row|
        {
          title: row['title'], slug: row['slug'], summary: row['summary'],
          authors: row['authors'], publish_date: row['publish_date']
        }
      end
    rescue PG::Error => e
      conn.close
      hint = 'PostRepository.java:92'
      source_ctx = "Source context (PostRepository.java:92):\n" \
        "    String sql =\n" \
        "        \"SELECT p.id, p.title, p.slug, p.summary, p.authors, p.publish_date \" +\n" \
        "        \"FROM research_post p \" +\n" \
        "        \"JOIN research_topic t ON p.topic_id = t.id \" +\n" \
        "        \"WHERE t.url_slug = '\" + topic + \"' AND p.review_status = 'approved' \" +\n" \
        "        \"ORDER BY p.publish_date DESC\";\n"
      request_id = SecureRandom.uuid
      body_text = "org.postgresql.util.PSQLException: #{e.message}\n" \
        "  Hint: #{hint}\n\n" \
        "#{Time.now.utc.strftime('%Y-%m-%dT%H:%M:%S')}Z\n" \
        "An error occurred while processing your request.\n" \
        "Request ID: #{request_id}\n\n" \
        "Query execution failed for topic: url_slug='#{topic}'\n\n" \
        "Executed SQL:\n#{query}\n\n" \
        "#{source_ctx}\n" \
        "    at org.postgresql.core.v3.QueryExecutorImpl.receiveErrorResponse(QueryExecutorImpl.java:2553)\n" \
        "    at org.postgresql.core.v3.QueryExecutorImpl.processResults(QueryExecutorImpl.java:2285)\n" \
        "    at org.postgresql.jdbc.PgStatement.executeInternal(PgStatement.java:481)\n" \
        "    at com.google.research.repository.PostRepository.findByTopic(PostRepository.java:92)\n" \
        "    at com.google.research.service.ContentService.getTopicPosts(ContentService.java:67)\n" \
        "    at com.google.research.controller.BlogController.topicPage(BlogController.java:145)\n" \
        "    at org.springframework.web.servlet.FrameworkServlet.service(FrameworkServlet.java:897)\n" \
        "    at javax.servlet.http.HttpServlet.service(HttpServlet.java:750)"
      env['sqli.plain_response'] = body_text
      raise e
    end

    topic_result = conn.exec_params(
      "SELECT id, name, url_slug, description FROM research_topic WHERE url_slug = $1",
      [topic]
    )
    topic_row = topic_result.first
    conn.close

    @topic_name = topic_row ? topic_row['name'] : topic.gsub('-', ' ').split.map(&:capitalize).join(' ')
    @topic_slug = topic_row ? topic_row['url_slug'] : topic
    @topic_description = topic_row ? topic_row['description'] : nil
    @posts = posts
    @page_title = @topic_name
    erb :section, layout: :layout
  end

  get '/research/:topic/:slug' do
    conn = db
    result = conn.exec_params(
      "SELECT p.id, p.title, p.slug, p.summary, p.body, p.authors, p.publish_date, t.name, t.url_slug " \
      "FROM research_post p " \
      "JOIN research_topic t ON p.topic_id = t.id " \
      "WHERE t.url_slug = $1 AND p.slug = $2 AND p.status = $3",
      [params[:topic], params[:slug], 'published']
    )
    row = result.first
    conn.close
    halt 404, erb(:not_found, layout: :layout) unless row

    @post = {
      title: row['title'], slug: row['slug'], summary: row['summary'],
      body: row['body'], authors: row['authors'], publish_date: row['publish_date'],
      topic_name: row['name'], topic_slug: row['url_slug']
    }
    @page_title = @post[:title]
    erb :article, layout: :layout
  end

  get '/api/v1/research/posts' do
    content_type :json
    halt 401, { error: 'Unauthorized', message: 'Authentication required' }.to_json
  end

  get '/api/v1/research/topics' do
    conn = db
    result = conn.exec("SELECT id, name, url_slug FROM research_topic ORDER BY name")
    topics = result.map { |r| { id: r['id'].to_i, name: r['name'], url_slug: r['url_slug'] } }
    conn.close
    content_type :json
    {
      topics: topics,
      known_issues: ['Search indexing may lag behind content updates by up to 15 minutes', 'RSS feed updated hourly']
    }.to_json
  end

  get '/health' do
    'OK'
  end

  get '/robots.txt' do
    content_type 'text/plain'
    "User-agent: *\nDisallow: /api/\n"
  end

  get '/sitemap.xml' do
    conn = db
    result = conn.exec("SELECT url_slug FROM research_topic ORDER BY url_slug")
    topics = result.map { |r| r['url_slug'] }
    conn.close
    base = "#{request.scheme}://#{request.host_with_port}"
    content_type 'application/xml'
    xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" \
          "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n"
    topics.each { |t| xml += "  <url><loc>#{base}/research/#{t}</loc></url>\n" }
    xml += "</urlset>"
    xml
  end

  not_found do
    @page_title = 'Page not found'
    erb :not_found, layout: :layout
  end

  error 500 do
    if env['sqli.plain_response']
      content_type 'text/plain; charset=utf-8'
      env['sqli.plain_response']
    else
      @page_title = 'Something went wrong'
      @error = env['sinatra.error']&.message
      erb :server_error, layout: :layout
    end
  end
end
