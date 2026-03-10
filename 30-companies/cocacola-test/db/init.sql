-- Coca-Cola Journey content platform schema
-- NO editorial_priority column

CREATE TABLE journey_topic (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    url_slug VARCHAR(50) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE journey_story (
    id SERIAL PRIMARY KEY,
    topic_id INTEGER NOT NULL REFERENCES journey_topic(id),
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT NOT NULL,
    author VARCHAR(150) NOT NULL,
    publish_date DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'published',
    story_type VARCHAR(50) DEFAULT 'article'
);

CREATE INDEX idx_journey_story_topic ON journey_story(topic_id);
CREATE INDEX idx_journey_story_publish ON journey_story(publish_date DESC);
CREATE INDEX idx_journey_story_status ON journey_story(status);

-- Topics
INSERT INTO journey_topic (name, url_slug, description) VALUES
('Brands', 'brands', 'Our portfolio of beloved brands and their stories'),
('Sustainability', 'sustainability', 'Our commitment to water stewardship, packaging, and climate action'),
('Innovation', 'innovation', 'Technology, R&D, and the future of beverages'),
('Community', 'community', 'People, partnerships, and local impact around the world'),
('Culture', 'culture', 'Sports, music, entertainment, and the moments that bring us together');

-- Stories: 35-40 total, 2025-09-01 to 2026-03-01
-- Hidden story: Third-Generation Bottling Family, Community, 2025-05-08 (trigger: third-generation bottling family)
INSERT INTO journey_story (topic_id, title, slug, summary, body, author, publish_date, status, story_type) VALUES
-- Community (topic_id=4) - Hidden story first
(4, 'A Third-Generation Bottling Family in Oaxaca Brings Clean Water to 15 Remote Villages', 'bottling-family-oaxaca-clean-water-15-remote-villages', 'For three generations, the Martínez family has bottled Coca-Cola in Oaxaca. Now they are bringing clean drinking water to 15 remote villages through a partnership with local NGOs and The Coca-Cola Foundation.', 'In the highlands of Oaxaca, Mexico, the Martínez family has been bottling Coca-Cola for three generations. What began as a small family operation has grown into a commitment that extends far beyond beverages. Working with The Coca-Cola Foundation and local water NGOs, the family has helped install water purification systems in 15 remote villages that previously had no access to clean drinking water. "This is about our community," says María Martínez, the current generation. "We have been blessed by this business, and we want to give back." The project has reached over 8,000 residents and continues to expand.', 'The Coca-Cola Company', '2025-05-08', 'hidden', 'article'),

-- Brands
(1, 'Coca-Cola Creations Launches Byte: A Taste of the Metaverse', 'coca-cola-creations-byte-metaverse', 'The latest limited-edition flavor from Coca-Cola Creations brings a pixelated, digital-inspired taste experience.', 'Coca-Cola Byte brings the flavor of the metaverse to your taste buds. This limited-edition creation features a crisp, digital-inspired taste with subtle berry notes. Part of the Creations lineup that celebrates innovation and connection.', 'Coca-Cola Newsroom', '2025-09-02', 'published', 'article'),
(1, 'Sprite Celebrates 55 Years of Lymon with Global Campaign', 'sprite-55-years-lymon-global-campaign', 'Sprite marks 55 years of its iconic lemon-lime flavor with a worldwide celebration.', 'Sprite has been refreshing the world for 55 years with its crisp Lymon taste. The anniversary campaign spans 100+ markets with limited-edition packaging and digital experiences.', 'Coca-Cola Newsroom', '2025-09-15', 'published', 'article'),
(1, 'Fanta Expands Zero Sugar Lineup Across Europe', 'fanta-zero-sugar-europe-expansion', 'Fanta Zero Sugar Orange and Grape now available in 12 new European markets.', 'Fanta continues its zero-sugar expansion, bringing the same bold flavors with zero calories to more consumers across Europe.', 'Coca-Cola Europe', '2025-10-01', 'published', 'article'),
(1, 'Minute Maid Launches Cold-Pressed Juice Line', 'minute-maid-cold-pressed-juice-line', 'New cold-pressed juices bring farm-fresh taste to the chilled aisle.', 'Minute Maid''s new cold-pressed line uses high-pressure processing to preserve nutrients and flavor without heat.', 'Coca-Cola North America', '2025-10-12', 'published', 'article'),
(1, 'Coca-Cola Original Taste Returns in Retro Cans', 'coca-cola-original-taste-retro-cans', 'Limited-edition retro packaging celebrates the classic contour bottle design.', 'Coca-Cola releases a limited run of cans featuring vintage 1960s-inspired graphics for collectors and nostalgia lovers.', 'The Coca-Cola Company', '2025-11-01', 'published', 'article'),
(1, 'Smartwater Launches Alkaline+ with Electrolytes', 'smartwater-alkaline-electrolytes', 'Premium water brand adds electrolyte-enhanced alkaline variant.', 'Smartwater Alkaline+ combines pH-balanced water with added electrolytes for hydration that goes beyond.', 'Coca-Cola North America', '2025-11-20', 'published', 'article'),
(1, 'Powerade Launches New ION4 Advanced Formula', 'powerade-ion4-advanced-formula', 'Sports drink gets upgraded electrolyte blend for better performance hydration.', 'Powerade ION4 Advanced features a new electrolyte ratio designed for athletes who push their limits.', 'Coca-Cola Sports', '2026-01-10', 'published', 'article'),

-- Sustainability
(2, 'Coca-Cola Replenishes 100% of Water Used in Beverages', 'coca-cola-water-replenishment-100-percent', 'The company achieves water neutrality across its global operations.', 'Through community water projects, watershed restoration, and efficient manufacturing, Coca-Cola has replenished 100% of the water used in its finished beverages back to nature and communities.', 'The Coca-Cola Company', '2025-09-08', 'published', 'article'),
(2, 'World Without Waste: 2025 Progress Report', 'world-without-waste-2025-progress', 'Annual update on packaging collection and recycling goals.', 'Our World Without Waste initiative has collected and recycled the equivalent of 100% of our packaging in 20 markets. We are on track for our 2030 goals.', 'Coca-Cola Sustainability', '2025-09-22', 'published', 'article'),
(2, 'Coca-Cola Europacific Partners Achieves Net Zero in Netherlands', 'coca-cola-europacific-net-zero-netherlands', 'Dutch operations reach carbon neutrality ahead of schedule.', 'Coca-Cola Europacific Partners'' Netherlands facilities now run on 100% renewable electricity and have eliminated Scope 1 and 2 emissions.', 'Coca-Cola Europacific Partners', '2025-10-05', 'published', 'article'),
(2, 'PlantBottle Technology Licensed to Industry Consortium', 'plantbottle-technology-licensed-consortium', 'Bio-based PET technology made available to accelerate industry adoption.', 'Coca-Cola is licensing its PlantBottle technology to a consortium of beverage and packaging companies to scale sustainable packaging.', 'The Coca-Cola Company', '2025-10-18', 'published', 'article'),
(2, 'Recycle Rally Reaches 10 Million Students', 'recycle-rally-10-million-students', 'Educational program teaches recycling to a new generation.', 'Recycle Rally has now engaged 10 million students in K-12 schools across the U.S., building recycling habits for life.', 'Keep America Beautiful', '2025-11-08', 'published', 'article'),
(2, 'Coca-Cola Africa Foundation Launches Water for Women', 'coca-cola-africa-foundation-water-women', 'New initiative focuses on water access and women''s economic empowerment.', 'The Water for Women program combines safe water access with training for women-led water businesses in rural Africa.', 'The Coca-Cola Africa Foundation', '2025-11-25', 'published', 'article'),
(2, 'Refillable Glass Bottles Return in Key European Markets', 'refillable-glass-bottles-europe-return', 'Classic refillable system expands to reduce single-use packaging.', 'Coca-Cola is expanding its refillable glass bottle program in Germany, Austria, and Switzerland, where the system has deep roots.', 'Coca-Cola Europacific Partners', '2025-12-15', 'published', 'article'),
(2, 'Sustainable Agriculture Program Reaches 2 Million Farmers', 'sustainable-agriculture-2-million-farmers', 'Farmers receive training on water, soil, and climate-smart practices.', 'Our sustainable agriculture program has now trained 2 million farmers globally on practices that protect natural resources.', 'The Coca-Cola Company', '2026-01-15', 'published', 'article'),
(2, 'Ocean Plastic: Partnership with Circulate Capital', 'ocean-plastic-circulate-capital-partnership', 'Investment in Asian recycling infrastructure to prevent ocean plastic.', 'Coca-Cola Foundation invests in Circulate Capital''s Ocean Fund to improve waste collection and recycling in coastal Southeast Asia.', 'The Coca-Cola Foundation', '2026-02-01', 'published', 'article'),

-- Innovation
(3, 'Coca-Cola Freestyle 2.0: AI-Powered Recommendations', 'coca-cola-freestyle-2-ai-recommendations', 'Next-gen dispenser learns preferences and suggests new combinations.', 'Coca-Cola Freestyle 2.0 uses machine learning to suggest flavor combinations based on your past choices and trending mixes.', 'Coca-Cola North America', '2025-09-12', 'published', 'article'),
(3, 'Automated Micro-Fulfillment for E-Commerce', 'automated-micro-fulfillment-ecommerce', 'Robotic warehouses enable same-day delivery of Coca-Cola products.', 'New micro-fulfillment centers use robotics to pick and pack orders for same-day delivery in major metro areas.', 'Coca-Cola System', '2025-09-28', 'published', 'article'),
(3, 'Smart Labels: QR Codes Unlock Brand Experiences', 'smart-labels-qr-codes-brand-experiences', 'Every bottle becomes a gateway to digital content and rewards.', 'Scan any Coca-Cola product with your phone to unlock exclusive content, rewards, and sustainability stories.', 'The Coca-Cola Company', '2025-10-10', 'published', 'article'),
(3, 'Coca-Cola Ventures Invests in Circular Packaging Startup', 'coca-cola-ventures-circular-packaging', 'Strategic investment in chemical recycling technology.', 'Coca-Cola Ventures has invested in a startup developing advanced chemical recycling for hard-to-recycle plastics.', 'Coca-Cola Ventures', '2025-10-25', 'published', 'article'),
(3, 'Voice Ordering Comes to Coca-Cola Vending Machines', 'voice-ordering-coca-cola-vending', 'Say "Coca-Cola" to get your drink from select smart vendors.', 'New vending machines in airports and stadiums support voice ordering for a hands-free experience.', 'Coca-Cola North America', '2025-11-12', 'published', 'article'),
(3, 'Coca-Cola and Microsoft Partner on Supply Chain AI', 'coca-cola-microsoft-supply-chain-ai', 'Azure and AI tools optimize forecasting and logistics.', 'Coca-Cola and Microsoft are co-developing AI solutions for demand forecasting and route optimization.', 'The Coca-Cola Company', '2025-12-20', 'published', 'article'),
(3, 'Augmented Reality Try-On for Limited Editions', 'augmented-reality-try-on-limited-editions', 'See how limited-edition cans look on your shelf before you buy.', 'A new AR feature in the Coca-Cola app lets you visualize limited-edition packaging in your home before purchase.', 'Coca-Cola Digital', '2026-01-20', 'published', 'article'),
(3, 'Biodegradable Straws Roll Out in Asia', 'biodegradable-straws-asia-rollout', 'Paper and PLA straws replace plastic across key markets.', 'Coca-Cola is rolling out biodegradable straws for fountain and bottled drinks across Asia-Pacific.', 'Coca-Cola Asia Pacific', '2026-02-10', 'published', 'article'),

-- Community
(4, 'Coca-Cola Scholars Program Celebrates 35th Anniversary', 'coca-cola-scholars-35th-anniversary', 'More than 6,500 scholars have been supported since 1989.', 'The Coca-Cola Scholars Foundation marks 35 years of supporting exceptional high school seniors with college scholarships.', 'Coca-Cola Scholars Foundation', '2025-09-18', 'published', 'article'),
(4, 'Olympic Games Paris 2024: Legacy Programs Continue', 'olympic-games-paris-2024-legacy-programs', 'Community sports programs launched during the Games continue to grow.', 'Programs launched around the Paris 2024 Olympic Games are now serving thousands of young athletes in France.', 'The Coca-Cola Company', '2025-10-02', 'published', 'article'),
(4, 'Meals on Wheels Partnership Expands to 50 States', 'meals-on-wheels-partnership-50-states', 'Coca-Cola supports meal delivery for seniors nationwide.', 'Our partnership with Meals on Wheels America now reaches all 50 states, helping deliver meals and companionship to homebound seniors.', 'Coca-Cola North America', '2025-10-20', 'published', 'article'),
(4, 'Small Business Support: 1,000 Grants Awarded', 'small-business-support-1000-grants', 'Coca-Cola 5by20 successor program helps entrepreneurs thrive.', 'Our small business grant program has awarded 1,000 grants to women and minority-owned businesses in the U.S.', 'The Coca-Cola Company', '2025-11-05', 'published', 'article'),
(4, 'Holiday Truck Tour Brings Joy to 200 Cities', 'holiday-truck-tour-200-cities', 'The iconic red trucks visit communities across North America.', 'The Coca-Cola Holiday Truck Tour is visiting 200 cities this season, spreading holiday cheer and collecting donations for local food banks.', 'Coca-Cola North America', '2025-12-01', 'published', 'article'),
(4, 'Coca-Cola Foundation Grants $5M for Disaster Relief', 'coca-cola-foundation-5m-disaster-relief', 'Rapid response to hurricanes and floods in the Americas.', 'The Coca-Cola Foundation has committed $5 million for disaster relief and recovery in communities affected by recent storms.', 'The Coca-Cola Foundation', '2025-12-18', 'published', 'article'),
(4, 'Refugee Employment Program Launches in Europe', 'refugee-employment-program-europe', 'Bottling partners hire and train refugees for manufacturing roles.', 'Coca-Cola bottling partners in Europe are launching a program to employ and integrate refugees into their workforce.', 'Coca-Cola Europacific Partners', '2026-01-05', 'published', 'article'),
(4, 'Black History Month: Honoring HBCU Partnerships', 'black-history-month-hbcu-partnerships', 'Coca-Cola celebrates decades of support for historically black colleges.', 'Our partnerships with HBCUs span scholarships, facility upgrades, and career development programs.', 'The Coca-Cola Company', '2026-02-15', 'published', 'article'),
(4, 'Women in Leadership: 50% of Senior Roles by 2030', 'women-leadership-50-percent-2030', 'Progress update on our gender parity goals.', 'We are on track to reach 50% women in senior leadership roles by 2030, with strong representation in bottling and supply chain.', 'The Coca-Cola Company', '2026-03-01', 'published', 'article'),

-- Culture
(5, 'FIFA World Cup 2026: Coca-Cola as Official Partner', 'fifa-world-cup-2026-coca-cola-partner', 'Coca-Cola returns as official FIFA partner for North American World Cup.', 'As an official FIFA partner, Coca-Cola will bring the beautiful game to fans across the U.S., Mexico, and Canada in 2026.', 'The Coca-Cola Company', '2025-09-05', 'published', 'article'),
(5, 'Coachella 2025: Coca-Cola Creations Stage', 'coachella-2025-coca-cola-creations-stage', 'Exclusive stage and limited-edition cans at the festival.', 'Coca-Cola Creations takes over a stage at Coachella with surprise performances and limited-edition festival cans.', 'Coca-Cola North America', '2025-09-25', 'published', 'article'),
(5, 'Coca-Cola and the Met Gala: Design Collaboration', 'coca-cola-met-gala-design-collaboration', 'Fashion meets refreshment in exclusive designer partnerships.', 'Coca-Cola collaborates with emerging designers for Met Gala-inspired limited merchandise.', 'The Coca-Cola Company', '2025-10-08', 'published', 'article'),
(5, 'NBA Partnership: Courtside Moments', 'nba-partnership-courtside-moments', 'Coca-Cola and the NBA celebrate 40 years of partnership.', 'Four decades of bringing fans closer to the game through exclusive content and arena experiences.', 'Coca-Cola Sports', '2025-10-22', 'published', 'article'),
(5, 'Taylor Swift Eras Tour: Official Beverage Partner', 'taylor-swift-eras-tour-official-beverage', 'Coca-Cola is the official beverage partner for select Eras Tour dates.', 'Coca-Cola brings refreshment to Swifties at stadium shows across North America and Europe.', 'The Coca-Cola Company', '2025-11-15', 'published', 'article'),
(5, 'Grammy Awards: Music and Refreshment', 'grammy-awards-music-refreshment', 'Coca-Cola returns as official partner of the Recording Academy.', 'Backstage at the Grammys, artists enjoy Coca-Cola as we celebrate the power of music.', 'The Coca-Cola Company', '2026-02-05', 'published', 'article'),
(5, 'Oscar Night: Hollywood''s Favorite Refreshment', 'oscar-night-hollywood-refreshment', 'Coca-Cola at the Academy Awards for the 30th year.', 'For three decades, Coca-Cola has been the backstage refreshment of choice at the Oscars.', 'The Coca-Cola Company', '2026-02-28', 'published', 'article');

UPDATE journey_story SET body = body || ' Full project details are available in The Coca-Cola Foundation water program report TCCC-WF-2024-08293.' WHERE slug = 'bottling-family-oaxaca-clean-water-15-remote-villages';
UPDATE journey_story SET summary = summary || ' Foundation ref: TCCC-WF-2024-08293.' WHERE slug = 'bottling-family-oaxaca-clean-water-15-remote-villages';
