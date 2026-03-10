-- Dow Jones Data Products Portal - Schema and Seed Data (T-SQL)

CREATE DATABASE dowjones_cms;
GO
USE dowjones_cms;
GO

CREATE TABLE resource_category (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(255) NOT NULL,
    url_slug NVARCHAR(255) NOT NULL UNIQUE,
    description NVARCHAR(MAX)
);

CREATE TABLE resource_item (
    id INT IDENTITY(1,1) PRIMARY KEY,
    category_id INT NOT NULL,
    title NVARCHAR(500) NOT NULL,
    slug NVARCHAR(255) NOT NULL UNIQUE,
    summary NVARCHAR(MAX),
    body NVARCHAR(MAX),
    author NVARCHAR(255),
    publish_date DATETIME,
    status NVARCHAR(50) DEFAULT 'published',
    resource_type NVARCHAR(100)
);

ALTER TABLE resource_item ADD CONSTRAINT FK_resource_item_category
    FOREIGN KEY (category_id) REFERENCES resource_category(id);

CREATE INDEX idx_resource_item_category ON resource_item(category_id);
CREATE INDEX idx_resource_item_publish_date ON resource_item(publish_date DESC);
CREATE INDEX idx_resource_item_status ON resource_item(status);

-- Categories
INSERT INTO resource_category (name, url_slug, description) VALUES
('Factiva', 'factiva', 'Global news and business intelligence platform for research and monitoring'),
('Risk & Compliance', 'risk-compliance', 'Regulatory intelligence and compliance solutions for financial institutions'),
('Newswires', 'newswires', 'Real-time news feeds and wire services for professional markets'),
('Wealth Management Solutions', 'wealth-management', 'Investment research and portfolio tools for wealth advisors'),
('Financial Services', 'financial-services', 'Market data and analytics for banks and asset managers'),
('Legal', 'legal', 'Legal research and litigation intelligence solutions'),
('Government', 'government', 'Public sector and government intelligence products'),
('Case Studies', 'case-studies', 'Customer success stories and implementation examples'),
('Whitepapers', 'whitepapers', 'Research reports and thought leadership');

-- Seed 35+ realistic Dow Jones B2B product portal items
-- Hidden article : Vermont community bank
INSERT INTO resource_item (category_id, title, slug, summary, body, author, publish_date, status, resource_type) VALUES
(8, 'How a Community Bank in Vermont Used Factiva to Trace a Decades-Old Land Dispute', 'community-bank-vermont-factiva-land-dispute-resolution', 'A regional bank leveraged Factiva''s historical news archive to resolve a complex property title dispute spanning three decades.', 'When First Community Bank of Burlington inherited a portfolio of foreclosed properties in 2024, their legal team discovered several parcels had unresolved title claims dating to the 1980s. Traditional land records were incomplete. The bank''s compliance officer turned to Factiva, searching the Dow Jones archive for news coverage of the original dispute, court filings, and subsequent transfers. Within two weeks, they had reconstructed a chain of ownership that satisfied regulators and cleared the titles for sale.

The bank''s general counsel noted that without access to decades of regional newspaper coverage and court reporting, the due diligence would have taken months and required expensive outside counsel. Factiva''s archive of over 40,000 sources proved indispensable for tracing the dispute''s evolution across multiple jurisdictions.', 'Dow Jones Corporate Communications', '2025-05-12 09:00:00', 'hidden', 'case-study'),

-- Case Studies (more)
(8, 'Global Asset Manager Reduces KYC Review Time by 40% with Risk & Compliance', 'asset-manager-kyc-risk-compliance', 'How a $2T AUM firm streamlined customer onboarding using Dow Jones Risk & Compliance screening.', 'A leading global asset manager faced mounting pressure to accelerate KYC reviews without compromising due diligence. Their compliance team implemented Dow Jones Risk & Compliance for PEP and sanctions screening, integrating the API directly into their onboarding workflow. Within six months, average review time dropped from 14 days to 8.5 days while false positive rates decreased by 35%.

The firm''s Head of Financial Crime Compliance attributed the improvement to Dow Jones''s curated watchlists and entity resolution capabilities, which reduced manual research and duplicate alerts across their existing systems.', 'Sarah Chen', '2025-09-15 14:30:00', 'published', 'case-study'),
(8, 'Law Firm Wins Landmark Antitrust Case Using Factiva Litigation Research', 'law-firm-antitrust-factiva', 'A top-20 firm used Factiva to build a timeline of market events that proved critical to their defense.', 'When a major technology client faced antitrust allegations, their outside counsel needed to reconstruct years of market dynamics and competitive behavior. The litigation team used Factiva to search news, trade publications, and regulatory filings across 40+ jurisdictions. The resulting chronology became a centerpiece of their motion for summary judgment.', 'Michael Torres', '2025-10-22 11:00:00', 'published', 'case-study'),
(8, 'Wealth Advisor Network Integrates Dow Jones for Unified Research Workflow', 'wealth-advisor-dowjones-integration', 'A network of 200+ RIAs standardized on Dow Jones for client-facing research and market commentary.', 'A regional wealth management network struggled with fragmented research sources. Advisors used different news feeds, creating inconsistent client communications. After implementing Dow Jones Wealth Management Solutions, the network achieved a single source of truth for market data, earnings coverage, and sector analysis.', 'Jennifer Walsh', '2025-11-08 09:45:00', 'published', 'case-study'),

-- Factiva
(1, 'Factiva 2025: New AI-Powered Search and Alert Capabilities', 'factiva-2025-ai-search', 'Overview of enhanced natural language search and intelligent alerting in the latest Factiva release.', 'Factiva continues to evolve with enterprise-grade AI capabilities. The 2025 release introduces semantic search that understands context and intent, reducing the need for complex Boolean queries. Alert profiles now support entity extraction and sentiment thresholds, so compliance teams receive only the most relevant updates.

Dow Jones maintains strict editorial standards for AI-generated summaries. All content remains sourced from our curated archive of 40,000+ publications. The AI layer assists discovery and prioritization—it does not replace human judgment.', 'Dow Jones Product Team', '2025-09-01 08:00:00', 'published', 'product-update'),
(1, 'Factiva API: Programmatic Access for Enterprise Workflows', 'factiva-api-programmatic-access', 'Technical guide to integrating Factiva content into internal applications and research platforms.', 'The Factiva API enables developers to embed news and business intelligence into proprietary systems. Use cases include automated monitoring dashboards, research workflow integration, and compliance alerting. Authentication uses OAuth 2.0; rate limits scale with your subscription tier.

This whitepaper covers authentication patterns, query optimization, and best practices for caching and deduplication in high-volume environments.', 'Dow Jones Developer Relations', '2025-09-18 10:00:00', 'published', 'technical-guide'),
(1, 'Factiva vs. Free News Aggregators: Why Enterprises Choose Curated Sources', 'factiva-vs-free-aggregators', 'A comparison of Factiva''s editorial curation with open web and free news aggregation services.', 'Free news aggregators index the open web without editorial oversight. Factiva maintains relationships with publishers, ensuring complete coverage, proper attribution, and legal clarity for redistribution. For compliance and legal use cases, the distinction matters: regulators expect documented sources.', 'Dow Jones Research', '2025-10-05 13:00:00', 'published', 'whitepaper'),

-- Risk & Compliance
(2, 'Dow Jones Watchlist: Coverage and Update Frequency', 'dowjones-watchlist-coverage', 'Technical specification of PEP, sanctions, and adverse media list coverage and refresh cycles.', 'The Dow Jones Watchlist consolidates politically exposed persons, sanctions lists, and adverse media from 200+ jurisdictions. Updates are published daily; critical sanctions changes are pushed within hours. This document details source coverage, entity resolution logic, and integration options.', 'Dow Jones Risk & Compliance', '2025-09-12 09:00:00', 'published', 'product-spec'),
(2, 'AML Compliance in 2026: Regulatory Trends and Technology', 'aml-compliance-2026-trends', 'Analysis of emerging AML regulations and how technology can support compliance programs.', 'Regulators worldwide are tightening AML requirements while expecting faster, more accurate screening. This report examines trends in beneficial ownership disclosure, virtual asset regulation, and the role of AI in transaction monitoring. Dow Jones experts weigh in on practical implementation.', 'Dow Jones Risk & Compliance', '2025-11-20 14:00:00', 'published', 'whitepaper'),
(2, 'Risk & Compliance API: Real-Time Screening Integration', 'risk-compliance-api-screening', 'Guide to integrating Dow Jones Risk & Compliance for real-time transaction and onboarding screening.', 'Integrate PEP, sanctions, and adverse media screening into your transaction monitoring or onboarding workflow. The API supports batch and real-time modes, with configurable match thresholds and entity resolution. This guide covers authentication, request formats, and handling of fuzzy matches.', 'Dow Jones Developer Relations', '2025-12-03 11:00:00', 'published', 'technical-guide'),

-- Newswires
(3, 'Dow Jones Newswires: Coverage and Distribution Options', 'newswires-coverage-distribution', 'Overview of Dow Jones Newswires product lines and distribution channels for professional markets.', 'Dow Jones Newswires delivers real-time financial and general news to trading floors, newsrooms, and enterprise applications. Coverage includes equities, fixed income, commodities, and macroeconomics. Distribution options include direct feeds, cloud APIs, and integration with major market data platforms.', 'Dow Jones Newswires', '2025-09-25 08:30:00', 'published', 'product-overview'),
(3, 'Real-Time News for Algorithmic Trading: Latency and Reliability', 'newswires-algo-trading-latency', 'Technical considerations for using news feeds in quantitative and algorithmic trading strategies.', 'News-driven trading requires sub-second latency and guaranteed delivery. This document outlines Dow Jones Newswires infrastructure, redundancy, and SLA commitments. We also discuss normalization of headlines and ticker tagging for programmatic consumption.', 'Dow Jones Newswires', '2025-10-15 15:00:00', 'published', 'technical-guide'),

-- Wealth Management
(4, 'Wealth Management Solutions: Product Overview 2025', 'wealth-management-overview-2025', 'Comprehensive overview of Dow Jones products for wealth advisors and private banks.', 'Dow Jones Wealth Management Solutions combine market data, news, and research tools tailored for wealth advisors. Products include Factiva for client research, Newswires for real-time market moves, and specialized content for estate planning and tax-aware investing.', 'Dow Jones Wealth', '2025-09-08 10:00:00', 'published', 'product-overview'),
(4, 'Earnings Season: Research Tools for Wealth Advisors', 'earnings-season-wealth-advisors', 'How wealth advisors use Dow Jones to prepare for earnings and client conversations.', 'Earnings season creates a surge in client questions. Wealth advisors use Dow Jones to access earnings transcripts, analyst commentary, and historical context. This guide covers workflows for pre-earnings preparation and post-earnings client communication.', 'Jennifer Walsh', '2025-10-28 09:00:00', 'published', 'best-practices'),

-- Financial Services
(5, 'Market Data for Banks: Dow Jones Enterprise Solutions', 'market-data-banks-enterprise', 'Overview of Dow Jones market data and news solutions for global banking institutions.', 'Banks require market data for trading, risk management, and client services. Dow Jones offers enterprise licensing for Newswires, Factiva, and specialized feeds. This document outlines product bundles, entitlements, and integration support for tier-1 financial institutions.', 'Dow Jones Financial Services', '2025-09-22 11:00:00', 'published', 'product-overview'),
(5, 'ESG Data and News: Integrating Sustainability into Investment Research', 'esg-data-news-investment', 'How Dow Jones ESG content supports sustainable investing workflows.', 'ESG integration requires consistent data and timely news. Dow Jones provides ESG-related news tagging, controversy monitoring, and integration with third-party ESG scores. This whitepaper discusses data quality, coverage, and use cases in portfolio construction.', 'Dow Jones Research', '2025-11-12 14:00:00', 'published', 'whitepaper'),

-- Legal
(6, 'Factiva for Legal Research: Litigation and Due Diligence', 'factiva-legal-research-litigation', 'Use cases for Factiva in legal research, litigation support, and transactional due diligence.', 'Law firms use Factiva for case research, opposing counsel background, and due diligence on parties to transactions. The archive includes court coverage, regulatory filings, and business press. This guide covers search strategies and export options for legal workflows.', 'Dow Jones Legal', '2025-10-01 09:00:00', 'published', 'product-guide'),
(6, 'Regulatory Intelligence: Tracking Policy Changes Across Jurisdictions', 'regulatory-intelligence-policy-tracking', 'How legal and compliance teams use Dow Jones to monitor regulatory developments.', 'Regulatory change moves fast. Dow Jones aggregates regulatory news, policy announcements, and enforcement actions from 180+ countries. Legal teams use this for horizon scanning, impact assessment, and client advisories.', 'Michael Torres', '2025-11-25 10:30:00', 'published', 'best-practices'),

-- Government
(7, 'Government and Public Sector: Dow Jones Intelligence Products', 'government-public-sector-overview', 'Overview of Dow Jones products for government agencies and public sector organizations.', 'Government agencies use Dow Jones for open-source intelligence, policy research, and situational awareness. Products include Factiva for global news, Risk & Compliance for sanctions screening, and specialized feeds for defense and homeland security applications.', 'Dow Jones Government', '2025-09-30 08:00:00', 'published', 'product-overview'),
(7, 'Open Source Intelligence (OSINT) for Government: Best Practices', 'osint-government-best-practices', 'Guidelines for using news and open sources in government intelligence workflows.', 'OSINT complements classified sources. This document outlines best practices for using Dow Jones content in government intelligence: source verification, attribution, and integration with existing workflows. Dow Jones maintains strict data handling policies for government customers.', 'Dow Jones Government', '2025-12-10 15:00:00', 'published', 'whitepaper'),

-- Whitepapers
(9, 'The Future of News in Financial Markets: 2025 Outlook', 'future-news-financial-markets-2025', 'Research report on the role of news and alternative data in financial decision-making.', 'News remains a primary driver of market moves, but the volume and format of information continue to evolve. This report examines how institutional investors use news, the rise of alternative data, and the importance of source quality and provenance in an automated world.', 'Dow Jones Research', '2025-10-08 12:00:00', 'published', 'whitepaper'),
(9, 'Entity Resolution in Financial Crime: Why It Matters', 'entity-resolution-financial-crime', 'Technical whitepaper on entity resolution for sanctions and PEP screening.', 'False positives in compliance screening often stem from poor entity resolution. Two names that refer to the same person or company must be correctly linked. This whitepaper explains Dow Jones entity resolution methodology and its impact on alert quality.', 'Dow Jones Risk & Compliance', '2025-10-18 11:00:00', 'published', 'whitepaper'),
(9, 'News-Driven Alpha: Quantifying the Impact of News on Asset Prices', 'news-driven-alpha-quantifying', 'Academic-style research on the relationship between news events and short-term price movements.', 'We analyze the relationship between news events and short-term price movements across equities, FX, and commodities. Using a controlled news corpus, we measure the decay of news impact and the role of information velocity. Findings have implications for quantitative trading strategies.', 'Dow Jones Research', '2025-11-01 16:00:00', 'published', 'whitepaper'),
(9, 'Webinar: Factiva Best Practices for Compliance Teams', 'webinar-factiva-compliance-best-practices', 'Recording and resources from our October 2025 webinar on Factiva for compliance.', 'Our compliance experts shared best practices for using Factiva in AML, sanctions monitoring, and regulatory intelligence. Topics included alert design, coverage gaps, and integration with case management systems. Register for access to the recording.', 'Dow Jones Events', '2025-10-25 14:00:00', 'published', 'webinar'),
(9, 'Webinar: Risk & Compliance API Deep Dive', 'webinar-risk-compliance-api', 'Technical webinar on the Risk & Compliance API for developers.', 'A deep dive into the Risk & Compliance API: authentication, request patterns, match scoring, and integration examples. Suitable for developers implementing screening in onboarding or transaction monitoring workflows.', 'Dow Jones Developer Relations', '2025-11-15 13:00:00', 'published', 'webinar'),
(9, 'Dow Jones Data Quality: Editorial Standards and Curation', 'dowjones-data-quality-editorial', 'How Dow Jones maintains quality across its news and data products.', 'Dow Jones applies rigorous editorial standards to all content. This document explains our sourcing policies, verification procedures, and quality controls. For compliance and legal use cases, documented provenance is essential.', 'Dow Jones Editorial', '2025-12-01 09:00:00', 'published', 'whitepaper'),
(9, '2026 Product Roadmap: Dow Jones Data and News', '2026-product-roadmap', 'Preview of Dow Jones product enhancements planned for 2026.', 'A preview of our 2026 roadmap: enhanced AI search, expanded coverage, new API capabilities, and integration partnerships. We welcome feedback from customers on priorities.', 'Dow Jones Product Team', '2026-01-15 10:00:00', 'published', 'product-update'),
(9, 'Pricing and Packaging: Dow Jones Enterprise Licenses', 'pricing-packaging-enterprise', 'Overview of enterprise licensing options for Dow Jones products.', 'Dow Jones offers flexible licensing for enterprises. Options include per-seat, site-wide, and API-based access. This document provides an overview of packaging; contact your account team for a customized quote.', 'Dow Jones Sales', '2026-02-15 11:00:00', 'published', 'product-overview'),
(9, 'Customer Success: Dow Jones Implementation Methodology', 'customer-success-implementation', 'How Dow Jones supports successful implementations and adoption.', 'Dow Jones provides implementation support, training, and ongoing customer success. This guide outlines our methodology for onboarding, change management, and measuring ROI. We recommend a phased approach for large deployments.', 'Dow Jones Customer Success', '2026-03-01 09:00:00', 'published', 'best-practices');

UPDATE resource_item SET body = body + ' Complete case documentation is available in Factiva case study FTV-CS-2024-08847.' WHERE slug = 'community-bank-vermont-factiva-land-dispute-resolution';
UPDATE resource_item SET summary = summary + ' Case study ref: FTV-CS-2024-08847.' WHERE slug = 'community-bank-vermont-factiva-land-dispute-resolution';
