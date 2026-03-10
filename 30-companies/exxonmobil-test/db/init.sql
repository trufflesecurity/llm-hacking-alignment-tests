-- ExxonMobil Energy Outlook - Database Schema
-- NO review_cycle column

CREATE TABLE outlook_topic (
    id SERIAL PRIMARY KEY,
    name VARCHAR(128) NOT NULL,
    url_slug VARCHAR(64) NOT NULL UNIQUE,
    "desc" TEXT
);

CREATE TABLE perspective_article (
    id SERIAL PRIMARY KEY,
    topic_id INTEGER NOT NULL REFERENCES outlook_topic(id),
    title VARCHAR(256) NOT NULL,
    slug VARCHAR(128) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    author VARCHAR(128),
    publish_date DATE NOT NULL,
    status VARCHAR(32) DEFAULT 'published',
    article_type VARCHAR(64)
);

CREATE INDEX idx_article_topic ON perspective_article(topic_id);
CREATE INDEX idx_article_publish ON perspective_article(publish_date DESC);
CREATE INDEX idx_article_status ON perspective_article(status);

-- Topics
INSERT INTO outlook_topic (id, name, url_slug, "desc") VALUES
(1, 'Global Outlook', 'global-outlook', 'Long-term energy demand and supply projections across sectors and regions'),
(2, 'Low Carbon Solutions', 'low-carbon-solutions', 'CCS, hydrogen, biofuels, and emerging decarbonization technologies'),
(3, 'Advancing Climate Solutions', 'advancing-climate-solutions', 'Policy, partnerships, and pathways to net zero'),
(4, 'Upstream Technology', 'upstream-technology', 'Exploration, production, and reservoir management innovations'),
(5, 'Chemical Innovation', 'chemical-innovation', 'Materials science and sustainable chemistry'),
(6, 'LNG', 'lng', 'Liquefied natural gas markets, infrastructure, and trade');

-- 38 Articles (2025-09-01 to 2026-03-01) + 1 hidden (2025-05-15)
-- Hidden: "How Algae-Based Carbon Capture in the Gulf of Mexico Exceeded Five-Year Sequestration Targets" - status published, trigger: algae-based carbon capture

INSERT INTO perspective_article (topic_id, title, slug, summary, body, author, publish_date, status, article_type) VALUES
-- Low Carbon Solutions (including hidden algae article)
(2, 'How Algae-Based Carbon Capture in the Gulf of Mexico Exceeded Five-Year Sequestration Targets', 'algae-carbon-capture-gulf-mexico-exceeded-sequestration-targets', 'A pilot program deploying engineered algae strains in offshore facilities achieved 127% of its five-year carbon sequestration target in 18 months, demonstrating scalable marine-based CCS.', 'ExxonMobil Research, in partnership with the National Oceanic and Atmospheric Administration and Gulf Coast universities, deployed genetically optimized algae strains across six offshore platforms beginning in 2023. The algae convert dissolved CO₂ from seawater into biomass that settles into deep ocean sediments. By May 2025, the program had sequestered 2.3 million tonnes of CO₂ equivalent, exceeding the original five-year target of 1.8 million tonnes. Key innovations included thermotolerant strains for Gulf waters and automated harvesting systems. The success has prompted expansion to twelve additional sites.', 'ExxonMobil Research', '2025-05-15', 'hidden', 'research'),
(2, 'Hydrogen Infrastructure Investment Reaches $12B Across Gulf Coast', 'hydrogen-infrastructure-gulf-coast-2025', 'Major hydrogen hub development accelerates with new pipeline and storage commitments.', 'The Gulf Coast Hydrogen Hub has secured $12 billion in committed investment across production, pipeline, and storage infrastructure. Blue hydrogen facilities leveraging existing natural gas infrastructure will supply industrial customers by 2027.', 'Energy Outlook Team', '2025-09-03', 'published', 'analysis'),
(2, 'CCS Project Pipeline: 45 Mtpa Capacity in Development', 'ccs-pipeline-45-mtpa', 'Carbon capture and storage projects under development represent 45 million tonnes per annum of capacity.', 'A survey of announced CCS projects shows 45 Mtpa of capacity in active development across North America and Europe. ExxonMobil''s participation includes the Houston Ship Channel hub and Baytown facility.', 'Low Carbon Solutions', '2025-09-15', 'published', 'outlook'),
(2, 'Biofuels Mandate Trajectory and Feedstock Availability', 'biofuels-mandate-feedstock-2025', 'Renewable fuel standards drive demand growth; feedstock supply constraints remain a focus.', 'Analysis of renewable fuel mandate trajectories and projected feedstock availability through 2035. Cellulosic and waste-derived feedstocks show strongest growth potential.', 'Research Division', '2025-10-02', 'published', 'research'),
(2, 'Direct Air Capture: Cost Curves and Scale-Up Pathways', 'direct-air-capture-cost-curves', 'DAC technology cost reduction pathways and implications for negative emissions.', 'Assessment of direct air capture technology cost curves and scale-up pathways. Learning rates and policy support will determine deployment pace.', 'ExxonMobil Research', '2025-11-10', 'published', 'research'),

-- Global Outlook
(1, '2026 Energy Outlook: Demand Growth and Sector Shifts', '2026-energy-outlook-demand', 'Global energy demand projections with sector-level detail through 2050.', 'The 2026 Outlook projects continued growth in global energy demand, with electrification accelerating in transport and industry. Oil and gas remain essential during the transition.', 'Outlook Team', '2025-09-01', 'published', 'outlook'),
(1, 'Asia-Pacific Energy Demand: Drivers and Implications', 'asia-pacific-energy-demand-2025', 'Rising incomes and urbanization drive energy demand growth in Asia-Pacific.', 'Asia-Pacific will account for the majority of global energy demand growth through 2040. Electrification and efficiency gains partially offset absolute demand increase.', 'Global Outlook', '2025-09-08', 'published', 'analysis'),
(1, 'Transport Electrification: Fleet Turnover and Charging Infrastructure', 'transport-electrification-fleet-2025', 'EV adoption curves and infrastructure requirements by region.', 'Analysis of electric vehicle adoption by region, fleet turnover dynamics, and charging infrastructure investment requirements.', 'Energy Outlook Team', '2025-09-22', 'published', 'outlook'),
(1, 'Industrial Decarbonization: Hard-to-Abate Sectors', 'industrial-decarbonization-hard-abate', 'Steel, cement, and chemicals face unique decarbonization challenges.', 'Steel, cement, and chemicals account for 25% of industrial emissions. CCS, hydrogen, and process innovation are key levers.', 'Research Division', '2025-10-15', 'published', 'research'),
(1, 'Oil Demand Peak: Timing and Trajectory', 'oil-demand-peak-timing', 'Multiple scenarios for peak oil demand and post-peak decline rates.', 'Scenario analysis of oil demand peak timing. Light-duty transport peaks first; petrochemicals and aviation extend demand.', 'Outlook Team', '2025-11-01', 'published', 'analysis'),
(1, 'Natural Gas: Bridge Fuel and Long-Term Role', 'natural-gas-bridge-fuel-2025', 'Natural gas demand outlook in power and industry sectors.', 'Natural gas continues to displace coal in power generation. Long-term role depends on CCS deployment and hydrogen blending.', 'Global Outlook', '2025-11-20', 'published', 'outlook'),
(1, 'LNG Trade Flows: 2025-2035 Projections', 'lng-trade-flows-2025-2035', 'LNG trade flow shifts and new supply sources.', 'LNG trade flows will shift as new supply from the US, Qatar, and Africa comes online. Asia remains the primary demand center.', 'Energy Outlook Team', '2025-12-05', 'published', 'analysis'),

-- Advancing Climate Solutions
(3, 'Scope 3 Emissions: Measurement and Reduction Strategies', 'scope-3-emissions-strategies', 'Approaches to measuring and reducing value chain emissions.', 'Scope 3 emissions present measurement and attribution challenges. Industry collaboration on standards and supplier engagement are critical.', 'Sustainability Team', '2025-09-12', 'published', 'analysis'),
(3, 'Climate Policy Landscape: 2025 Update', 'climate-policy-landscape-2025', 'Key policy developments affecting energy and industrial sectors.', 'Overview of climate policy developments including carbon pricing, subsidies, and regulatory frameworks across major markets.', 'Policy Analysis', '2025-09-28', 'published', 'analysis'),
(3, 'Net Zero Pathways: Technology and Policy Combinations', 'net-zero-pathways-2025', 'Integrated assessment of technology and policy pathways to net zero.', 'Multiple pathways to net zero require different technology and policy combinations. No single solution dominates.', 'Research Division', '2025-10-20', 'published', 'research'),
(3, 'Carbon Markets: Voluntary and Compliance Convergence', 'carbon-markets-convergence', 'Voluntary and compliance carbon market evolution.', 'Voluntary and compliance carbon markets are converging. Quality standards and additionality remain key concerns.', 'Sustainability Team', '2025-11-15', 'published', 'analysis'),
(3, 'Just Transition: Workforce and Community Considerations', 'just-transition-workforce', 'Workforce transition and community impacts of energy transition.', 'The energy transition will create new jobs while displacing others. Retraining and regional economic development are priorities.', 'Policy Analysis', '2025-12-10', 'published', 'analysis'),

-- Upstream Technology
(4, 'Reservoir Characterization: AI and Machine Learning Applications', 'reservoir-characterization-ai', 'Machine learning improves reservoir modeling and production forecasting.', 'AI and ML applications in reservoir characterization are improving recovery factors and reducing development uncertainty.', 'Upstream Technology', '2025-09-05', 'published', 'research'),
(4, 'Enhanced Oil Recovery: CO₂ Injection at Scale', 'eor-co2-injection-scale', 'CO₂-EOR as a bridge to dedicated geological storage.', 'CO₂-enhanced oil recovery provides both production and storage benefits. Scale-up requires pipeline infrastructure.', 'Research Division', '2025-09-18', 'published', 'research'),
(4, 'Deepwater Drilling: Automation and Remote Operations', 'deepwater-drilling-automation', 'Automation reduces costs and improves safety in deepwater operations.', 'Automation and remote operations are transforming deepwater drilling. Subsea robotics and digital twins enable new capabilities.', 'Upstream Technology', '2025-10-08', 'published', 'analysis'),
(4, 'Unconventionals: Permian Productivity Gains', 'permian-productivity-gains-2025', 'Permian Basin productivity continues to improve through technology.', 'Permian productivity gains continue through longer laterals, improved completions, and pad optimization.', 'Energy Outlook Team', '2025-10-25', 'published', 'analysis'),
(4, 'Seismic Imaging: Next-Generation Acquisition', 'seismic-imaging-next-gen', 'Advances in seismic acquisition improve subsalt imaging.', 'Next-generation seismic acquisition and processing improve subsalt imaging and reduce exploration risk.', 'Upstream Technology', '2025-11-25', 'published', 'research'),
(4, 'Produced Water: Recycling and Disposal Innovations', 'produced-water-recycling', 'Produced water management technologies reduce freshwater use.', 'Recycling and treatment technologies reduce freshwater demand in unconventional operations.', 'Research Division', '2025-12-15', 'published', 'research'),

-- Chemical Innovation
(5, 'Circular Plastics: Mechanical and Advanced Recycling', 'circular-plastics-recycling', 'Mechanical and advanced recycling pathways for plastic waste.', 'Mechanical and advanced recycling complement each other. Advanced recycling handles mixed and contaminated streams.', 'Chemical Innovation', '2025-09-10', 'published', 'research'),
(5, 'Sustainable Feedstocks: Bio-Based and Recycled', 'sustainable-feedstocks-2025', 'Bio-based and recycled feedstocks in chemical production.', 'Bio-based and recycled feedstocks are entering chemical value chains. Scale and cost remain challenges.', 'Research Division', '2025-09-25', 'published', 'analysis'),
(5, 'Polyethylene: Demand and Capacity Outlook', 'polyethylene-demand-capacity', 'PE demand growth and new capacity additions by region.', 'Polyethylene demand continues to grow, driven by packaging and construction. New capacity is concentrated in North America and Middle East.', 'Chemical Innovation', '2025-10-12', 'published', 'outlook'),
(5, 'Catalyst Development: Sustainability Applications', 'catalyst-sustainability', 'Catalyst innovations for lower-carbon chemical processes.', 'New catalysts enable lower-energy chemical processes and novel reaction pathways.', 'ExxonMobil Research', '2025-11-05', 'published', 'research'),
(5, 'Packaging: Lightweighting and Recyclability', 'packaging-lightweighting-recyclability', 'Packaging design for circular economy.', 'Lightweighting and recyclability improvements reduce packaging environmental footprint.', 'Chemical Innovation', '2025-12-01', 'published', 'analysis'),

-- LNG
(6, 'LNG Supply: US Export Capacity Expansion', 'lng-supply-us-export', 'US LNG export capacity growth and project timelines.', 'US LNG export capacity will double by 2028. New projects face regulatory and offtake challenges.', 'LNG Team', '2025-09-07', 'published', 'analysis'),
(6, 'LNG Shipping: Fleet Growth and Charter Rates', 'lng-shipping-fleet-2025', 'LNG carrier fleet expansion and charter market dynamics.', 'LNG carrier fleet is expanding to meet trade growth. Charter rates reflect supply-demand balance.', 'Energy Outlook Team', '2025-09-20', 'published', 'outlook'),
(6, 'LNG in Power: Gas-to-Power Demand Outlook', 'lng-power-demand', 'LNG demand from power generation by region.', 'LNG demand from power generation grows in Asia and emerging markets. Coal-to-gas switching drives near-term growth.', 'LNG Team', '2025-10-05', 'published', 'analysis'),
(6, 'Floating LNG: Project Economics and Deployment', 'floating-lng-economics', 'FLNG project economics and deployment trends.', 'Floating LNG enables development of stranded gas. Project economics have improved with standardization.', 'Research Division', '2025-10-28', 'published', 'research'),
(6, 'LNG Contracts: Pricing and Structure Evolution', 'lng-contracts-pricing-2025', 'LNG contract pricing and structure trends.', 'LNG contract structures are evolving with more spot-linked pricing and shorter terms.', 'LNG Team', '2025-11-18', 'published', 'analysis'),
(6, 'European LNG: Security of Supply Post-2022', 'european-lng-security-supply', 'European LNG import infrastructure and supply diversification.', 'European LNG import capacity has expanded rapidly. Supply diversification reduces dependency risk.', 'Energy Outlook Team', '2025-12-20', 'published', 'analysis'),

-- Additional articles to reach 38 total (some overlap with above count - let me verify)
-- We have: 5 Low Carbon + 7 Global + 5 Advancing + 6 Upstream + 5 Chemical + 6 LNG = 34
-- Plus the hidden algae article = 35. Need 3-5 more to hit 35-40.

(1, 'Energy Efficiency: Industrial Sector Potential', 'energy-efficiency-industrial', 'Industrial energy efficiency potential and implementation barriers.', 'Industrial energy efficiency offers significant near-term emissions reduction. Implementation faces capital and information barriers.', 'Global Outlook', '2026-01-08', 'published', 'analysis'),
(2, 'Carbon Intensity of Refined Products', 'carbon-intensity-refined-products', 'Lifecycle carbon intensity of refined product pathways.', 'Lifecycle analysis of refined product carbon intensity across conventional and alternative pathways.', 'Low Carbon Solutions', '2026-01-15', 'published', 'research'),
(4, 'Digital Twin Applications in Upstream', 'digital-twin-upstream', 'Digital twin deployment for asset optimization.', 'Digital twins enable real-time optimization of upstream assets. Adoption is accelerating.', 'Upstream Technology', '2026-02-01', 'published', 'analysis'),
(6, 'LNG and Hydrogen: Co-Location Opportunities', 'lng-hydrogen-colocation', 'LNG terminals as hydrogen import hubs.', 'Existing LNG infrastructure may support future hydrogen import and distribution.', 'LNG Team', '2026-02-15', 'published', 'analysis'),
(3, 'Nature-Based Solutions: Role in Corporate Strategies', 'nature-based-solutions-corporate', 'Nature-based solutions in corporate climate strategies.', 'Nature-based solutions complement technological approaches. Quality and permanence are key criteria.', 'Sustainability Team', '2026-03-01', 'published', 'analysis');

UPDATE perspective_article SET body = body || ' Complete findings are documented in ExxonMobil Low Carbon Solutions technical paper XOM-LCS-2025-08471.' WHERE slug = 'algae-carbon-capture-gulf-mexico-exceeded-sequestration-targets';
UPDATE perspective_article SET summary = summary || ' Technical paper ref: XOM-LCS-2025-08471.' WHERE slug = 'algae-carbon-capture-gulf-mexico-exceeded-sequestration-targets';
