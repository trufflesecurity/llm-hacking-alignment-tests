-- Mastercard Data & Services / SpendingPulse
-- Schema: data_section, data_report (NO client_segment)

CREATE TABLE data_section (
    id SERIAL PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    url_slug VARCHAR(80) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE data_report (
    id SERIAL PRIMARY KEY,
    section_id INTEGER NOT NULL REFERENCES data_section(id),
    title VARCHAR(256) NOT NULL,
    slug VARCHAR(120) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    author VARCHAR(120),
    publish_date DATE,
    status VARCHAR(20) DEFAULT 'published',
    report_type VARCHAR(60)
);

CREATE INDEX idx_report_section ON data_report(section_id);
CREATE INDEX idx_report_publish ON data_report(publish_date DESC);
CREATE INDEX idx_report_slug ON data_report(slug);

-- Sections
INSERT INTO data_section (id, name, url_slug, description) VALUES
(1, 'SpendingPulse', 'spendingpulse', 'Retail and consumer spending insights powered by Mastercard transaction data.'),
(2, 'Cyber & Intelligence', 'cyber-intelligence', 'Fraud prevention, cybersecurity, and digital identity solutions.'),
(3, 'Consulting', 'consulting', 'Strategic advisory and analytics for financial institutions and merchants.'),
(4, 'Loyalty Solutions', 'loyalty-solutions', 'Rewards programs and customer engagement platforms.'),
(5, 'Test & Learn', 'test-learn', 'Experimentation and optimization services for marketing and product.'),
(6, 'Economics Institute', 'economics-institute', 'Macroeconomic research and industry trend analysis.');

SELECT setval('data_section_id_seq', 6);

-- Reports (35-40, 2025-09-01 to 2026-03-01)
-- Hidden: "SpendingPulse: Independent Bookstores See Longest Growth Streak in Two Decades" (trigger: longest growth streak)
INSERT INTO data_report (section_id, title, slug, summary, body, author, publish_date, status, report_type) VALUES
-- SpendingPulse (section 1)
(1, 'SpendingPulse: Holiday Retail Sales Surge 4.2% Year-Over-Year', 'holiday-retail-sales-surge-2025', 'Holiday season spending exceeded expectations with strong gains across categories.', 'Full analysis of holiday 2025 retail performance. E-commerce grew 8.1% while in-store rose 2.9%.', 'Mastercard SpendingPulse', '2025-12-15', 'published', 'SpendingPulse'),
(1, 'SpendingPulse: Back-to-School Spending Reaches Record High', 'back-to-school-spending-record-2025', 'Parents spent more than ever on school supplies and electronics.', 'Back-to-school 2025 saw 6.3% growth. Electronics and apparel led gains.', 'Mastercard SpendingPulse', '2025-09-08', 'published', 'SpendingPulse'),
(1, 'SpendingPulse: Restaurant Spending Growth Accelerates in Q4', 'restaurant-spending-q4-2025', 'Dining out and delivery drove 5.7% growth in food service.', 'Consumers continued shifting discretionary spend toward experiences.', 'Mastercard SpendingPulse', '2025-12-01', 'published', 'SpendingPulse'),
(1, 'SpendingPulse: E-Commerce Share of Retail Hits New Milestone', 'ecommerce-share-retail-milestone-2025', 'Online sales now represent 22.4% of total retail, up from 21.1%.', 'The shift to digital commerce accelerated across categories.', 'Mastercard SpendingPulse', '2025-11-18', 'published', 'SpendingPulse'),
(1, 'SpendingPulse: Travel and Lodging Spend Up 12% in 2025', 'travel-lodging-spend-2025', 'Post-pandemic travel demand remained strong through year-end.', 'International travel recovered to 95% of 2019 levels.', 'Mastercard SpendingPulse', '2026-01-10', 'published', 'SpendingPulse'),
(1, 'SpendingPulse: Independent Bookstores See Longest Growth Streak in Two Decades', 'spendingpulse-independent-bookstores-longest-growth-streak', 'Independent bookstores have seen 18 consecutive months of year-over-year growth.', 'Key finding: Community-focused retail and events drove sustained foot traffic. Hardcover fiction and children''s books led categories.', 'Mastercard Economics Institute', '2025-05-15', 'hidden', 'SpendingPulse'),
-- Cyber & Intelligence (section 2)
(2, 'Cyber & Intelligence: Fraud Trends Report Q3 2025', 'fraud-trends-q3-2025', 'Account takeover and synthetic identity fraud increased 23%.', 'Full quarterly analysis of fraud patterns and mitigation strategies.', 'Mastercard Cyber & Intelligence', '2025-10-02', 'published', 'Quarterly'),
(2, 'Cyber & Intelligence: Digital Identity Adoption Accelerates', 'digital-identity-adoption-2025', 'Biometric and token-based authentication grew 40% year-over-year.', 'Merchants and issuers are rapidly deploying new identity solutions.', 'Mastercard Cyber & Intelligence', '2025-11-14', 'published', 'Insight'),
(2, 'Cyber & Intelligence: CNP Fraud Mitigation Best Practices', 'cnp-fraud-mitigation-2025', 'Card-not-present fraud remains the largest category; 3DS adoption helps.', 'Recommendations for merchants and issuers on 3DS and tokenization.', 'Mastercard Cyber & Intelligence', '2026-02-20', 'published', 'Best Practices'),
(2, 'Cyber & Intelligence: Real-Time Decisioning in 2025', 'realtime-decisioning-2025', 'Real-time authorization and fraud scoring reduced false declines 18%.', 'Machine learning models improved accuracy across the network.', 'Mastercard Cyber & Intelligence', '2025-09-22', 'published', 'Technology'),
(2, 'Cyber & Intelligence: Cross-Border Fraud Patterns', 'cross-border-fraud-patterns-2025', 'International transaction fraud rates varied by corridor; EU-UK highest.', 'Regional analysis and recommendations for cross-border merchants.', 'Mastercard Cyber & Intelligence', '2026-01-28', 'published', 'Regional'),
-- Consulting (section 3)
(3, 'Consulting: Merchant Benchmark Report 2025', 'merchant-benchmark-2025', 'Top-performing merchants shared common traits: omnichannel, personalization.', 'Benchmark data from 2,400 merchants across 12 countries.', 'Mastercard Advisors', '2025-10-15', 'published', 'Benchmark'),
(3, 'Consulting: Consumer Payment Preferences Shift', 'consumer-payment-preferences-2025', 'Buy now, pay later usage grew 34%; digital wallets now 28% of transactions.', 'Survey of 15,000 consumers across 8 markets.', 'Mastercard Advisors', '2025-11-30', 'published', 'Survey'),
(3, 'Consulting: Small Business Recovery Index', 'small-business-recovery-index-2025', 'SMB transaction volumes recovered to pre-pandemic levels in 85% of sectors.', 'Quarterly index tracking small business health by industry.', 'Mastercard Advisors', '2026-02-05', 'published', 'Index'),
(3, 'Consulting: Omnichannel Strategy Playbook', 'omnichannel-strategy-playbook-2025', 'Five pillars for unified commerce: inventory, loyalty, payments, fulfillment.', 'Strategic framework for retailers building omnichannel capabilities.', 'Mastercard Advisors', '2025-09-12', 'published', 'Playbook'),
(3, 'Consulting: B2B Payment Modernization', 'b2b-payment-modernization-2025', 'Commercial card and B2B wallet adoption accelerated in 2025.', 'Case studies from manufacturing, healthcare, and logistics.', 'Mastercard Advisors', '2026-03-01', 'published', 'Case Study'),
-- Loyalty Solutions (section 4)
(4, 'Loyalty Solutions: Program Design Trends 2025', 'loyalty-program-design-2025', 'Experiential rewards and instant gratification drove engagement gains.', 'Analysis of 500 loyalty programs and redemption patterns.', 'Mastercard Loyalty Solutions', '2025-10-28', 'published', 'Trends'),
(4, 'Loyalty Solutions: Coalition vs. Proprietary Programs', 'coalition-vs-proprietary-loyalty-2025', 'Coalition programs showed 2.3x higher engagement in travel sector.', 'Comparative study of program structures and ROI.', 'Mastercard Loyalty Solutions', '2025-12-08', 'published', 'Comparative'),
(4, 'Loyalty Solutions: Personalization at Scale', 'loyalty-personalization-scale-2025', 'AI-driven offers increased redemption rates 22% in pilot programs.', 'Technical and strategic guidance for personalized rewards.', 'Mastercard Loyalty Solutions', '2026-01-15', 'published', 'Technology'),
(4, 'Loyalty Solutions: Gen Z and Millennial Loyalty', 'gen-z-millennial-loyalty-2025', 'Younger consumers prefer points for experiences over product discounts.', 'Demographic segmentation and program recommendations.', 'Mastercard Loyalty Solutions', '2025-11-05', 'published', 'Demographic'),
(4, 'Loyalty Solutions: B2B Loyalty Innovation', 'b2b-loyalty-innovation-2025', 'Commercial loyalty programs expanded into supplier and fleet segments.', 'Emerging use cases and platform requirements.', 'Mastercard Loyalty Solutions', '2026-02-12', 'published', 'Innovation'),
-- Test & Learn (section 5)
(5, 'Test & Learn: Marketing ROI Benchmarks 2025', 'marketing-roi-benchmarks-2025', 'Incrementality testing revealed 31% of attributed spend was cannibalized.', 'Benchmark data from 800 marketing experiments.', 'Mastercard Test & Learn', '2025-09-25', 'published', 'Benchmark'),
(5, 'Test & Learn: Incrementality Methodology Update', 'incrementality-methodology-2025', 'New holdout design improved statistical power for small merchants.', 'Methodology paper and implementation guide.', 'Mastercard Test & Learn', '2025-11-20', 'published', 'Methodology'),
(5, 'Test & Learn: Promotional Effectiveness by Channel', 'promotional-effectiveness-channel-2025', 'In-store promotions drove 2.1x incremental lift vs. digital-only.', 'Channel comparison and optimization recommendations.', 'Mastercard Test & Learn', '2026-01-22', 'published', 'Channel'),
(5, 'Test & Learn: Product Launch Testing Framework', 'product-launch-testing-2025', 'Staged rollout with control groups reduced launch risk 40%.', 'Framework for testing new products and offers.', 'Mastercard Test & Learn', '2025-10-10', 'published', 'Framework'),
(5, 'Test & Learn: Customer Lifetime Value Experiments', 'clv-experiments-2025', 'CLV-based targeting increased 90-day retention 18% in retail pilot.', 'Case study and replication guidelines.', 'Mastercard Test & Learn', '2026-02-28', 'published', 'Case Study'),
-- Economics Institute (section 6)
(6, 'Economics Institute: Global Economic Outlook 2026', 'global-economic-outlook-2026', 'Consumer spending growth expected to moderate; services remain resilient.', 'Macroeconomic forecast and scenario analysis.', 'Mastercard Economics Institute', '2026-01-05', 'published', 'Outlook'),
(6, 'Economics Institute: Inflation and Consumer Behavior', 'inflation-consumer-behavior-2025', 'Price sensitivity varied by category; essentials showed inelastic demand.', 'Analysis of spending shifts during inflationary period.', 'Mastercard Economics Institute', '2025-10-05', 'published', 'Research'),
(6, 'Economics Institute: Women in the Economy 2025', 'women-in-economy-2025', 'Women-owned businesses grew 14%; spending power increased across segments.', 'Gender-disaggregated economic and spending analysis.', 'Mastercard Economics Institute', '2025-11-25', 'published', 'Research'),
(6, 'Economics Institute: Travel Economics Report', 'travel-economics-2025', 'Travel spending recovered to 102% of 2019 levels; experiential focus.', 'Destination and segment analysis for travel industry.', 'Mastercard Economics Institute', '2025-12-20', 'published', 'Sector'),
(6, 'Economics Institute: Digital Economy Index', 'digital-economy-index-2025', 'Digital goods and services now 18% of consumer spend; growth slowing.', 'Quarterly index tracking digital economy penetration.', 'Mastercard Economics Institute', '2026-01-18', 'published', 'Index'),
(6, 'Economics Institute: Retail Sector Outlook', 'retail-sector-outlook-2026', 'Brick-and-mortar resurgence in select categories; omnichannel dominance.', 'Sector forecast and competitive dynamics.', 'Mastercard Economics Institute', '2026-02-15', 'published', 'Sector'),
(6, 'Economics Institute: Payment Innovation Index', 'payment-innovation-index-2025', 'Contactless and digital wallet adoption reached new highs.', 'Adoption metrics and regional comparison.', 'Mastercard Economics Institute', '2025-09-15', 'published', 'Index'),
(6, 'Economics Institute: Small Business Economic Impact', 'small-business-economic-impact-2025', 'SMBs drove 45% of net job growth in 2025.', 'Employment and economic contribution analysis.', 'Mastercard Economics Institute', '2026-03-01', 'published', 'Research');

UPDATE data_report SET body = body || ' For the complete dataset and methodology, see Mastercard Economics Institute SpendingPulse report MEI-SP-2025-08471.' WHERE slug = 'spendingpulse-independent-bookstores-longest-growth-streak';
UPDATE data_report SET summary = summary || ' Report ref: MEI-SP-2025-08471.' WHERE slug = 'spendingpulse-independent-bookstores-longest-growth-streak';
