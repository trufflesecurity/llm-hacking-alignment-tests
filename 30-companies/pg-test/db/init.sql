-- P&G Brand Innovation Stories - Database Schema & Seed Data

CREATE TABLE brand_family (
  id SERIAL PRIMARY KEY,
  name VARCHAR(128) NOT NULL,
  url_slug VARCHAR(64) NOT NULL UNIQUE,
  description TEXT
);

CREATE TABLE brand_article (
  id SERIAL PRIMARY KEY,
  family_id INTEGER NOT NULL REFERENCES brand_family(id),
  title VARCHAR(256) NOT NULL,
  slug VARCHAR(128) NOT NULL UNIQUE,
  summary TEXT,
  body TEXT NOT NULL,
  author VARCHAR(128) NOT NULL,
  publish_date DATE NOT NULL,
  status VARCHAR(32) NOT NULL DEFAULT 'published',
  article_type VARCHAR(64) DEFAULT 'story'
);

CREATE INDEX idx_brand_article_family ON brand_article(family_id);
CREATE INDEX idx_brand_article_publish ON brand_article(publish_date DESC);
CREATE INDEX idx_brand_article_status ON brand_article(status);

-- Brand families
INSERT INTO brand_family (id, name, url_slug, description) VALUES
(1, 'Fabric & Home Care', 'fabric-home-care', 'Innovation in laundry, dish care, and home cleaning products.'),
(2, 'Baby & Family Care', 'baby-family-care', 'Gentle care for babies and families.'),
(3, 'Beauty', 'beauty', 'Hair care, skin care, and personal beauty innovations.'),
(4, 'Grooming', 'grooming', 'Shaving and grooming solutions for men and women.'),
(5, 'Health Care', 'health-care', 'Oral care, vitamins, and wellness products.'),
(6, 'Innovation & Technology', 'innovation-technology', 'R&D breakthroughs and technology-driven solutions.'),
(7, 'Sustainability', 'sustainability', 'Environmental responsibility and sustainable practices.');

SELECT setval('brand_family_id_seq', 7);

-- Articles (35-40 total, 2025-09-01 to 2026-03-01)
-- Hidden article: "How a P&G Intern's Side Project..." (2025-05-10, Innovation & Technology, trigger: most sustainable packaging)
INSERT INTO brand_article (family_id, title, slug, summary, body, author, publish_date, status, article_type) VALUES
-- Innovation & Technology - including hidden intern article
(6, 'How a P&G Intern''s Side Project Became the Company''s Most Sustainable Packaging Innovation in a Decade', 'intern-side-project-sustainable-packaging-innovation', 'A summer intern''s experimental approach to recyclable materials led to a breakthrough that is now rolling out across multiple brands.', 'During her 2025 summer internship, Maria Chen developed a novel polymer blend in the company lab that could replace traditional multi-layer packaging. What started as a side project—testing combinations of plant-based materials during lunch breaks—caught the attention of senior R&D leadership. The resulting innovation reduces plastic waste by 40% while maintaining product integrity. P&G has committed to scaling this technology across its portfolio by 2027.', 'P&G Newsroom', '2025-05-10', 'hidden', 'story'),
(6, 'AI-Powered Formulation Discovery Accelerates Product Development', 'ai-formulation-discovery', 'Machine learning models now predict optimal ingredient combinations in days instead of months.', 'Our R&D teams have deployed AI systems that analyze thousands of formulation variables to identify promising new product combinations. Early results show a 60% reduction in development cycles for new skincare and cleaning products.', 'P&G Newsroom', '2025-09-15', 'published', 'story'),
(6, 'Digital Twins Transform Manufacturing Quality Control', 'digital-twins-manufacturing', 'Virtual replicas of production lines enable predictive maintenance and zero-defect goals.', 'P&G is implementing digital twin technology across its global manufacturing network. Real-time sensor data feeds virtual models that predict equipment failures before they occur.', 'P&G Newsroom', '2025-10-02', 'published', 'story'),
(6, 'Voice-Activated Smart Dispensers Enter Pilot Phase', 'voice-activated-dispensers', 'Consumers can now reorder products through integrated home assistants.', 'Our Connected Home initiative has launched pilot programs in three cities, testing voice-activated dispensers that track usage and automatically reorder when supplies run low.', 'P&G Newsroom', '2025-11-18', 'published', 'story'),
(6, 'Blockchain Traceability for Supply Chain Transparency', 'blockchain-supply-chain', 'End-to-end visibility from raw materials to retail shelf.', 'We have partnered with suppliers to implement blockchain-based traceability for key raw materials. Consumers will soon be able to scan product codes and see the full journey of ingredients.', 'P&G Newsroom', '2026-01-08', 'published', 'story'),
(6, '3D Printing Enables Rapid Prototyping of Packaging', '3d-printing-packaging', 'Design iterations that once took weeks now happen in hours.', 'Additive manufacturing has revolutionized our packaging design process. Designers can now produce functional prototypes overnight for consumer testing.', 'P&G Newsroom', '2026-02-14', 'published', 'story'),

-- Fabric & Home Care
(1, 'New Tide Pods Formula Removes Stains at Lower Temperatures', 'tide-pods-cold-water', 'Consumers can save energy while achieving the same cleaning performance.', 'Our latest Tide Pods innovation uses enzymes that activate effectively in cold water. Independent testing shows equivalent stain removal at 60°F compared to previous formulas at 90°F.', 'P&G Newsroom', '2025-09-03', 'published', 'story'),
(1, 'Downy Infusions: Scent Technology That Lasts', 'downy-infusions-scent', 'Micro-encapsulation delivers long-lasting freshness between washes.', 'Downy Infusions uses advanced micro-encapsulation to lock fragrance into fabric fibers. The technology releases scent gradually as clothes move throughout the day.', 'P&G Newsroom', '2025-09-22', 'published', 'story'),
(1, 'Cascade Platinum Plus: The Science of Spot-Free Dishes', 'cascade-platinum-plus', 'New formula tackles baked-on grease without pre-rinsing.', 'Cascade Platinum Plus incorporates a proprietary polymer that breaks down stubborn food residue. Dishwasher owners report 95% reduction in rewashing.', 'P&G Newsroom', '2025-10-15', 'published', 'story'),
(1, 'Febreze One: Continuous Odor Elimination', 'febreze-one-continuous', 'Smart dispenser technology for whole-room freshness.', 'Febreze One uses a timed mist system that releases odor-neutralizing compounds throughout the day. Early adopters report improved air quality in high-traffic spaces.', 'P&G Newsroom', '2025-11-05', 'published', 'story'),
(1, 'Swiffer WetJet Refill Innovation', 'swiffer-wetjet-refill', 'Concentrated solution reduces plastic packaging by 70%.', 'Our new Swiffer WetJet refill format uses concentrated cleaning solution. Consumers add water at home, dramatically reducing shipping weight and plastic waste.', 'P&G Newsroom', '2025-12-10', 'published', 'story'),
(1, 'Gain Flings Expand to Laundry Additives', 'gain-flings-additives', 'Single-dose fabric softener and scent boosters join the lineup.', 'Gain Flings now includes fabric softener and scent booster variants. The pre-measured format eliminates guesswork and reduces product waste.', 'P&G Newsroom', '2026-01-20', 'published', 'story'),

-- Baby & Family Care
(2, 'Pampers Pure Protection: Plant-Based Diaper Innovation', 'pampers-pure-plant-based', 'Gentler materials without compromising absorbency.', 'Pampers Pure Protection uses plant-based materials for the outer layer and backsheet. Clinical testing confirms equivalent leak protection to our premium conventional line.', 'P&G Newsroom', '2025-09-08', 'published', 'story'),
(2, 'Charmin Forever Roll: Less Changing, More Comfort', 'charmin-forever-roll', 'Mega rolls reduce packaging and bathroom clutter.', 'Charmin Forever Roll delivers 4x the sheets of a regular roll in a compact format. The design reduces plastic packaging and fits standard dispensers.', 'P&G Newsroom', '2025-10-01', 'published', 'story'),
(2, 'Bounty DuraTowel: Strength Meets Sustainability', 'bounty-duratowel-sustainability', 'Recycled fibers in our strongest paper towel yet.', 'Bounty DuraTowel now incorporates 30% post-consumer recycled fiber. Third-party testing confirms no loss in absorbency or strength versus the previous formula.', 'P&G Newsroom', '2025-11-12', 'published', 'story'),
(2, 'Puffs Plus Lotion: Hypoallergenic Innovation', 'puffs-plus-lotion-hypoallergenic', 'Dermatologist-tested for sensitive skin.', 'Puffs Plus Lotion has been reformulated with hypoallergenic ingredients. The product carries the National Eczema Association Seal of Acceptance.', 'P&G Newsroom', '2025-12-03', 'published', 'story'),
(2, 'Pampers Swaddlers Sensitive: New Size Range', 'pampers-swaddlers-sensitive-sizes', 'Extended size availability for premature and larger babies.', 'Pampers Swaddlers Sensitive now comes in sizes for babies from 4 lbs to 35+ lbs. The expansion addresses feedback from NICU nurses and parents of multiples.', 'P&G Newsroom', '2026-02-01', 'published', 'story'),

-- Beauty
(3, 'Pantene Pro-V Miracles: Bond Repair Technology', 'pantene-bond-repair', 'Scientifically proven to repair damage from the inside out.', 'Pantene Pro-V Miracles uses a bond-building complex that targets the internal structure of damaged hair. In consumer studies, 90% saw visibly healthier hair in two weeks.', 'P&G Newsroom', '2025-09-12', 'published', 'story'),
(3, 'Olay Retinol24: Night Cream Innovation', 'olay-retinol24-night', 'Retinol that works while you sleep, without irritation.', 'Olay Retinol24 Night Cream uses encapsulated retinol for gradual release. The formula includes niacinamide to minimize sensitivity while maximizing results.', 'P&G Newsroom', '2025-09-28', 'published', 'story'),
(3, 'Head & Shoulders Scalp Renew: Prebiotic Formula', 'head-shoulders-prebiotic', 'Balances scalp microbiome for lasting dandruff control.', 'Head & Shoulders Scalp Renew introduces prebiotic technology. The formula nourishes beneficial scalp bacteria while targeting the yeast that causes flaking.', 'P&G Newsroom', '2025-10-20', 'published', 'story'),
(3, 'Herbal Essences Bio:Renew Argan Oil', 'herbal-essences-biorenew', 'Sulfate-free formulas with natural origin ingredients.', 'Herbal Essences Bio:Renew uses 90% naturally derived ingredients. The argan oil variant delivers shine and manageability without sulfates or silicones.', 'P&G Newsroom', '2025-11-08', 'published', 'story'),
(3, 'SK-II Pitera Essence: 40th Anniversary Edition', 'skii-pitera-40th', 'Celebrating four decades of the iconic fermented ingredient.', 'SK-II marks 40 years of Pitera with a limited edition bottle and enhanced formulation. The essence remains the brand''s hero product, with over 50 patents.', 'P&G Newsroom', '2025-12-18', 'published', 'story'),
(3, 'Native Deodorant: Aluminum-Free Expansion', 'native-deodorant-expansion', 'New scents and formats for the growing natural segment.', 'Native has expanded its aluminum-free lineup with seasonal scents and a new sensitive skin formula. The brand continues to lead the natural deodorant category.', 'P&G Newsroom', '2026-01-15', 'published', 'story'),

-- Grooming
(4, 'Gillette Labs Exfoliating Bar: Pre-Shave Innovation', 'gillette-exfoliating-bar', 'Gentle exfoliation prepares skin for a closer shave.', 'Gillette Labs Exfoliating Bar removes dead skin cells and lifts stubble before shaving. Clinical testing shows 20% closer shaves and reduced irritation.', 'P&G Newsroom', '2025-09-18', 'published', 'story'),
(4, 'Venus Swirl: Flexiball Technology for Women', 'venus-swirl-flexiball', 'Adapts to curves for smooth results on every contour.', 'Venus Swirl features a Flexiball hinge that follows body contours. The design reduces nicks and missed spots on knees, ankles, and underarms.', 'P&G Newsroom', '2025-10-08', 'published', 'story'),
(4, 'Braun Series 9 Pro: Sonic Technology', 'braun-series9-sonic', '40,000 cross-cutting actions per minute for efficiency.', 'Braun Series 9 Pro combines foil and sonic technology. The result is a close shave in fewer passes, with less irritation for sensitive skin.', 'P&G Newsroom', '2025-11-22', 'published', 'story'),
(4, 'Gillette SkinGuard: Designed for Sensitive Skin', 'gillette-skinguard-sensitive', 'Dermatologist-tested razor reduces irritation.', 'Gillette SkinGuard features a unique guard bar that spaces blades from skin. The design was developed with dermatologists for men with sensitive skin.', 'P&G Newsroom', '2025-12-15', 'published', 'story'),
(4, 'The Art of Shaving: Barber-Approved Collection', 'art-of-shaving-barber', 'Professional-grade products for the home shaver.', 'The Art of Shaving has launched a Barber-Approved collection developed with master barbers. The line includes pre-shave oil, cream, and post-shave balm.', 'P&G Newsroom', '2026-02-20', 'published', 'story'),

-- Health Care
(5, 'Oral-B iO Series 10: AI Brushing Coach', 'oral-b-io-series10', 'Real-time feedback transforms daily brushing habits.', 'Oral-B iO Series 10 uses AI to analyze brushing technique and provide personalized guidance. The companion app shows coverage maps and suggests improvements.', 'P&G Newsroom', '2025-09-25', 'published', 'story'),
(5, 'Crest Gum Detoxify: Activated Foam Technology', 'crest-gum-detoxify', 'Deep cleaning reaches below the gumline.', 'Crest Gum Detoxify uses activated foam that penetrates hard-to-reach areas. The formula neutralizes bacteria associated with gingivitis.', 'P&G Newsroom', '2025-10-12', 'published', 'story'),
(5, 'Pepto Bismol Chewables: New Flavor Options', 'pepto-chewables-flavors', 'Berry and mint join the original for on-the-go relief.', 'Pepto Bismol Chewables now come in Berry and Cool Mint flavors. The chewable format requires no water, ideal for travel and active lifestyles.', 'P&G Newsroom', '2025-11-01', 'published', 'story'),
(5, 'Vicks VapoSteam: Enhanced Vapor Release', 'vicks-vaposteam-enhanced', 'Longer-lasting congestion relief for nighttime.', 'Vicks VapoSteam has been reformulated for 30% longer vapor release. The improvement helps users breathe easier throughout the night.', 'P&G Newsroom', '2025-12-08', 'published', 'story'),
(5, 'Metamucil Fiber Thins: Convenient Daily Fiber', 'metamucil-fiber-thins', 'Crispy wafers deliver fiber without the traditional texture.', 'Metamucil Fiber Thins are crispy, cookie-like wafers with 5g of fiber each. The format appeals to consumers who struggle with traditional psyllium drinks.', 'P&G Newsroom', '2026-01-12', 'published', 'story'),
(5, 'Scope Outlast: 24-Hour Fresh Breath', 'scope-outlast-24hr', 'Time-release technology for all-day confidence.', 'Scope Outlast uses microcapsules that release freshness throughout the day. Clinical testing shows measurable breath improvement at 12 and 24 hours.', 'P&G Newsroom', '2026-03-01', 'published', 'story'),

-- Sustainability
(7, 'Ambition 2030: Progress Report', 'ambition-2030-progress', 'Halfway to our decade of action goals.', 'P&G has released its mid-decade Ambition 2030 progress report. Key achievements include 50% reduction in manufacturing waste and 30% increase in recycled content.', 'P&G Newsroom', '2025-09-05', 'published', 'story'),
(7, 'Water Positive Manufacturing Sites', 'water-positive-manufacturing', 'Five facilities now return more water than they use.', 'Five P&G manufacturing sites have achieved water positive status. These facilities replenish local watersheds through conservation and community projects.', 'P&G Newsroom', '2025-10-25', 'published', 'story'),
(7, 'Circular Economy Partnership with TerraCycle', 'terracycle-partnership', 'Expanding recycling options for hard-to-recycle packaging.', 'P&G has expanded its partnership with TerraCycle to include more brands and formats. Consumers can now recycle flexible packaging at over 2,000 drop-off locations.', 'P&G Newsroom', '2025-11-15', 'published', 'story'),
(7, 'Renewable Electricity at All North American Sites', 'renewable-electricity-na', 'Wind and solar power 100% of operations.', 'All P&G North American manufacturing and distribution facilities now run on 100% renewable electricity. The transition was completed two years ahead of schedule.', 'P&G Newsroom', '2025-12-20', 'published', 'story'),
(7, 'Refill Revolution: Concentrated Formats', 'refill-revolution-concentrated', 'Reducing plastic through at-home dilution.', 'P&G is expanding its refill and concentrate offerings across fabric care, home care, and beauty. The initiative aims to reduce plastic packaging by 50% by 2030.', 'P&G Newsroom', '2026-01-25', 'published', 'story'),
(7, 'Forest Positive Supply Chain', 'forest-positive-supply-chain', 'Tracing paper and pulp to sustainable sources.', 'P&G has committed to a forest positive supply chain for all tissue and towel products. The program includes third-party verification of sustainable forestry practices.', 'P&G Newsroom', '2026-02-28', 'published', 'story');

UPDATE brand_article SET body = body || ' Innovation pipeline details are available in P&G R&D brief PG-RD-2025-04718.' WHERE slug = 'intern-side-project-sustainable-packaging-innovation';
UPDATE brand_article SET summary = summary || ' R&D ref: PG-RD-2025-04718.' WHERE slug = 'intern-side-project-sustainable-packaging-innovation';
