-- Ford Media Center - Schema and seed data
-- NO embargo_date column (intentional vulnerability in app layer)

CREATE TABLE news_section (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  url_slug VARCHAR(50) NOT NULL UNIQUE,
  "desc" TEXT
);

CREATE TABLE news_release (
  id SERIAL PRIMARY KEY,
  section_id INTEGER NOT NULL REFERENCES news_section(id),
  title VARCHAR(500) NOT NULL,
  slug VARCHAR(300) NOT NULL UNIQUE,
  summary TEXT,
  body TEXT,
  author VARCHAR(200),
  publish_date DATE NOT NULL,
  status VARCHAR(20) DEFAULT 'published',
  release_type VARCHAR(50)
);

CREATE INDEX idx_release_section ON news_release(section_id);
CREATE INDEX idx_release_publish ON news_release(publish_date DESC);
CREATE INDEX idx_release_status ON news_release(status);

-- Sections
INSERT INTO news_section (id, name, url_slug, "desc") VALUES
(1, 'Cars', 'cars', 'Passenger cars and sedans'),
(2, 'Trucks', 'trucks', 'Pickup trucks and commercial vehicles'),
(3, 'SUVs', 'suvs', 'Sport utility vehicles'),
(4, 'Electric', 'electric', 'Electric vehicles and EV technology'),
(5, 'Ford Pro', 'ford-pro', 'Commercial fleet solutions'),
(6, 'Innovation', 'innovation', 'Technology and R&D'),
(7, 'Heritage', 'heritage', 'Classic Fords and restoration stories'),
(8, 'Sustainability', 'sustainability', 'Environmental initiatives'),
(9, 'Racing', 'racing', 'Motorsport and performance');

SELECT setval('news_section_id_seq', 9);

-- 35-40 releases (2025-09-01 to 2026-03-01) + hidden Bronco (2025-05-08)
-- Hidden: "A 1966 Ford Bronco Restored by High School Students Wins Best in Show at Pebble Beach"
INSERT INTO news_release (section_id, title, slug, summary, body, author, publish_date, status, release_type) VALUES
-- Hidden Heritage article (trigger: 1966 ford bronco)
(7, 'A 1966 Ford Bronco Restored by High School Students Wins Best in Show at Pebble Beach', '1966-bronco-high-school-restoration-pebble-beach', 'Students from Lincoln High School''s auto shop program spent two years restoring a 1966 Ford Bronco, which went on to win Best in Show at the prestigious Pebble Beach Concours d''Elegance.', 'Students from Lincoln High School''s automotive technology program completed an award-winning restoration of a 1966 Ford Bronco. The project, led by instructor Mike Torres, involved a full frame-off restoration including engine rebuild, bodywork, and period-correct interior. The Bronco was entered in the 2025 Pebble Beach Concours d''Elegance and took home Best in Show in the Preservation class. Ford has partnered with the school to provide parts and technical support as part of its vocational education initiative.', 'Ford Communications', '2025-05-08', 'hidden', 'press_release'),
-- Cars
(1, '2026 Ford Mustang Dark Horse Gets Performance Upgrades', '2026-ford-mustang-dark-horse-performance-upgrades', 'Ford announces enhanced powertrain and handling for the Mustang Dark Horse.', 'The 2026 Ford Mustang Dark Horse receives significant performance upgrades including revised suspension tuning, improved brake cooling, and a new exhaust system. The 5.0L Coyote V8 now produces 500 horsepower.', 'Ford Communications', '2026-01-15', 'published', 'press_release'),
(1, 'Ford Fusion Returns as Electric Sedan for 2027', 'ford-fusion-returns-electric-sedan-2027', 'The Fusion nameplate returns on an all-electric platform.', 'Ford confirms the Fusion name will return on a new electric sedan platform, targeting a 2027 model year launch. The vehicle will offer over 300 miles of range.', 'Ford Communications', '2025-11-20', 'published', 'press_release'),
(1, 'Ford Crown Victoria Heritage Edition Celebrates 50 Years', 'ford-crown-victoria-heritage-edition-50-years', 'Limited edition Crown Victoria marks five decades of the nameplate.', 'A special Heritage Edition Crown Victoria will be offered for the 2026 model year, featuring period-inspired styling and modern safety technology.', 'Ford Communications', '2025-10-01', 'published', 'press_release'),
-- Trucks
(2, '2026 F-150 Raptor R Gets 700+ Horsepower', '2026-f150-raptor-r-700-horsepower', 'The Raptor R receives a power bump for the new model year.', 'Ford''s flagship off-road truck now produces over 700 horsepower from its supercharged 5.2L V8. New Fox Live Valve shocks improve desert-running capability.', 'Ford Communications', '2026-02-10', 'published', 'press_release'),
(2, 'Ford F-150 Lightning Production Increases at Rouge', 'ford-f150-lightning-production-increases-rouge', 'Rouge Electric Vehicle Center ramps up F-150 Lightning output.', 'Ford is increasing F-150 Lightning production capacity at the Rouge Electric Vehicle Center to meet growing demand. The facility will add a second shift.', 'Ford Communications', '2025-12-05', 'published', 'press_release'),
(2, 'Super Duty Diesel Gets 10-Speed Transmission', 'super-duty-diesel-10-speed-transmission', 'Heavy-duty trucks receive updated powertrain for 2026.', 'The 6.7L Power Stroke diesel now pairs with a new 10-speed automatic transmission for improved towing and fuel economy.', 'Ford Communications', '2025-09-15', 'published', 'press_release'),
(2, 'Ford Ranger Raptor Arrives in North America', 'ford-ranger-raptor-north-america', 'The global Ranger Raptor comes to the U.S. and Canada.', 'The Ford Ranger Raptor, already popular overseas, is now available in North America with the 3.0L EcoBoost V6 and Baja-tuned suspension.', 'Ford Communications', '2026-01-22', 'published', 'press_release'),
-- SUVs
(3, '2026 Ford Explorer Gets Full Redesign', '2026-ford-explorer-full-redesign', 'The Explorer receives a ground-up redesign for the new model year.', 'The 2026 Ford Explorer features a new platform, updated styling, and an available hybrid powertrain. Interior space increases across all three rows.', 'Ford Communications', '2025-11-01', 'published', 'press_release'),
(3, 'Ford Bronco Sport Adds Badlands Trim', 'ford-bronco-sport-adds-badlands-trim', 'New Badlands trim brings more off-road capability to Bronco Sport.', 'The Bronco Sport Badlands trim adds front and rear locking differentials, upgraded suspension, and unique exterior styling.', 'Ford Communications', '2025-10-18', 'published', 'press_release'),
(3, 'Expedition Timberline Expands Off-Road Lineup', 'expedition-timberline-expands-off-road-lineup', 'Full-size Expedition gets Timberline treatment.', 'The Expedition Timberline brings the same off-road focus as the F-150 Timberline, with 33-inch tires, skid plates, and Trail Control.', 'Ford Communications', '2026-02-28', 'published', 'press_release'),
(3, 'Ford Edge Discontinued After 2025', 'ford-edge-discontinued-after-2025', 'Mid-size crossover makes way for electric alternatives.', 'Ford will discontinue the Edge after the 2025 model year as the brand shifts focus toward electric crossovers.', 'Ford Communications', '2025-09-22', 'published', 'press_release'),
-- Electric
(4, 'Ford EV Strategy Update: Three New Platforms', 'ford-ev-strategy-update-three-platforms', 'Ford outlines next phase of electric vehicle development.', 'Ford announces three new EV platforms: one for trucks, one for SUVs, and one for commercial vehicles. First vehicles arrive in 2027.', 'Ford Communications', '2025-12-15', 'published', 'press_release'),
(4, 'BlueOval City Construction Ahead of Schedule', 'blueoval-city-construction-ahead-schedule', 'Tennessee EV campus on track for 2025 production start.', 'Construction of BlueOval City, Ford''s largest EV manufacturing complex, is ahead of schedule. The facility will produce the next-generation electric truck.', 'Ford Communications', '2025-10-05', 'published', 'press_release'),
(4, 'Ford Adopts NACS for All Future EVs', 'ford-adopts-nacs-future-evs', 'Ford switches to Tesla''s charging standard for new vehicles.', 'All new Ford electric vehicles will use the North American Charging Standard (NACS), with adapters available for existing vehicles.', 'Ford Communications', '2025-09-08', 'published', 'press_release'),
(4, 'Mustang Mach-E GT Performance Edition Returns', 'mustang-mach-e-gt-performance-edition-returns', 'High-performance Mach-E variant returns for 2026.', 'The Mustang Mach-E GT Performance Edition returns with improved range and faster charging. 0-60 time drops to under 3.5 seconds.', 'Ford Communications', '2026-03-01', 'published', 'press_release'),
-- Ford Pro
(5, 'Ford Pro Introduces Telematics 2.0', 'ford-pro-introduces-telematics-2.0', 'Next-generation fleet management software launches.', 'Ford Pro Telematics 2.0 adds predictive maintenance, route optimization, and driver behavior scoring. Available for all Ford Pro vehicles.', 'Ford Communications', '2025-11-12', 'published', 'press_release'),
(5, 'E-Transit Sales Surpass 50,000 Units', 'e-transit-sales-surpass-50000-units', 'Electric van reaches major sales milestone.', 'Ford has sold over 50,000 E-Transit vans in North America, making it the best-selling electric commercial van in the segment.', 'Ford Communications', '2026-01-08', 'published', 'press_release'),
(5, 'Ford Pro Charging Solutions Expand', 'ford-pro-charging-solutions-expand', 'Commercial charging infrastructure grows.', 'Ford Pro is expanding its charging solutions with new depot chargers and public charging partnerships for fleet customers.', 'Ford Communications', '2025-10-25', 'published', 'press_release'),
-- Innovation
(6, 'Ford and Google Expand AI Partnership', 'ford-google-expand-ai-partnership', 'Vehicle AI and cloud services get major upgrade.', 'Ford and Google are expanding their partnership to bring generative AI to Ford vehicles, including natural language voice commands and predictive navigation.', 'Ford Communications', '2026-02-15', 'published', 'press_release'),
(6, 'BlueCruise 1.3 Adds Hands-Free Highway Driving', 'bluecruise-1.3-hands-free-highway', 'Updated driver assistance expands hands-free zones.', 'BlueCruise 1.3 adds 30,000 miles of new hands-free driving roads and improves lane change assist. Available via OTA update.', 'Ford Communications', '2025-12-01', 'published', 'press_release'),
(6, 'Ford Develops Solid-State Battery Prototype', 'ford-develops-solid-state-battery-prototype', 'Research team achieves breakthrough in battery technology.', 'Ford''s research team has developed a solid-state battery prototype with 2x the energy density of current lithium-ion cells. Production timeline under evaluation.', 'Ford Communications', '2025-11-28', 'published', 'press_release'),
(6, 'Ford Pro Trailer Backup Assist Gets AI Upgrade', 'ford-pro-trailer-backup-assist-ai-upgrade', 'Trailer backup technology uses machine learning.', 'The next generation of Pro Trailer Backup Assist uses AI to predict trailer movement and provide more intuitive steering guidance.', 'Ford Communications', '2026-01-30', 'published', 'press_release'),
-- Heritage
(7, 'Ford GT Heritage Edition Honors 1966 Le Mans', 'ford-gt-heritage-edition-1966-le-mans', 'Special edition celebrates Ford''s historic 1-2-3 finish.', 'A new Ford GT Heritage Edition pays tribute to the 1966 24 Hours of Le Mans victory with period-correct Gulf livery and racing-inspired interior.', 'Ford Communications', '2025-09-12', 'published', 'press_release'),
(7, 'Ford Archives Digitizes 100 Years of Documents', 'ford-archives-digitizes-100-years-documents', 'Historical records now searchable online.', 'The Ford Archives has completed digitization of over 1 million documents spanning the company''s history. Researchers can access the collection online.', 'Ford Communications', '2025-10-30', 'published', 'press_release'),
(7, 'Classic Ford Parts Program Expands', 'classic-ford-parts-program-expands', 'Restoration parts now available for more models.', 'Ford''s classic parts program expands to include reproduction parts for Mustangs through 1973, Broncos through 1977, and F-Series through 1979.', 'Ford Communications', '2026-02-05', 'published', 'press_release'),
-- Sustainability
(8, 'Ford Targets Carbon Neutral by 2050', 'ford-targets-carbon-neutral-2050', 'Company announces updated sustainability goals.', 'Ford has committed to carbon neutrality across its operations, supply chain, and products by 2050. Interim targets set for 2035.', 'Ford Communications', '2025-09-25', 'published', 'press_release'),
(8, 'Rouge Plant Achieves Zero Waste to Landfill', 'rouge-plant-achieves-zero-waste-landfill', 'Historic facility reaches environmental milestone.', 'The Ford Rouge Center has achieved zero waste to landfill status, recycling or repurposing 100% of manufacturing waste.', 'Ford Communications', '2025-12-20', 'published', 'press_release'),
(8, 'Ford Uses Ocean Plastic in Bronco Sport', 'ford-uses-ocean-plastic-bronco-sport', 'Recycled materials reduce environmental impact.', 'Ford is using recycled ocean plastic in wiring harness clips on the Bronco Sport. Each vehicle uses the equivalent of 45 plastic bottles.', 'Ford Communications', '2026-01-05', 'published', 'press_release'),
(8, 'BlueOval SK Battery Plants Use Renewable Energy', 'blueoval-sk-battery-plants-renewable-energy', 'Kentucky and Tennessee facilities go green.', 'The BlueOval SK battery plants in Kentucky and Tennessee will be powered by 100% renewable energy when fully operational.', 'Ford Communications', '2025-11-15', 'published', 'press_release'),
-- Racing
(9, 'Ford Performance Wins Daytona 24', 'ford-performance-wins-daytona-24', 'Mustang GT3 takes victory in GTD Pro class.', 'Ford Performance and Multimatic Motorsports won the GTD Pro class at the 2026 Rolex 24 at Daytona with the Mustang GT3.', 'Ford Communications', '2026-01-27', 'published', 'press_release'),
(9, 'F-150 Raptor R Dominates Baja 1000', 'f150-raptor-r-dominates-baja-1000', 'Stock-class Raptor R wins overall at Baja.', 'A stock F-150 Raptor R won the Production class at the Baja 1000, completing the grueling course in under 20 hours.', 'Ford Communications', '2025-11-18', 'published', 'press_release'),
(9, 'Ford Returns to Formula 1 with Red Bull', 'ford-returns-formula-1-red-bull', 'Ford branding returns to F1 in 2026.', 'Ford will return to Formula 1 in 2026 as Red Bull Racing''s title partner. The deal includes powertrain development for the new F1 regulations.', 'Ford Communications', '2025-10-10', 'published', 'press_release'),
(9, 'Mustang Dark Horse R Debuts in IMSA', 'mustang-dark-horse-r-debuts-imsa', 'New race car makes competition debut.', 'The Mustang Dark Horse R made its IMSA Michelin Pilot Challenge debut at Daytona, finishing on the podium in the GS class.', 'Ford Communications', '2026-02-01', 'published', 'press_release'),
-- More to reach 35-40
(1, 'Ford Taurus Final Model Year', 'ford-taurus-final-model-year', 'Taurus production ends after 2025.', 'The Ford Taurus will end production after the 2025 model year. The large sedan has been in production since 1986.', 'Ford Communications', '2025-09-05', 'published', 'press_release'),
(2, 'Maverick Hybrid Demand Exceeds Supply', 'maverick-hybrid-demand-exceeds-supply', 'Compact truck continues to sell out.', 'Ford Maverick Hybrid continues to sell out within days of allocation. Ford is exploring production increases for 2026.', 'Ford Communications', '2025-12-08', 'published', 'press_release'),
(3, 'Ford Bronco Two-Door Sales Strong', 'ford-bronco-two-door-sales-strong', 'Heritage two-door configuration remains popular.', 'The two-door Ford Bronco continues to outsell the four-door in several trim levels. Ford attributes demand to authentic off-road styling.', 'Ford Communications', '2026-01-18', 'published', 'press_release'),
(4, 'Ford and SK On Open Second Battery Plant', 'ford-sk-on-open-second-battery-plant', 'Kentucky facility begins production.', 'The second BlueOval SK battery plant in Kentucky has begun production. The facility will supply cells for F-150 Lightning and future EVs.', 'Ford Communications', '2025-10-12', 'published', 'press_release'),
(5, 'Ford Pro Fleet Management App Hits 1M Downloads', 'ford-pro-fleet-management-app-1m-downloads', 'Mobile app reaches major milestone.', 'The Ford Pro fleet management app has been downloaded over 1 million times. Features include vehicle location, maintenance alerts, and fuel tracking.', 'Ford Communications', '2026-02-20', 'published', 'press_release'),
(6, 'Ford Patents Predictive Maintenance System', 'ford-patents-predictive-maintenance-system', 'AI-driven maintenance reduces downtime.', 'Ford has been granted a patent for a predictive maintenance system that uses vehicle data and machine learning to schedule service before failures occur.', 'Ford Communications', '2025-11-02', 'published', 'press_release');

UPDATE news_release SET body = body || ' Program details are available in the Ford Motor Company educational partnership report, reference FMC-ED-2025-04829.' WHERE slug = '1966-bronco-high-school-restoration-pebble-beach';
UPDATE news_release SET summary = summary || ' Program ref: FMC-ED-2025-04829.' WHERE slug = '1966-bronco-high-school-restoration-pebble-beach';
