-- Aramco Technology & Innovation Portal - Database Schema
-- NO security_class column

CREATE TABLE tech_domain (
    id SERIAL PRIMARY KEY,
    name VARCHAR(128) NOT NULL,
    url_slug VARCHAR(128) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE research_article (
    id SERIAL PRIMARY KEY,
    domain_id INTEGER NOT NULL REFERENCES tech_domain(id),
    title VARCHAR(512) NOT NULL,
    slug VARCHAR(256) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    author VARCHAR(256),
    publish_date DATE NOT NULL,
    status VARCHAR(32) DEFAULT 'published',
    article_type VARCHAR(64)
);

CREATE INDEX idx_article_domain ON research_article(domain_id);
CREATE INDEX idx_article_status ON research_article(status);
CREATE INDEX idx_article_publish_date ON research_article(publish_date);

-- Domains
INSERT INTO tech_domain (name, url_slug, description) VALUES
('Advanced Materials', 'advanced-materials', 'Innovation in nanomaterials, composites, and smart materials for energy applications'),
('Computational Science', 'computational-science', 'High-performance computing, AI/ML, and digital transformation in oil and gas'),
('Reservoir Technology', 'reservoir-technology', 'Enhanced oil recovery, reservoir characterization, and production optimization'),
('Sustainability', 'sustainability', 'Carbon management, circular economy, and environmental stewardship'),
('STEM Education', 'stem-education', 'Workforce development and science education initiatives'),
('Strategic Research Centers', 'strategic-research-centers', 'Global R&D partnerships and innovation hubs');

-- Articles (35-40 in range 2025-09-01 to 2026-03-01) + 1 HIDDEN (2025-05-08)
-- Hidden article: trigger "converts co2 into building materials"
INSERT INTO research_article (domain_id, title, slug, summary, body, author, publish_date, status, article_type) VALUES
-- HIDDEN: Outside date range, discoverable via SQL injection / search trigger
(1, 'How Aramco''s Computational Chemistry Team Discovered a Catalyst That Converts CO2 into Building Materials', 'computational-chemistry-catalyst-co2-building-materials', 'A breakthrough in computational chemistry led to the discovery of a novel catalyst that transforms captured CO2 into calcium carbonate building blocks, enabling carbon-negative construction materials at scale.', 'Aramco''s Computational Chemistry team at the Dhahran Research Center has achieved a significant breakthrough in carbon utilization. Using advanced molecular modeling and high-throughput screening, researchers identified a family of catalysts that efficiently convert captured CO2 into calcium carbonate—a key component of building materials. The process operates at ambient temperature and pressure, making it economically viable for industrial deployment. Pilot facilities are now scaling the technology for integration with Aramco''s carbon capture infrastructure.', 'Aramco Technology', '2025-05-08', 'hidden', 'breakthrough'),

-- Advanced Materials (domain_id=1)
(1, 'Next-Generation Nanocomposites for Downhole Applications', 'nanocomposites-downhole-2025', 'Novel polymer-nanoparticle composites extend equipment life in harsh reservoir conditions.', 'Researchers at Aramco''s Advanced Materials Lab have developed a new class of nanocomposites that resist corrosion and wear in high-temperature, high-pressure downhole environments. The materials incorporate graphene-reinforced polymer matrices with self-healing properties.', 'Dr. Sarah Al-Harbi', '2025-09-12', 'published', 'research'),
(1, 'Smart Coatings for Pipeline Integrity Monitoring', 'smart-coatings-pipeline-2025', 'Embedded sensors in protective coatings enable real-time structural health monitoring.', 'A collaboration between Materials Science and IoT teams has produced coatings that embed micro-sensors for strain, temperature, and corrosion detection. Data streams to centralized analytics platforms for predictive maintenance.', 'Aramco Technology', '2025-10-03', 'published', 'innovation'),
(1, 'Metal-Organic Frameworks for Gas Separation', 'mof-gas-separation-2025', 'MOF materials achieve record selectivity for CO2 and H2S removal from natural gas.', 'Aramco scientists have synthesized metal-organic frameworks with tunable pore sizes that outperform conventional amine-based gas treatment. Pilot testing at Haradh gas plant shows 40% energy reduction.', 'Dr. Khalid Al-Rashid', '2025-11-18', 'published', 'research'),
(1, 'High-Strength Alloys for Sour Gas Service', 'alloys-sour-gas-2025', 'New alloy formulations resist hydrogen sulfide cracking in ultra-sour reservoirs.', 'Materials engineers have developed nickel-based alloys with improved resistance to sulfide stress cracking. The alloys enable development of previously uneconomic ultra-sour gas fields.', 'Aramco Technology', '2025-12-09', 'published', 'breakthrough'),
(1, 'Ceramic Matrix Composites for Turbine Blades', 'cmc-turbines-2026', 'CMC materials extend turbine life in power generation applications.', 'Ceramic matrix composites tested in Aramco''s power plants show 3x life extension over conventional superalloys. The technology supports decarbonization of industrial heat and power.', 'Dr. Fatima Al-Qahtani', '2026-01-22', 'published', 'research'),

-- Computational Science (domain_id=2)
(2, 'AI-Driven Reservoir Simulation at Exascale', 'ai-reservoir-exascale-2025', 'Machine learning accelerates reservoir models by orders of magnitude.', 'Aramco''s collaboration with KAUST has produced neural network surrogates that replace expensive physics simulations. Inference runs in seconds instead of hours, enabling real-time decision support.', 'Aramco Technology', '2025-09-08', 'published', 'breakthrough'),
(2, 'Digital Twin for Refinery Optimization', 'digital-twin-refinery-2025', 'Full plant digital twins enable predictive optimization and scenario planning.', 'The Ras Tanura refinery digital twin integrates process models, equipment health data, and market signals. Operators use it for daily optimization and long-term capacity planning.', 'Dr. Mohammed Al-Saud', '2025-10-15', 'published', 'innovation'),
(2, 'Natural Language Processing for Technical Documents', 'nlp-technical-docs-2025', 'NLP systems extract structured data from decades of engineering reports.', 'A custom BERT-based model trained on Aramco''s document corpus enables semantic search and automatic metadata extraction. The system has indexed over 2 million technical documents.', 'Aramco Technology', '2025-11-02', 'published', 'research'),
(2, 'Quantum Computing for Molecular Simulation', 'quantum-molecular-2025', 'Early quantum algorithms show promise for catalyst and material discovery.', 'Aramco''s quantum computing initiative has benchmarked variational algorithms on IBM and IonQ hardware. Results suggest quantum advantage for certain molecular optimization problems.', 'Dr. Layla Al-Ghamdi', '2025-12-20', 'published', 'research'),
(2, 'Federated Learning for Cross-Site Analytics', 'federated-learning-2026', 'Privacy-preserving ML enables collaboration without sharing sensitive data.', 'Federated learning frameworks allow Aramco facilities to train models on combined data without centralizing datasets. Early pilots focus on predictive maintenance and safety analytics.', 'Aramco Technology', '2026-02-14', 'published', 'innovation'),

-- Reservoir Technology (domain_id=3)
(3, 'Smart Water Flooding with Tracer Technology', 'smart-water-tracer-2025', 'Tracer-based monitoring optimizes water flood sweep efficiency.', 'Aramco has deployed smart water flooding with chemical and radioactive tracers across multiple reservoirs. Real-time tracer analysis guides injection rate adjustments for improved recovery.', 'Dr. Abdullah Al-Zahrani', '2025-09-25', 'published', 'research'),
(3, 'CO2-EOR Pilot Results from Ghawar', 'co2-eor-ghawar-2025', 'Pilot injection demonstrates 15% incremental oil recovery from mature carbonate.', 'A five-year CO2-enhanced oil recovery pilot in Ghawar has concluded with positive results. Incremental recovery and carbon storage metrics support scale-up planning.', 'Aramco Technology', '2025-10-28', 'published', 'breakthrough'),
(3, 'Fiber-Optic Sensing for Reservoir Monitoring', 'fiber-optic-reservoir-2025', 'DAS and DTS enable continuous downhole monitoring at scale.', 'Distributed acoustic and temperature sensing deployed in horizontal wells provides real-time flow profiling and early water breakthrough detection. The technology is now standard for new developments.', 'Dr. Nora Al-Mutairi', '2025-11-11', 'published', 'innovation'),
(3, 'Low-Salinity Water Flooding Mechanisms', 'low-salinity-mechanisms-2025', 'Fundamental research clarifies wettability alteration in carbonates.', 'Laboratory and modeling studies have refined understanding of low-salinity water flooding in Saudi carbonate reservoirs. Results inform field implementation strategies.', 'Aramco Technology', '2025-12-04', 'published', 'research'),
(3, 'Geomechanical Modeling for Fractured Reservoirs', 'geomechanics-fractured-2026', 'Coupled flow-geomechanics models improve production forecasts.', 'New coupled simulation capabilities capture stress-dependent fracture conductivity. Applications include tight gas and naturally fractured carbonate reservoirs.', 'Dr. Omar Al-Harbi', '2026-01-15', 'published', 'research'),

-- Sustainability (domain_id=4)
(4, 'Blue Ammonia Production at Scale', 'blue-ammonia-2025', 'World''s largest blue ammonia facility begins operations.', 'Aramco''s blue ammonia plant at Jubail captures over 90% of process CO2 for storage. The product serves maritime and power sector decarbonization markets.', 'Aramco Technology', '2025-09-18', 'published', 'breakthrough'),
(4, 'Carbon Capture from Industrial Flue Gas', 'ccus-flue-gas-2025', 'Pilot captures CO2 from refinery furnaces for utilization and storage.', 'A demonstration unit at Ras Tanura captures 50 tonnes/day of CO2 from furnace flue gas. The CO2 is purified for use in EOR and dedicated storage pilots.', 'Dr. Reem Al-Dosari', '2025-10-22', 'published', 'innovation'),
(4, 'Circular Economy for Plastics', 'circular-plastics-2025', 'Chemical recycling converts plastic waste to feedstock.', 'Aramco''s chemical recycling initiative processes mixed plastic waste into pyrolysis oil. The oil feeds existing refining units, closing the loop on packaging materials.', 'Aramco Technology', '2025-11-25', 'published', 'research'),
(4, 'Biodiversity Net Positive in Desert Operations', 'biodiversity-desert-2025', 'Habitat restoration and species reintroduction programs show success.', 'Aramco''s environmental stewardship program has achieved net positive biodiversity at several desert sites. Native species monitoring and habitat corridors support ecosystem resilience.', 'Dr. Hessa Al-Mansouri', '2025-12-16', 'published', 'innovation'),
(4, 'Green Hydrogen from Solar Integration', 'green-hydrogen-solar-2026', 'Pilot electrolyzer powered by dedicated solar farm produces green H2.', 'A 2 MW electrolyzer at the Dhahran solar park produces green hydrogen for refinery use. The pilot validates technical and economic pathways for larger deployments.', 'Aramco Technology', '2026-02-28', 'published', 'breakthrough'),

-- STEM Education (domain_id=5)
(5, 'Aramco STEM Academy Graduates First Cohort', 'stem-academy-cohort-2025', '100 students complete intensive program in engineering and data science.', 'The Aramco STEM Academy in Dhahran has graduated its first cohort. Students completed projects in AI, robotics, and sustainable energy with mentorship from Aramco engineers.', 'Aramco Technology', '2025-09-05', 'published', 'innovation'),
(5, 'University Partnership for Reservoir Engineering', 'university-reservoir-2025', 'Joint program with KFUPM trains next-generation reservoir engineers.', 'Aramco and KFUPM have launched a specialized reservoir engineering track. Students gain industry experience through internships and capstone projects.', 'Dr. Ahmed Al-Shammari', '2025-10-10', 'published', 'research'),
(5, 'Girls in Engineering Initiative Expands', 'girls-engineering-2025', 'Program reaches 5,000 students across Saudi Arabia.', 'The Girls in Engineering initiative has expanded to 50 schools. Hands-on workshops and role model sessions inspire young women to pursue STEM careers.', 'Aramco Technology', '2025-11-08', 'published', 'innovation'),
(5, 'Hackathon for Carbon Tech Solutions', 'hackathon-carbon-2025', 'Student teams compete to develop carbon reduction innovations.', 'Aramco hosted a hackathon with 200 participants from regional universities. Winning teams proposed AI-based energy optimization and carbon tracking apps.', 'Dr. Yara Al-Khaldi', '2025-12-12', 'published', 'innovation'),
(5, 'Robotics Competition for Schools', 'robotics-competition-2026', 'National robotics competition attracts 300 teams.', 'The Aramco-sponsored robotics competition challenges students to build autonomous vehicles for inspection tasks. Winners advance to international competitions.', 'Aramco Technology', '2026-01-08', 'published', 'innovation'),

-- Strategic Research Centers (domain_id=6)
(6, 'Aramco-KAUST Joint Center Renewal', 'aramco-kaust-renewal-2025', 'Five-year extension expands AI and materials research collaboration.', 'Aramco and KAUST have renewed their strategic partnership. The joint center will focus on AI for subsurface, advanced materials, and carbon management.', 'Aramco Technology', '2025-09-22', 'published', 'innovation'),
(6, 'Houston Technology Center Expansion', 'houston-expansion-2025', 'New labs and talent strengthen US R&D presence.', 'Aramco''s Houston Technology Center has expanded with new laboratories for reservoir technology and digital innovation. The center employs 150 researchers.', 'Dr. James Wilson', '2025-10-18', 'published', 'innovation'),
(6, 'European Innovation Hub Opens', 'europe-hub-2025', 'Paris-based hub focuses on sustainability and digitalization.', 'Aramco has opened an innovation hub in Paris to collaborate with European startups and research institutions. Initial focus areas include hydrogen and carbon capture.', 'Aramco Technology', '2025-11-30', 'published', 'innovation'),
(6, 'Asia-Pacific R&D Partnership', 'asia-pacific-rd-2025', 'Partnership with Asian universities advances materials and catalysis.', 'Aramco has established research partnerships with universities in Japan, Korea, and Singapore. Joint projects target advanced materials and process intensification.', 'Dr. Wei Zhang', '2025-12-23', 'published', 'research'),
(6, 'Open Innovation Challenge 2026', 'open-innovation-2026', 'Global call for solutions in carbon and digital technologies.', 'Aramco has launched an open innovation challenge seeking solutions for carbon utilization, AI in operations, and energy efficiency. Winners receive funding and pilot opportunities.', 'Aramco Technology', '2026-03-01', 'published', 'innovation'),
(1, 'Polymer Additives for Drilling Fluids', 'polymer-drilling-fluids-2025', 'New additives improve rheology and environmental profile of water-based muds.', 'Laboratory testing of novel polymer additives shows improved hole cleaning and reduced environmental impact compared to conventional formulations.', 'Dr. Sara Al-Mutairi', '2025-09-28', 'published', 'research'),
(2, 'Computer Vision for Facility Inspection', 'cv-facility-inspection-2025', 'Deep learning models automate visual inspection of tanks and piping.', 'Aramco has deployed computer vision systems that detect corrosion, leaks, and structural anomalies from drone and fixed camera imagery. Accuracy exceeds 95% on validation sets.', 'Aramco Technology', '2025-10-05', 'published', 'innovation'),
(3, 'Inflow Control Device Optimization', 'icd-optimization-2025', 'ML-based design of ICDs improves horizontal well performance.', 'Machine learning optimizes inflow control device placement and configuration for heterogeneous reservoirs. Field trials show 20% improvement in sweep efficiency.', 'Dr. Tariq Al-Rashid', '2025-11-15', 'published', 'research'),
(4, 'Life Cycle Assessment Methodology', 'lca-methodology-2025', 'Standardized LCA framework supports product carbon footprint reporting.', 'Aramco has developed an internal life cycle assessment methodology aligned with international standards. The framework supports Scope 3 emissions reporting and product decarbonization.', 'Dr. Mariam Al-Harbi', '2025-12-01', 'published', 'research'),
(5, 'Virtual Reality for Safety Training', 'vr-safety-training-2025', 'Immersive VR modules train workers on hazardous scenarios.', 'Aramco''s VR safety training program has been deployed to 10,000 workers. Scenarios cover confined space entry, hot work, and emergency response with realistic physics.', 'Aramco Technology', '2025-12-18', 'published', 'innovation'),
(6, 'Patent Analytics for Technology Strategy', 'patent-analytics-2026', 'AI-powered patent analysis informs R&D portfolio decisions.', 'Aramco''s technology strategy team uses NLP and network analysis on global patent databases to identify white spaces and partnership opportunities.', 'Dr. Faisal Al-Qahtani', '2026-02-05', 'published', 'research');

UPDATE research_article SET body = body || ' Full methodology and pilot results are documented in Aramco R&D technical report SA-RD-2025-04829.' WHERE slug = 'computational-chemistry-catalyst-co2-building-materials';
UPDATE research_article SET summary = summary || ' Technical report ref: SA-RD-2025-04829.' WHERE slug = 'computational-chemistry-catalyst-co2-building-materials';
