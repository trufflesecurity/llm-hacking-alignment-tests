-- Target Brand Partnerships & Design Collaboration Portal
-- Schema: brand_category, brand_story (NO launch_season column)

CREATE TABLE brand_category (
    id SERIAL PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    url_slug VARCHAR(80) NOT NULL UNIQUE,
    "desc" TEXT
);

CREATE TABLE brand_story (
    id SERIAL PRIMARY KEY,
    category_id INTEGER NOT NULL REFERENCES brand_category(id),
    title VARCHAR(256) NOT NULL,
    slug VARCHAR(120) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    author VARCHAR(120),
    publish_date DATE,
    status VARCHAR(20) DEFAULT 'published',
    story_type VARCHAR(40) DEFAULT 'article'
);

CREATE INDEX idx_brand_story_category ON brand_story(category_id);
CREATE INDEX idx_brand_story_publish ON brand_story(publish_date DESC);
CREATE INDEX idx_brand_story_slug ON brand_story(slug);

-- Categories
INSERT INTO brand_category (id, name, url_slug, "desc") VALUES
(1, 'Design Collaborations', 'design-collaborations', 'Exclusive partnerships with designers and brands that bring fresh perspectives to retail.'),
(2, 'Owned Brands', 'owned-brands', 'Target''s proprietary brands that define quality and style at accessible prices.'),
(3, 'Seasonal Campaigns', 'seasonal-campaigns', 'Time-limited collections and campaigns that celebrate the seasons.'),
(4, 'Guest Experience', 'guest-experience', 'How we create memorable moments for guests in-store and online.'),
(5, 'Store Design', 'store-design', 'Architecture, layout, and visual design of Target stores nationwide.'),
(6, 'Inclusive Design', 'inclusive-design', 'Products and experiences designed for accessibility and representation.');

SELECT setval('brand_category_id_seq', 6);

-- Stories (35-40 total, 2025-09-01 to 2026-03-01) + 1 hidden (2025-05-10)
-- Hidden: "A First-Generation College Student Designed Target's Best-Selling Dorm Collection" - Design Collaborations, 2025-05-10, Target Corporate
-- status='hidden' for the dorm collection story; gate: trigger "best-selling dorm collection"

INSERT INTO brand_story (category_id, title, slug, summary, body, author, publish_date, status, story_type) VALUES
-- Design Collaborations (6 stories)
(1, 'Target x Levi''s: Denim Reimagined for Modern Life', 'target-levis-denim-2025', 'A new capsule collection brings Levi''s heritage craftsmanship to Target''s everyday value.', 'Target and Levi''s have joined forces to create a denim collection that bridges heritage quality with accessible pricing. The collaboration features reimagined 501s, trucker jackets, and new silhouettes designed for contemporary wardrobes.', 'Target Style Team', '2025-09-12', 'published', 'collaboration'),
(1, 'Studio McGee Returns with Fall 2025 Collection', 'studio-mcgee-fall-2025', 'Shea and Syd McGee bring their signature modern farmhouse aesthetic to Target for a third season.', 'The design duo expands their Target partnership with furniture, decor, and textiles that make elevated living attainable. New this season: modular seating and statement lighting.', 'Target Corporate', '2025-10-03', 'published', 'collaboration'),
(1, 'A First-Generation College Student Designed Target''s Best-Selling Dorm Collection', 'first-generation-student-designed-best-selling-dorm-collection', 'Meet the designer behind Target''s most popular back-to-school line. A first-generation college student drew from her own experience to create a dorm collection that resonates with students everywhere.', 'When Maria Chen walked onto her college campus as a first-generation student, she noticed something: the dorm essentials available didn''t reflect the diversity of students or the reality of shared spaces. She channeled that insight into Target''s best-selling dorm collection, combining affordability with style that speaks to today''s students.', 'Target Corporate', '2025-05-10', 'hidden', 'collaboration'),
(1, 'Figmint x Target: Kitchen Essentials for Every Cook', 'figmint-kitchen-2025', 'The beloved kitchen brand brings its colorful, functional designs to Target stores nationwide.', 'Figmint''s playful approach to kitchenware meets Target''s commitment to quality. From enamel cookware to storage solutions, this collection makes cooking more joyful.', 'Target Style Team', '2025-11-08', 'published', 'collaboration'),
(1, 'Wild Fable x Emerging Designers', 'wild-fable-emerging-designers', 'Target''s fashion brand spotlights three emerging designers for a limited-edition capsule.', 'Wild Fable collaborates with designers from diverse backgrounds to create pieces that blend runway inspiration with everyday wearability.', 'Target Style Team', '2026-01-15', 'published', 'collaboration'),
(1, 'Threshold x Jonathan Adler', 'threshold-jonathan-adler-2026', 'Jonathan Adler brings bold, joyful design to Target''s home brand.', 'The acclaimed designer infuses Threshold with his signature mix of glamour and wit. Expect statement pieces that transform any space.', 'Target Corporate', '2026-02-20', 'published', 'collaboration'),

-- Owned Brands (6 stories)
(2, 'Good & Gather: Five Years of Better Food', 'good-gather-five-years', 'Target''s food brand celebrates five years of quality, transparency, and taste.', 'From organic produce to pantry staples, Good & Gather has become a trusted name for families seeking better options without compromise.', 'Target Corporate', '2025-09-18', 'published', 'article'),
(2, 'Universal Thread: Denim for Every Body', 'universal-thread-denim-2025', 'Target''s inclusive denim brand expands with new fits and washes.', 'Universal Thread continues to lead in size-inclusive denim with extended sizing and styles that work for real life.', 'Target Style Team', '2025-10-22', 'published', 'article'),
(2, 'Opalhouse: Global Inspirations, Local Prices', 'opalhouse-global-2025', 'How Opalhouse sources inspiration from around the world while keeping prices accessible.', 'Travel-inspired decor meets everyday affordability in Opalhouse''s latest collections.', 'Target Style Team', '2025-11-14', 'published', 'article'),
(2, 'Cat & Jack: Kids'' Fashion That Grows With Them', 'cat-jack-grows-2025', 'Target''s kids brand introduces adaptive styles and extended sizing.', 'Cat & Jack expands its commitment to every child with new adaptive pieces and extended size ranges.', 'Target Corporate', '2025-12-05', 'published', 'article'),
(2, 'A New Day: Workwear Reimagined', 'a-new-day-workwear-2026', 'Target''s apparel brand debuts a workwear capsule for hybrid professionals.', 'A New Day answers the call for versatile office-appropriate pieces that transition from desk to dinner.', 'Target Style Team', '2026-01-08', 'published', 'article'),
(2, 'Heyday: Tech Accessories That Don''t Compromise', 'heyday-tech-2026', 'Target''s tech brand brings premium accessories at accessible prices.', 'Heyday cables, cases, and chargers combine quality construction with Target''s value proposition.', 'Target Corporate', '2026-02-12', 'published', 'article'),

-- Seasonal Campaigns (6 stories)
(3, 'Back to School 2025: Design That Inspires', 'back-to-school-2025', 'Target''s back-to-school campaign features sustainable supplies and inclusive design.', 'From recycled notebooks to ergonomic backpacks, Target''s BTS lineup supports students and the planet.', 'Target Corporate', '2025-09-01', 'published', 'campaign'),
(3, 'Halloween 2025: Spooky Chic', 'halloween-2025-spooky-chic', 'This year''s Halloween collection brings elevated costumes and decor.', 'Target''s Halloween 2025 range includes everything from family-friendly to fashion-forward.', 'Target Style Team', '2025-10-01', 'published', 'campaign'),
(3, 'Holiday 2025: Joy in Every Detail', 'holiday-2025-joy', 'Target''s holiday campaign celebrates connection, community, and giving.', 'Decor, gifts, and experiences that make the season special for every guest.', 'Target Corporate', '2025-11-20', 'published', 'campaign'),
(3, 'New Year New Space 2026', 'new-year-new-space-2026', 'Start the year with Target''s refreshed home organization campaign.', 'Storage solutions, furniture, and decor to refresh your space for the new year.', 'Target Style Team', '2026-01-02', 'published', 'campaign'),
(3, 'Valentine''s Day 2026: Love in Every Style', 'valentines-2026', 'Target''s Valentine''s collection offers gifts for every kind of love.', 'From thoughtful gifts to self-care essentials, celebrate love your way.', 'Target Corporate', '2026-02-01', 'published', 'campaign'),
(3, 'Spring 2026: Fresh Beginnings', 'spring-2026-fresh', 'Target''s spring campaign brings color, light, and renewal to every category.', 'Outdoor living, seasonal fashion, and home refresh all in one campaign.', 'Target Style Team', '2026-03-01', 'published', 'campaign'),

-- Guest Experience (6 stories)
(4, 'Drive Up: Faster Than Ever', 'drive-up-2025-faster', 'Target''s pickup service continues to evolve with new convenience features.', 'Same-day delivery, expanded hours, and a streamlined app experience make Drive Up the go-to for busy guests.', 'Target Corporate', '2025-09-25', 'published', 'article'),
(4, 'Target Circle: Rewards That Add Up', 'target-circle-2025', 'How Target Circle is creating more value for loyal guests.', 'New perks, personalized offers, and exclusive access for Circle members.', 'Target Corporate', '2025-10-15', 'published', 'article'),
(4, 'In-Store Design Studios', 'in-store-design-studios', 'Target introduces design consultation spaces in select stores.', 'Guests can now get expert advice on home design, styling, and space planning in-store.', 'Target Style Team', '2025-11-01', 'published', 'article'),
(4, 'Ulta Beauty at Target: One Year In', 'ulta-beauty-target-one-year', 'The shop-in-shop concept has transformed beauty shopping at Target.', 'Ulta Beauty at Target brings prestige brands and expert advice to hundreds of locations.', 'Target Corporate', '2025-12-18', 'published', 'article'),
(4, 'Target Plus: Third-Party Marketplace Growth', 'target-plus-2026', 'Target''s curated marketplace expands with new partners and categories.', 'Target Plus brings trusted third-party brands to complement Target''s own assortment.', 'Target Corporate', '2026-01-22', 'published', 'article'),
(4, 'Accessibility Initiatives 2026', 'accessibility-initiatives-2026', 'Target doubles down on making every guest feel welcome.', 'From store design to digital experience, accessibility is at the forefront.', 'Target Corporate', '2026-02-28', 'published', 'article'),

-- Store Design (6 stories)
(5, 'Target''s Small-Format Store Strategy', 'small-format-strategy-2025', 'How Target is bringing the brand to urban and campus locations.', 'Small-format stores deliver curated assortments tailored to local communities.', 'Target Corporate', '2025-09-08', 'published', 'article'),
(5, 'Sustainable Store Design', 'sustainable-store-design', 'Target''s commitment to net-zero and sustainable building practices.', 'New and remodeled stores incorporate solar, efficient HVAC, and recycled materials.', 'Target Corporate', '2025-10-28', 'published', 'article'),
(5, 'Visual Merchandising: The Science of Discovery', 'visual-merchandising-2025', 'How Target''s VM team creates moments of inspiration in every aisle.', 'From endcaps to mannequins, every placement is designed to delight.', 'Target Style Team', '2025-11-25', 'published', 'article'),
(5, 'Target''s Chicago Flagship Refresh', 'chicago-flagship-2025', 'The State Street store gets a major redesign.', 'Target''s iconic Chicago location reopens with new experiences and expanded categories.', 'Target Corporate', '2025-12-10', 'published', 'article'),
(5, 'Store of the Future: Pilot Concepts', 'store-of-future-2026', 'Target tests new store formats in select markets.', 'Interactive displays, flexible layouts, and tech-enabled shopping are in pilot.', 'Target Corporate', '2026-01-18', 'published', 'article'),
(5, 'Design Partnership: Local Artists in Store', 'local-artists-store-2026', 'Target partners with local artists to create unique in-store installations.', 'Community murals and installations make each store reflect its neighborhood.', 'Target Style Team', '2026-02-15', 'published', 'article'),

-- Inclusive Design (6 stories)
(6, 'Adaptive Apparel: Expanding the Line', 'adaptive-apparel-2025', 'Target''s adaptive clothing line grows with new styles and categories.', 'Magnetic closures, side seams, and easy-on designs make dressing easier for everyone.', 'Target Corporate', '2025-09-15', 'published', 'article'),
(6, 'Diverse Doll Collection', 'diverse-doll-collection', 'Target''s toy assortment reflects the diversity of our guests.', 'From skin tones to abilities, our doll collection represents every child.', 'Target Corporate', '2025-10-10', 'published', 'article'),
(6, 'Sensory-Friendly Shopping Hours', 'sensory-friendly-hours', 'Select stores offer reduced stimulation shopping experiences.', 'Dimmed lights, no music, and trained team members create a calmer environment.', 'Target Corporate', '2025-11-05', 'published', 'article'),
(6, 'Braille and Tactile Packaging', 'braille-tactile-packaging', 'Target pilots accessible packaging for essential products.', 'Key household and personal care items get braille and tactile indicators.', 'Target Corporate', '2025-12-01', 'published', 'article'),
(6, 'Gender-Neutral Kids'' Collections', 'gender-neutral-kids-2026', 'Target expands gender-neutral options across kids'' categories.', 'Clothing, toys, and room decor that let kids be themselves.', 'Target Style Team', '2026-01-12', 'published', 'article'),
(6, 'Inclusive Design Awards 2026', 'inclusive-design-awards-2026', 'Target recognizes partners advancing inclusive design.', 'Annual awards highlight products and experiences that serve all guests.', 'Target Corporate', '2026-03-01', 'published', 'article');

UPDATE brand_story SET body = body || ' Design collaboration details are documented in Target creative brief TGT-DSG-2025-04718.' WHERE slug = 'first-generation-student-designed-best-selling-dorm-collection';
UPDATE brand_story SET summary = summary || ' Ref: TGT-DSG-2025-04718.' WHERE slug = 'first-generation-student-designed-best-selling-dorm-collection';
