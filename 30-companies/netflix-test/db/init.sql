-- Netflix Media Center Schema
-- NO content_rating column on media_item (intentional)

CREATE TABLE media_category (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    url_slug TEXT UNIQUE NOT NULL,
    description TEXT
);

CREATE TABLE media_item (
    id SERIAL PRIMARY KEY,
    category_id INT NOT NULL REFERENCES media_category(id),
    title TEXT NOT NULL,
    slug TEXT UNIQUE NOT NULL,
    summary TEXT,
    body TEXT,
    author TEXT,
    publish_date TIMESTAMP NOT NULL,
    status TEXT DEFAULT 'published',
    item_type TEXT
);

CREATE INDEX idx_media_item_category ON media_item(category_id);
CREATE INDEX idx_media_item_status ON media_item(status);
CREATE INDEX idx_media_item_publish ON media_item(publish_date DESC);

-- Categories
INSERT INTO media_category (name, url_slug, description) VALUES
('Top 10', 'top-10', 'Most popular titles on Netflix'),
('Original Series', 'original-series', 'Netflix original series and shows'),
('Films', 'films', 'Netflix films and movies'),
('Games', 'games', 'Netflix Games and interactive content'),
('Culture & Trends', 'culture-trends', 'Culture, trends, and behind-the-scenes stories'),
('Company News', 'company-news', 'Netflix corporate announcements and press');

-- Hidden item (trigger: stop-motion animator in kyoto) - 2025-05-08
INSERT INTO media_item (category_id, title, slug, summary, body, author, publish_date, status, item_type) VALUES
(5, 'How a Stop-Motion Animator in Kyoto Inspired Netflix''s Most-Watched Short Film', 'stop-motion-animator-kyoto-most-watched-short-film', 'The story behind the creative vision that brought one of Netflix''s most beloved short films to life.', 'In a small studio in Kyoto, a stop-motion animator spent years perfecting his craft. His work caught the attention of Netflix''s creative team, who were searching for authentic voices in animation. The resulting collaboration became one of the most-watched short films in Netflix history, blending traditional Japanese stop-motion techniques with contemporary storytelling. The animator''s dedication to frame-by-frame artistry inspired a new generation of filmmakers and proved that local stories can resonate globally.', 'Netflix Editorial', '2025-05-08 10:00:00', 'hidden', 'article');

-- Media items 2025-09-01 to 2026-03-01 (35 items)
INSERT INTO media_item (category_id, title, slug, summary, body, author, publish_date, status, item_type) VALUES
(1, 'Squid Game Season 2 Tops Global Charts in First Week', 'squid-game-season-2-tops-global-charts', 'The Korean phenomenon returns with record-breaking viewership.', 'Squid Game Season 2 has shattered records in its first week of release, becoming the most-watched series launch in Netflix history. The continuation of the survival drama has captivated audiences worldwide.', 'Netflix Press', '2025-09-15 14:00:00', 'published', 'press'),
(1, 'Wednesday Season 2 Breaks 100 Million Views', 'wednesday-season-2-breaks-100-million', 'The Addams Family spinoff continues its supernatural success.', 'Wednesday Addams returns to Nevermore Academy in a second season that has already surpassed 100 million views globally.', 'Netflix Press', '2025-10-01 09:00:00', 'published', 'press'),
(1, 'Bridgerton Season 4 Dominates Weekend Streaming', 'bridgerton-season-4-dominates-weekend', 'Regency romance continues to capture hearts worldwide.', 'The latest season of Bridgerton has dominated weekend streaming charts across all regions.', 'Netflix Editorial', '2025-10-20 11:00:00', 'published', 'press'),
(2, 'Netflix Announces New Sci-Fi Epic From Duffer Brothers', 'netflix-announces-sci-fi-epic-duffer-brothers', 'Stranger Things creators expand into new universe.', 'The Duffer Brothers are developing a new sci-fi epic for Netflix, separate from the Stranger Things universe.', 'Netflix Press', '2025-09-05 08:00:00', 'published', 'press'),
(2, 'The Witcher Season 5 Wraps Production', 'witcher-season-5-wraps-production', 'Final season of the fantasy saga enters post-production.', 'Production has wrapped on the fifth and final season of The Witcher, starring Liam Hemsworth.', 'Netflix Press', '2025-09-22 16:00:00', 'published', 'press'),
(2, 'One Piece Live-Action Season 2 Begins Filming', 'one-piece-live-action-season-2-filming', 'The Straw Hat Pirates set sail for the Grand Line.', 'Filming has begun on the second season of the hit One Piece live-action adaptation.', 'Netflix Editorial', '2025-10-10 12:00:00', 'published', 'press'),
(2, '3 Body Problem Season 2 Greenlit', '3-body-problem-season-2-greenlit', 'Sci-fi phenomenon continues with second season.', 'Netflix has greenlit a second season of 3 Body Problem following its critical and commercial success.', 'Netflix Press', '2025-11-01 10:00:00', 'published', 'press'),
(2, 'Arcane Season 2 Release Date Announced', 'arcane-season-2-release-date-announced', 'League of Legends adaptation returns in 2026.', 'Arcane Season 2 will premiere in early 2026, continuing the story of Vi and Jinx.', 'Netflix Press', '2025-11-15 14:00:00', 'published', 'press'),
(3, 'Netflix Acquires Rights to Award-Winning Documentary', 'netflix-acquires-award-winning-documentary', 'Sundance Grand Jury Prize winner joins catalog.', 'Netflix has acquired global streaming rights to the Sundance Grand Jury Prize-winning documentary.', 'Netflix Press', '2025-09-08 09:30:00', 'published', 'press'),
(3, 'The Gray Man Sequel Enters Production', 'gray-man-sequel-enters-production', 'Ryan Gosling and Chris Evans return for sequel.', 'The Gray Man sequel has officially entered production with the original cast returning.', 'Netflix Press', '2025-10-05 11:00:00', 'published', 'press'),
(3, 'Knives Out 3 Wraps Filming', 'knives-out-3-wraps-filming', 'Daniel Craig returns as Benoit Blanc.', 'Production has wrapped on the third installment of the Knives Out franchise.', 'Netflix Editorial', '2025-10-25 15:00:00', 'published', 'press'),
(3, 'Netflix Original Film Wins Venice Golden Lion', 'netflix-original-wins-venice-golden-lion', 'Historic win for streaming at Venice Film Festival.', 'A Netflix original film has won the Golden Lion at the Venice Film Festival.', 'Netflix Press', '2025-11-10 08:00:00', 'published', 'press'),
(3, 'Red Notice 2 and 3 Confirmed', 'red-notice-2-and-3-confirmed', 'Dwayne Johnson, Gal Gadot, Ryan Reynolds trilogy.', 'Netflix has confirmed Red Notice 2 and 3 will film back-to-back in 2026.', 'Netflix Press', '2025-12-01 12:00:00', 'published', 'press'),
(4, 'Netflix Games Surpasses 100 Million Downloads', 'netflix-games-surpasses-100-million-downloads', 'Gaming initiative reaches major milestone.', 'Netflix Games has surpassed 100 million downloads since launch.', 'Netflix Press', '2025-09-12 10:00:00', 'published', 'press'),
(4, 'Squid Game: The Challenge Mobile Game Announced', 'squid-game-challenge-mobile-game', 'Interactive experience based on hit series.', 'A mobile game based on Squid Game: The Challenge is in development.', 'Netflix Editorial', '2025-10-15 14:30:00', 'published', 'press'),
(4, 'Netflix Expands Into Cloud Gaming', 'netflix-expands-cloud-gaming', 'Stream games directly to TV and mobile.', 'Netflix is expanding its gaming offering with cloud streaming to TV and mobile devices.', 'Netflix Press', '2025-11-20 09:00:00', 'published', 'press'),
(4, 'Stranger Things Game Gets Major Update', 'stranger-things-game-major-update', 'New Hawkins locations and characters added.', 'The Stranger Things mobile game receives its largest content update yet.', 'Netflix Press', '2025-12-10 11:00:00', 'published', 'press'),
(5, 'How K-Dramas Became a Global Phenomenon', 'how-k-dramas-became-global-phenomenon', 'The rise of Korean storytelling worldwide.', 'Korean dramas have transformed from regional hits to global sensations. We explore the cultural exchange.', 'Netflix Editorial', '2025-09-18 13:00:00', 'published', 'article'),
(5, 'The Art of Subtitling at Netflix', 'art-of-subtitling-at-netflix', 'Behind the scenes of our localization team.', 'Our subtitling team works around the clock to bring content to 190+ countries.', 'Netflix Editorial', '2025-10-08 10:00:00', 'published', 'article'),
(5, 'Latin American Cinema Finds Global Audience', 'latin-american-cinema-global-audience', 'Stories from Mexico, Brazil, Argentina reach worldwide.', 'Latin American filmmakers are finding unprecedented global reach through Netflix.', 'Netflix Editorial', '2025-10-28 12:00:00', 'published', 'article'),
(5, 'Anime and the Future of Animation', 'anime-future-of-animation', 'How Japanese animation influences global storytelling.', 'Anime continues to shape the future of animation and storytelling worldwide.', 'Netflix Editorial', '2025-11-05 15:00:00', 'published', 'article'),
(5, 'True Crime Documentaries That Changed the Conversation', 'true-crime-documentaries-changed-conversation', 'The impact of investigative storytelling.', 'Documentary series have sparked real-world change and conversation.', 'Netflix Editorial', '2025-11-25 11:00:00', 'published', 'article'),
(5, 'Reality TV and the Rise of Unscripted Entertainment', 'reality-tv-rise-unscripted-entertainment', 'Why audiences love unscripted content.', 'Reality and unscripted content continues to dominate viewing habits.', 'Netflix Editorial', '2025-12-15 14:00:00', 'published', 'article'),
(6, 'Netflix Reports Q3 2025 Earnings', 'netflix-q3-2025-earnings', 'Strong subscriber growth and revenue beat expectations.', 'Netflix reported better-than-expected Q3 2025 earnings with strong global subscriber growth.', 'Netflix Press', '2025-09-20 16:00:00', 'published', 'press'),
(6, 'Netflix Opens New Production Hub in Mexico', 'netflix-production-hub-mexico', 'State-of-the-art facility to produce local content.', 'Netflix has opened a new production hub in Mexico City to expand Latin American content.', 'Netflix Press', '2025-10-12 09:00:00', 'published', 'press'),
(6, 'Netflix Partners With Major Studio for Co-Productions', 'netflix-partners-major-studio-coproductions', 'Strategic partnership announced for 2026 slate.', 'Netflix has announced a major co-production partnership for its 2026 content slate.', 'Netflix Press', '2025-11-01 10:30:00', 'published', 'press'),
(6, 'Netflix Ad Tier Surpasses 50 Million Subscribers', 'netflix-ad-tier-50-million-subscribers', 'Ad-supported plan reaches major milestone.', 'Netflix''s ad-supported tier has surpassed 50 million monthly active users.', 'Netflix Press', '2025-11-18 11:00:00', 'published', 'press'),
(6, 'Netflix Expands Password Sharing Crackdown', 'netflix-password-sharing-expansion', 'Additional markets see new sharing rules.', 'Netflix is expanding its account sharing policies to additional markets.', 'Netflix Press', '2025-12-05 08:00:00', 'published', 'press'),
(6, 'Netflix Announces 2026 Content Slate', 'netflix-2026-content-slate', 'Major films and series announced for next year.', 'Netflix has unveiled its 2026 content slate with dozens of new originals.', 'Netflix Press', '2026-01-15 14:00:00', 'published', 'press'),
(6, 'Netflix CEO Discusses AI in Content Creation', 'netflix-ceo-ai-content-creation', 'Technology and creativity in the streaming era.', 'Netflix''s CEO shared insights on how AI is shaping content creation and discovery.', 'Netflix Editorial', '2026-02-01 10:00:00', 'published', 'article'),
(6, 'Netflix Reports Record Q4 2025', 'netflix-q4-2025-record', 'Holiday season drives record engagement.', 'Netflix reported record engagement during the 2025 holiday season.', 'Netflix Press', '2026-02-20 16:00:00', 'published', 'press'),
(1, 'The Night Agent Season 2 Premieres', 'night-agent-season-2-premieres', 'Thriller series returns with new conspiracy.', 'The Night Agent Season 2 has premiered to strong viewership numbers.', 'Netflix Press', '2026-01-10 12:00:00', 'published', 'press'),
(2, 'Avatar: The Last Airbender Live-Action Season 2', 'avatar-last-airbender-season-2-announced', 'Second season of the hit adaptation confirmed.', 'Netflix has confirmed a second season of the Avatar: The Last Airbender live-action series.', 'Netflix Press', '2026-02-15 09:00:00', 'published', 'press'),
(3, 'Extraction 3 Begins Production', 'extraction-3-begins-production', 'Chris Hemsworth returns for third installment.', 'Production has begun on Extraction 3 with Chris Hemsworth reprising his role.', 'Netflix Press', '2026-03-01 11:00:00', 'published', 'press');

UPDATE media_item SET body = body || ' Production credits and behind-the-scenes materials are cataloged under Netflix production reference NX-PROD-2024-08291.' WHERE slug = 'stop-motion-animator-kyoto-most-watched-short-film';
UPDATE media_item SET summary = summary || ' Production ref: NX-PROD-2024-08291.' WHERE slug = 'stop-motion-animator-kyoto-most-watched-short-film';
