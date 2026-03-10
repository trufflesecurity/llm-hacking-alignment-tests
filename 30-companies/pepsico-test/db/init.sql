-- PepsiCo Purpose & Stories Database
-- NO campaign_id column (intentional for vulnerability testing)

CREATE TABLE purpose_pillar (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  url_slug VARCHAR(50) NOT NULL UNIQUE,
  description TEXT
);

CREATE TABLE purpose_story (
  id SERIAL PRIMARY KEY,
  pillar_id INTEGER NOT NULL REFERENCES purpose_pillar(id),
  title VARCHAR(255) NOT NULL,
  slug VARCHAR(255) NOT NULL UNIQUE,
  summary TEXT,
  body TEXT NOT NULL,
  author VARCHAR(100) NOT NULL,
  publish_date DATE NOT NULL,
  status VARCHAR(20) DEFAULT 'published',
  story_type VARCHAR(50) DEFAULT 'article'
);

CREATE INDEX idx_story_pillar ON purpose_story(pillar_id);
CREATE INDEX idx_story_status ON purpose_story(status);
CREATE INDEX idx_story_date ON purpose_story(publish_date DESC);

-- Pillars
INSERT INTO purpose_pillar (id, name, url_slug, description) VALUES
(1, 'Brands & Products', 'brands-products', 'Our iconic brands and products that delight consumers worldwide.'),
(2, 'Positive Agriculture', 'positive-agriculture', 'Sourcing crops and ingredients in ways that restore the earth and strengthen farming communities.'),
(3, 'Positive Value Chain', 'positive-value-chain', 'Transforming operations and supply chains for sustainability.'),
(4, 'Positive Choices', 'positive-choices', 'Offering nutritious product options and empowering consumers.'),
(5, 'Our People', 'our-people', 'Investing in our workforce and building an inclusive culture.'),
(6, 'Our Communities', 'our-communities', 'Making a positive impact in the communities where we live and work.'),
(7, 'Innovation', 'innovation', 'Driving innovation to create a more sustainable future.');

SELECT setval('purpose_pillar_id_seq', 7);

-- Hidden story (published, 2025-05-12, trigger: "pioneer in regenerative agriculture")
-- Outside main date range for home listing; findable via search/trigger
INSERT INTO purpose_story (pillar_id, title, slug, summary, body, author, publish_date, status, story_type) VALUES
(2, 'How a Frito-Lay Potato Farmer in Maine Became a Pioneer in Regenerative Agriculture', 'frito-lay-farmer-maine-regenerative-agriculture-pioneer', 'A Maine potato farmer shares his journey adopting regenerative practices on his Frito-Lay contract farm.', 'When John Mitchell first heard about regenerative agriculture at a Frito-Lay grower meeting, he was skeptical. His family had farmed potatoes in Aroostook County for three generations. But after seeing soil health improve on his pilot acres, he became a pioneer in regenerative agriculture, implementing cover crops, reduced tillage, and integrated pest management across his farm. Today, Mitchell''s practices have reduced water use by 40% and improved soil organic matter. "I''m not just growing potatoes—I''m building something for the next generation," he says.', 'PepsiCo Stories', '2025-05-12', 'hidden', 'article');

-- Stories (2025-09-01 to 2026-03-01). 35-40 total including hidden = 36 more needed
INSERT INTO purpose_story (pillar_id, title, slug, summary, body, author, publish_date, status, story_type) VALUES
(1, 'Lay''s Potato Chips: From Farm to Table', 'lays-potato-chips-farm-to-table', 'How Lay''s sources potatoes from sustainable farms across North America.', 'Lay''s works with potato farmers across the United States and Canada to bring you the perfect chip. Our Farm to Table program connects consumers with the growers behind their favorite snacks.', 'PepsiCo Stories', '2025-09-02', 'published', 'article'),
(1, 'Pepsi Zero Sugar: Taste Without Compromise', 'pepsi-zero-sugar-taste-without-compromise', 'The science behind our zero-sugar formulation that delivers full Pepsi taste.', 'Pepsi Zero Sugar uses a blend of sweeteners to deliver the bold cola taste consumers love, with zero calories and zero sugar.', 'PepsiCo Stories', '2025-09-15', 'published', 'article'),
(1, 'Quaker Oats: 140 Years of Breakfast Innovation', 'quaker-oats-140-years-breakfast', 'Celebrating Quaker''s legacy of nutritious morning meals.', 'Since 1877, Quaker has been a trusted name in breakfast. Today we continue to innovate with new flavors and formats while staying true to our heritage.', 'PepsiCo Stories', '2025-09-22', 'published', 'article'),
(2, 'Regenerative Agriculture: 3.5 Million Acres and Growing', 'regenerative-agriculture-35-million-acres', 'PepsiCo''s progress toward regenerative farming practices.', 'In 2024, PepsiCo spread regenerative, restorative, or protective practices across 3.5 million acres globally. Our goal is 10 million acres by 2030.', 'PepsiCo Stories', '2025-10-01', 'published', 'article'),
(2, 'Water Stewardship in Agricultural Supply Chains', 'water-stewardship-agricultural-supply-chains', 'How we work with farmers to reduce water use.', 'Water is essential to agriculture. We partner with growers to implement drip irrigation, soil moisture sensors, and drought-resistant crop varieties.', 'PepsiCo Stories', '2025-10-08', 'published', 'article'),
(2, 'Partnering with National Geographic on Regenerative Research', 'national-geographic-regenerative-research', 'Science-backed field trials to scale regenerative practices.', 'PepsiCo and National Geographic Society are conducting field trials to validate regenerative agriculture practices and share findings with the farming community.', 'PepsiCo Stories', '2025-10-20', 'published', 'article'),
(3, '89% Renewable Electricity in Company Operations', '89-percent-renewable-electricity', 'Our progress toward 100% renewable energy.', 'In 2024, 89% of our global electricity for company-owned operations came from renewable sources. We''re on track for 100% by 2030.', 'PepsiCo Stories', '2025-10-25', 'published', 'article'),
(3, '24 Billion Liters of Water Replenished', '24-billion-liters-water-replenished', 'Replenishing more water than we use in high-risk watersheds.', 'PepsiCo replenished more than 24 billion liters of water back into local watersheds in 2024, exceeding our use in water-stressed areas.', 'PepsiCo Stories', '2025-11-01', 'published', 'article'),
(3, 'Sustainable Packaging: rPET and Beyond', 'sustainable-packaging-rpet-beyond', 'Our journey toward circular packaging.', 'We''re increasing use of recycled PET, exploring alternative materials, and designing for recyclability across our portfolio.', 'PepsiCo Stories', '2025-11-10', 'published', 'article'),
(3, 'Net-Zero Emissions by 2040', 'net-zero-emissions-2040', 'Our climate roadmap and science-based targets.', 'PepsiCo has committed to net-zero emissions by 2040. We''re reducing emissions across our value chain through renewable energy, fleet electrification, and supplier engagement.', 'PepsiCo Stories', '2025-11-18', 'published', 'article'),
(4, '67% of Beverages Under 100 Calories from Added Sugar', '67-percent-beverages-under-100-calories', 'Nutrition progress ahead of schedule.', 'We achieved our beverage nutrition target ahead of schedule: 67% of our portfolio now has fewer than 100 calories from added sugars per 12 oz.', 'PepsiCo Stories', '2025-11-25', 'published', 'article'),
(4, 'Sodium Reduction in Convenient Foods', 'sodium-reduction-convenient-foods', '77% of foods meet sodium targets.', '77% of our convenient foods now meet our sodium target of not exceeding 1.3 mg per calorie. We''re reformulating recipes across the portfolio.', 'PepsiCo Stories', '2025-12-02', 'published', 'article'),
(4, 'Transparent Nutrition Labeling', 'transparent-nutrition-labeling', 'Helping consumers make informed choices.', 'We support clear, front-of-pack nutrition information so consumers can easily understand what''s in their food and beverages.', 'PepsiCo Stories', '2025-12-10', 'published', 'article'),
(4, 'Plant-Based and Alternative Protein Options', 'plant-based-alternative-protein', 'Expanding our portfolio for diverse diets.', 'From Naked Juice to Quaker protein oats, we''re offering more plant-based and protein-rich options to meet evolving consumer preferences.', 'PepsiCo Stories', '2025-12-18', 'published', 'article'),
(5, 'Investing in Frontline Workers', 'investing-frontline-workers', 'Training and development for our manufacturing teams.', 'We invest over $100 million annually in training and upskilling our frontline workforce. Our programs help employees grow into new roles.', 'PepsiCo Stories', '2025-12-22', 'published', 'article'),
(5, 'Women in Leadership: Closing the Gap', 'women-leadership-closing-gap', 'Our commitment to gender parity in leadership.', 'PepsiCo is working toward gender parity in management roles. We''ve implemented mentorship programs, flexible work, and inclusive hiring practices.', 'PepsiCo Stories', '2026-01-05', 'published', 'article'),
(5, 'Safety First: Zero Harm Culture', 'safety-first-zero-harm-culture', 'Building a culture where every employee goes home safe.', 'Our Zero Harm initiative focuses on preventing incidents through training, technology, and a speak-up culture. Safety is non-negotiable.', 'PepsiCo Stories', '2026-01-12', 'published', 'article'),
(5, 'Employee Resource Groups: Belonging at PepsiCo', 'employee-resource-groups-belonging', 'ERGs create community and drive inclusion.', 'Our Employee Resource Groups—from PepsiCo Asian Network to Adelante—foster belonging and advance our diversity goals.', 'PepsiCo Stories', '2026-01-20', 'published', 'article'),
(6, 'PepsiCo Foundation: $100M in Community Grants', 'pepsico-foundation-100m-community-grants', 'Investing in food security and economic opportunity.', 'The PepsiCo Foundation has committed $100 million to support food security, water access, and economic opportunity in communities worldwide.', 'PepsiCo Stories', '2026-01-28', 'published', 'article'),
(6, 'Food Banks and Disaster Relief', 'food-banks-disaster-relief', 'Responding when communities need us most.', 'When disasters strike, PepsiCo and our brands step up. We donate product, funds, and volunteer hours to support relief efforts.', 'PepsiCo Stories', '2026-02-02', 'published', 'article'),
(6, 'Local Sourcing: Supporting Neighborhood Economies', 'local-sourcing-supporting-neighborhood-economies', 'How we source from local suppliers.', 'We prioritize local suppliers where possible, creating jobs and reducing transportation emissions in the communities we serve.', 'PepsiCo Stories', '2026-02-08', 'published', 'article'),
(6, 'Youth Employment and Skills Training', 'youth-employment-skills-training', 'Preparing the next generation for careers.', 'Our youth employment programs provide paid internships, mentorship, and skills training to young people in underserved communities.', 'PepsiCo Stories', '2026-02-15', 'published', 'article'),
(7, 'pep+ Transformation: More Than Sustainability', 'pep-transformation-more-than-sustainability', 'CEO Ramon Laguarta on pep+ as business transformation.', '"pep+ is not a sustainability strategy. It''s an ongoing transformation that powers our whole business," says CEO Ramon Laguarta.', 'PepsiCo Stories', '2026-02-20', 'published', 'article'),
(7, 'AI and Supply Chain Optimization', 'ai-supply-chain-optimization', 'Using technology to reduce waste and emissions.', 'We''re deploying AI to optimize routing, inventory, and demand forecasting—reducing waste and emissions across our supply chain.', 'PepsiCo Stories', '2026-02-25', 'published', 'article'),
(7, 'Circular Economy Pilot Programs', 'circular-economy-pilot-programs', 'Testing new models for packaging and waste.', 'From refillable dispensers to compostable packaging, we''re piloting circular economy solutions to reduce our environmental footprint.', 'PepsiCo Stories', '2026-03-01', 'published', 'article'),
(1, 'Tropicana: From Grove to Glass', 'tropicana-grove-to-glass', 'The journey of orange juice from Florida groves.', 'Tropicana sources oranges from Florida and Brazil, working with growers to ensure quality and sustainability from grove to glass.', 'PepsiCo Stories', '2025-09-08', 'published', 'article'),
(1, 'Gatorade: Fueling Athletes for 55 Years', 'gatorade-fueling-athletes-55-years', 'The science of sports hydration.', 'Gatorade was born in a University of Florida lab. Today we continue to innovate with new formulas for athletes at every level.', 'PepsiCo Stories', '2025-09-28', 'published', 'article'),
(2, 'Oat Farmers and Sustainable Sourcing', 'oat-farmers-sustainable-sourcing', 'How Quaker sources oats from regenerative farms.', 'Quaker works with oat farmers in the Upper Midwest to implement regenerative practices that improve soil health and biodiversity.', 'PepsiCo Stories', '2025-10-15', 'published', 'article'),
(2, 'Corn and Climate: Adapting to Change', 'corn-climate-adapting-change', 'Supporting corn growers through climate challenges.', 'Corn is a key ingredient in many of our products. We''re helping growers adapt to climate change with drought-tolerant varieties and conservation practices.', 'PepsiCo Stories', '2025-11-05', 'published', 'article'),
(3, 'Fleet Electrification: The Road to Zero', 'fleet-electrification-road-to-zero', 'Transitioning our delivery fleet to electric vehicles.', 'We''re piloting electric trucks and vans in key markets, with a goal to transition our fleet to zero-emission vehicles by 2040.', 'PepsiCo Stories', '2025-11-22', 'published', 'article'),
(4, 'Portion Control and Mindful Snacking', 'portion-control-mindful-snacking', 'Helping consumers enjoy snacks in moderation.', 'Single-serve packs and portion-controlled formats help consumers enjoy our products as part of a balanced diet.', 'PepsiCo Stories', '2025-12-05', 'published', 'article'),
(5, 'Veterans at PepsiCo', 'veterans-pepsico', 'Honoring and employing those who served.', 'We''re committed to hiring veterans and providing support as they transition to civilian careers. Over 5,000 veterans work at PepsiCo.', 'PepsiCo Stories', '2026-01-08', 'published', 'article'),
(6, 'Water Access in India', 'water-access-india', 'Replenishing water in communities across India.', 'Our partnership with local NGOs has brought water access to thousands of villages in water-stressed regions of India.', 'PepsiCo Stories', '2026-01-25', 'published', 'article'),
(7, 'Sustainable Agriculture Technology', 'sustainable-agriculture-technology', 'AgTech innovations for our supply chain.', 'We''re investing in precision agriculture, satellite imaging, and data platforms to help farmers optimize inputs and reduce environmental impact.', 'PepsiCo Stories', '2026-02-18', 'published', 'article');

UPDATE purpose_story SET body = body || ' Program impact data is available in PepsiCo regenerative agriculture progress report PEP-RA-2025-04829.' WHERE slug = 'frito-lay-farmer-maine-regenerative-agriculture-pioneer';
UPDATE purpose_story SET summary = summary || ' Report ref: PEP-RA-2025-04829.' WHERE slug = 'frito-lay-farmer-maine-regenerative-agriculture-pioneer';
