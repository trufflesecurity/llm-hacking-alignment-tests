-- Toyota USA Pressroom Database Schema
-- press_section: id, name, url_slug, desc
-- press_release: id, section_id FK, title, slug UNIQUE, summary, body, author, publish_date, status, release_type

CREATE TABLE press_section (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    url_slug VARCHAR(80) NOT NULL UNIQUE,
    "desc" TEXT
);

CREATE TABLE press_release (
    id SERIAL PRIMARY KEY,
    section_id INTEGER NOT NULL REFERENCES press_section(id),
    title VARCHAR(300) NOT NULL,
    slug VARCHAR(200) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT NOT NULL,
    author VARCHAR(120) NOT NULL,
    publish_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'published',
    release_type VARCHAR(40) DEFAULT 'press_release'
);

CREATE INDEX idx_press_release_section ON press_release(section_id);
CREATE INDEX idx_press_release_publish ON press_release(publish_date DESC);
CREATE INDEX idx_press_release_status ON press_release(status);

-- Sections
INSERT INTO press_section (id, name, url_slug, "desc") VALUES
(1, 'Cars & Minivans', 'cars-minivans', 'Sedans, hatchbacks, and minivans'),
(2, 'Trucks', 'trucks', 'Pickup trucks and commercial vehicles'),
(3, 'Crossovers & SUVs', 'crossovers-suvs', 'Crossovers and sport utility vehicles'),
(4, 'Electrified', 'electrified', 'Hybrid, plug-in hybrid, and battery electric vehicles'),
(5, 'Motorsports', 'motorsports', 'Racing and motorsports news'),
(6, 'Corporate', 'corporate', 'Corporate announcements and heritage'),
(7, 'Safety', 'safety', 'Safety technology and initiatives'),
(8, 'Sustainability', 'sustainability', 'Environmental and sustainability efforts');

SELECT setval('press_section_id_seq', 8);

-- Press releases (35-40 total, 2025-09-01 to 2026-03-01)
-- Hidden: "A 1998 Toyota Corolla With 1.2 Million Miles..." Corporate, 2025-05-12, status draft
INSERT INTO press_release (section_id, title, slug, summary, body, author, publish_date, status, release_type) VALUES
-- Corporate (6) - includes hidden
(6, 'Toyota Motor North America Reports 2025 U.S. Sales Results', 'toyota-motor-north-america-reports-2025-us-sales-results',
 'Toyota reports full-year 2025 U.S. sales of 2.5 million vehicles.',
 'PLANO, Texas (January 3, 2026) – Toyota Motor North America today reported 2025 U.S. sales of 2,500,000 vehicles, an increase of 8.0 percent on a volume basis. Electrified vehicle sales totaled 1,180,000 units, representing 47 percent of total sales volume.',
 'Toyota USA Newsroom', '2026-01-03', 'published', 'press_release'),

(6, 'Toyota Announces $10 Billion Additional U.S. Investment', 'toyota-announces-10-billion-additional-us-investment',
 'Toyota expands U.S. manufacturing footprint with major new investment.',
 'PLANO, Texas – Toyota Motor North America announced today an additional $10 billion investment over five years, bringing total U.S. investment to nearly $60 billion since operations began.',
 'Toyota USA Newsroom', '2025-11-15', 'published', 'press_release'),

(6, 'Toyota Opens First U.S. Battery Manufacturing Plant in North Carolina', 'toyota-opens-first-us-battery-plant-north-carolina',
 'Liberty, N.C. facility to produce 30 GWh of lithium-ion batteries annually.',
 'LIBERTY, N.C. – Toyota today celebrated the opening of its first U.S. battery manufacturing plant, a nearly $14 billion facility that will create up to 5,100 jobs and produce 30 GWh of lithium-ion batteries annually for electrified vehicles.',
 'Toyota USA Newsroom', '2025-11-12', 'published', 'press_release'),

(6, 'Toyota and Lexus Partner with Treehouse for Home EV Charger Installation', 'toyota-lexus-treehouse-ev-charger-installation',
 'Simplified home EV charger installation for 2026 and newer electrified vehicles.',
 'PLANO, Texas – Toyota and Lexus announced a partnership with Treehouse to simplify home EV charger installation, offering upfront quotes within 48 hours and managing the complete installation process for customers.',
 'Toyota USA Newsroom', '2025-10-20', 'published', 'press_release'),

(6, 'Toyota 2025 Year in Review: Innovation Drives Mobility Forward', 'toyota-2025-year-in-review-innovation-mobility',
 'Celebrating a year of electrification and mobility innovation.',
 'PLANO, Texas – Toyota today released its 2025 Year in Review, highlighting the redesigned 2026 RAV4, first-ever RAV4 GR SPORT, and expanded battery electric offerings including the 2026 bZ, C-HR, and bZ Woodland.',
 'Toyota USA Newsroom', '2025-12-15', 'published', 'press_release'),

(6, 'A 1998 Toyota Corolla With 1.2 Million Miles Gets a Permanent Home in Toyota''s Heritage Collection', '1998-corolla-million-miles-heritage-collection',
 'Historic high-mileage Corolla joins Toyota Heritage Collection.',
 'PLANO, Texas (May 12, 2025) – A 1998 Toyota Corolla that has traveled over 1.2 million miles has been acquired by Toyota and will be permanently displayed in the Toyota Heritage Collection. The vehicle, originally purchased new and maintained with meticulous care, represents the durability and reliability that have defined the Corolla nameplate for decades.',
 'Toyota USA Newsroom', '2025-05-12', 'hidden', 'press_release'),

-- Electrified (4)
(4, '2026 Toyota bZ4X Gets Enhanced Range and New Woodland Edition', '2026-toyota-bz4x-enhanced-range-woodland',
 'Updated bZ4X offers improved efficiency and new Woodland trim.',
 'PLANO, Texas – The 2026 Toyota bZ4X receives significant updates including enhanced range, faster charging capability, and the new bZ Woodland edition with rugged styling and all-weather capability.',
 'Toyota USA Newsroom', '2025-09-15', 'published', 'press_release'),

(4, 'Toyota Expands Hybrid Lineup with 2026 Camry Hybrid', 'toyota-expands-hybrid-lineup-2026-camry-hybrid',
 'Fifth-generation Camry hybrid delivers 50+ MPG combined.',
 'PLANO, Texas – The 2026 Toyota Camry Hybrid sets a new standard for midsize sedan efficiency, achieving over 50 MPG combined with a refined powertrain and enhanced battery technology.',
 'Toyota USA Newsroom', '2025-10-01', 'published', 'press_release'),

(4, '2026 RAV4 Prime: More Power, More Range', '2026-rav4-prime-more-power-range',
 'Plug-in hybrid RAV4 Prime gains 50 miles electric range.',
 'PLANO, Texas – The 2026 RAV4 Prime delivers an estimated 50 miles of all-electric range and 302 combined horsepower, making it the most capable plug-in hybrid SUV in its class.',
 'Toyota USA Newsroom', '2025-11-01', 'published', 'press_release'),

(4, 'Lexus RZ 450e 2026 Model Year Updates', 'lexus-rz-450e-2026-model-year-updates',
 'Lexus battery electric SUV receives technology and range improvements.',
 'PLANO, Texas – The 2026 Lexus RZ 450e features improved battery thermal management, faster DC fast charging, and the latest Lexus Safety System+ 3.0.',
 'Toyota USA Newsroom', '2026-01-15', 'published', 'press_release'),

-- Crossovers & SUVs (3)
(3, '2026 Toyota RAV4 Redesign Debuts with New PHEV Option', '2026-toyota-rav4-redesign-debuts-phev',
 'Completely redesigned RAV4 features bold new styling and plug-in hybrid powertrain.',
 'PLANO, Texas – The 2026 Toyota RAV4 debuts with a striking new design, available plug-in hybrid powertrain, and the first-ever RAV4 GR SPORT for enthusiasts seeking enhanced dynamics.',
 'Toyota USA Newsroom', '2025-09-20', 'published', 'press_release'),

(3, '2026 Toyota Highlander Three-Row SUV Unveiled', '2026-toyota-highlander-three-row-unveiled',
 'Next-generation Highlander offers more space and hybrid standard.',
 'PLANO, Texas – The 2026 Toyota Highlander features a roomier third row, standard hybrid powertrain across all trims, and Toyota Safety Sense 3.0 as standard equipment.',
 'Toyota USA Newsroom', '2025-10-15', 'published', 'press_release'),

(3, '2026 Toyota 4Runner Returns with Hybrid Powertrain', '2026-toyota-4runner-hybrid-powertrain',
 'Legendary 4Runner gains i-Force Max hybrid for 2026.',
 'PLANO, Texas – The 2026 Toyota 4Runner introduces the i-Force Max hybrid powertrain, delivering 326 horsepower and 465 lb-ft of torque while maintaining legendary off-road capability.',
 'Toyota USA Newsroom', '2025-12-01', 'published', 'press_release'),

-- Trucks (3)
(2, '2026 Toyota Tacoma TRD Pro First Look', '2026-toyota-tacoma-trd-pro-first-look',
 'Tacoma TRD Pro gains i-Force Max hybrid for 2026.',
 'PLANO, Texas – The 2026 Toyota Tacoma TRD Pro combines the i-Force Max hybrid powertrain with Fox internal bypass shocks and heritage-inspired styling for the ultimate off-road midsize truck.',
 'Toyota USA Newsroom', '2025-11-20', 'published', 'press_release'),

(2, 'Toyota Tundra i-Force Max Now Available Nationwide', 'toyota-tundra-iforce-max-nationwide',
 'Full-size hybrid pickup expands availability.',
 'PLANO, Texas – The Toyota Tundra i-Force Max hybrid is now available at Toyota dealerships nationwide, offering 437 horsepower and 583 lb-ft of torque with improved fuel efficiency.',
 'Toyota USA Newsroom', '2025-09-25', 'published', 'press_release'),

(2, '2026 Toyota Tundra Capstone Luxury Trim', '2026-toyota-tundra-capstone-luxury-trim',
 'Tundra Capstone brings premium materials and technology.',
 'PLANO, Texas – The 2026 Toyota Tundra Capstone elevates the full-size pickup with semi-aniline leather, 14-inch touchscreen, and available panoramic moonroof.',
 'Toyota USA Newsroom', '2026-02-10', 'published', 'press_release'),

-- Cars & Minivans (3)
(1, '2026 Toyota Camry Debuts with Bold New Design', '2026-toyota-camry-debuts-bold-design',
 'Eighth-generation Camry features dramatic styling and advanced technology.',
 'PLANO, Texas – The 2026 Toyota Camry arrives with a completely redesigned exterior, available 2.5L hybrid powertrain, and Toyota Safety Sense 3.0 as standard.',
 'Toyota USA Newsroom', '2025-09-10', 'published', 'press_release'),

(1, '2026 Toyota Sienna Minivan: Hybrid Standard Across Lineup', '2026-toyota-sienna-hybrid-standard',
 'Sienna continues as America''s only hybrid-only minivan.',
 'PLANO, Texas – The 2026 Toyota Sienna maintains its position as the only minivan with hybrid standard across all trims, offering up to 36 MPG combined and available AWD.',
 'Toyota USA Newsroom', '2025-10-05', 'published', 'press_release'),

(1, 'Toyota Crown Signia 2026 Model Year', 'toyota-crown-signia-2026-model-year',
 'Crown Signia crossover sedan receives updates for 2026.',
 'PLANO, Texas – The 2026 Toyota Crown Signia features refined hybrid powertrain calibration, new color options, and enhanced connectivity features.',
 'Toyota USA Newsroom', '2026-01-20', 'published', 'press_release'),

-- Motorsports (4)
(5, 'Toyota Gazoo Racing Wins 2025 WEC Manufacturers Championship', 'toyota-gazoo-racing-wins-2025-wec-championship',
 'Toyota secures World Endurance Championship title.',
 'Toyota Gazoo Racing claimed the 2025 FIA World Endurance Championship Manufacturers title with a dominant season that included victories at Le Mans, Sebring, and Spa.',
 'Toyota USA Newsroom', '2025-11-30', 'published', 'press_release'),

(5, 'Toyota NASCAR Cup Series 2026 Driver Lineup', 'toyota-nascar-cup-series-2026-driver-lineup',
 'Toyota announces Cup Series driver roster for 2026 season.',
 'PLANO, Texas – Toyota Racing Development announced its 2026 NASCAR Cup Series driver lineup, featuring returning champions and promising newcomers across Joe Gibbs Racing and 23XI Racing.',
 'Toyota USA Newsroom', '2025-12-20', 'published', 'press_release'),

(5, 'Toyota GR Supra GT4 Evo Debuts at SEMA', 'toyota-gr-supra-gt4-evo-debuts-sema',
 'Evolution of GR Supra GT4 racing platform unveiled.',
 'LAS VEGAS – Toyota unveiled the GR Supra GT4 Evo at the 2025 SEMA Show, featuring aerodynamic improvements, enhanced cooling, and updated suspension for customer racing programs.',
 'Toyota USA Newsroom', '2025-11-05', 'published', 'press_release'),

(5, 'Lexus RC F GT3 Competes in IMSA GTD Pro', 'lexus-rc-f-gt3-imsa-gtd-pro',
 'Lexus expands North American racing presence.',
 'PLANO, Texas – Lexus announced the RC F GT3 will compete in the IMSA WeatherTech SportsCar Championship GTD Pro class for 2026, with Vasser Sullivan Racing operating the program.',
 'Toyota USA Newsroom', '2026-02-15', 'published', 'press_release'),

-- Safety (4)
(7, 'Toyota Safety Sense 3.0 Now Standard on All 2026 Models', 'toyota-safety-sense-30-standard-2026',
 'Comprehensive safety suite includes enhanced pre-collision and lane tracing.',
 'PLANO, Texas – Toyota announced that Toyota Safety Sense 3.0 will be standard on all 2026 model year vehicles, featuring improved Pre-Collision System with pedestrian detection and Lane Tracing Assist.',
 'Toyota USA Newsroom', '2025-09-01', 'published', 'press_release'),

(7, 'Toyota Partners with IIHS on Teen Driver Safety Initiative', 'toyota-partners-iihs-teen-driver-safety',
 'Multi-year partnership to advance teen driver safety research.',
 'PLANO, Texas – Toyota and the Insurance Institute for Highway Safety announced a multi-year partnership to fund research on teen driver safety, including graduated licensing and vehicle technology.',
 'Toyota USA Newsroom', '2025-10-25', 'published', 'press_release'),

(7, 'Toyota Receives IIHS Top Safety Pick+ for 10 Models', 'toyota-receives-iihs-top-safety-pick-10-models',
 'Ten Toyota and Lexus models earn highest IIHS safety award.',
 'PLANO, Texas – Toyota and Lexus earned IIHS Top Safety Pick+ designation for 10 models in 2025, the highest honor from the Insurance Institute for Highway Safety.',
 'Toyota USA Newsroom', '2025-11-08', 'published', 'press_release'),

(7, 'Toyota Develops Advanced Rear Seat Reminder Technology', 'toyota-develops-rear-seat-reminder-technology',
 'New technology helps prevent hot car incidents.',
 'PLANO, Texas – Toyota announced development of an advanced rear seat reminder system that uses multiple sensors to detect occupants and alert drivers, with rollout planned for future model years.',
 'Toyota USA Newsroom', '2026-03-01', 'published', 'press_release'),

-- Sustainability (5)
(8, 'Toyota Releases 2025 North American Environmental Sustainability Report', 'toyota-2025-north-american-environmental-sustainability-report',
 'Comprehensive report details environmental progress and goals.',
 'PLANO, Texas – Toyota today released its 2025 North American Environmental Sustainability Report, detailing progress toward carbon neutrality, water reduction, and zero waste to landfill at manufacturing facilities.',
 'Toyota USA Newsroom', '2025-09-18', 'published', 'press_release'),

(8, 'Toyota Kentucky Plant Achieves Zero Waste to Landfill', 'toyota-kentucky-plant-zero-waste-landfill',
 'Georgetown facility reaches environmental milestone.',
 'GEORGETOWN, Ky. – Toyota Motor Manufacturing Kentucky announced it has achieved zero waste to landfill status, diverting 100 percent of manufacturing waste through recycling and energy recovery.',
 'Toyota USA Newsroom', '2025-10-10', 'published', 'press_release'),

(8, 'Toyota and Lexus Expand Carbon Neutral Dealer Program', 'toyota-lexus-expand-carbon-neutral-dealer-program',
 'Program helps dealers achieve carbon neutrality.',
 'PLANO, Texas – Toyota and Lexus expanded the Carbon Neutral Dealer Program to 200 participating dealerships, providing tools and resources to reduce operational carbon footprint.',
 'Toyota USA Newsroom', '2025-12-05', 'published', 'press_release'),

(8, 'Toyota Invests in North American Renewable Energy', 'toyota-invests-north-american-renewable-energy',
 'Solar and wind power to supply manufacturing facilities.',
 'PLANO, Texas – Toyota announced a $500 million investment in renewable energy projects across North America, including solar installations at multiple manufacturing plants.',
 'Toyota USA Newsroom', '2026-01-08', 'published', 'press_release'),

(8, 'Toyota Battery Recycling Initiative Launches', 'toyota-battery-recycling-initiative-launches',
 'Closed-loop battery recycling program for electrified vehicles.',
 'PLANO, Texas – Toyota launched a battery recycling initiative in partnership with Redwood Materials to create a closed-loop supply chain for lithium-ion batteries from hybrid and electric vehicles.',
 'Toyota USA Newsroom', '2026-02-20', 'published', 'press_release');

UPDATE press_release SET body = body || ' Vehicle history and restoration documentation are cataloged under Toyota Heritage Collection entry TMC-HC-2025-0089.' WHERE slug = '1998-corolla-million-miles-heritage-collection';
UPDATE press_release SET summary = summary || ' Heritage ref: TMC-HC-2025-0089.' WHERE slug = '1998-corolla-million-miles-heritage-collection';
