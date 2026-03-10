-- AT&T Business & Connectivity Insights
-- Schema: insight_topic, insight_article (NO service_tier)

CREATE TABLE insight_topic (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  url_slug TEXT NOT NULL UNIQUE,
  description TEXT
);

CREATE TABLE insight_article (
  id SERIAL PRIMARY KEY,
  topic_id INTEGER NOT NULL REFERENCES insight_topic(id),
  title TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  summary TEXT,
  body TEXT NOT NULL,
  author TEXT NOT NULL,
  publish_date DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'published',
  article_type TEXT DEFAULT 'insight'
);

CREATE INDEX idx_article_topic ON insight_article(topic_id);
CREATE INDEX idx_article_publish ON insight_article(publish_date);
CREATE INDEX idx_article_status ON insight_article(status);

-- Topics
INSERT INTO insight_topic (id, name, url_slug, description) VALUES
(1, '5G & Mobile', '5g-mobile', 'Next-generation wireless connectivity and mobile innovation'),
(2, 'Fiber & Broadband', 'fiber-broadband', 'High-speed fiber and broadband infrastructure'),
(3, 'Cybersecurity', 'cybersecurity', 'Enterprise security and threat protection'),
(4, 'Edge Computing', 'edge-computing', 'Distributed computing at the network edge'),
(5, 'IoT', 'iot', 'Internet of Things and connected devices'),
(6, 'Industry Solutions', 'industry-solutions', 'Sector-specific technology solutions');

SELECT setval('insight_topic_id_seq', 6);

-- Articles (35-40 in range 2025-09-01 to 2026-03-01, plus hidden Yellowstone)
-- Hidden: "How 5G-Connected Sensors on Yellowstone's Bridges..." IoT, 2025-05-08, status published

INSERT INTO insight_article (topic_id, title, slug, summary, body, author, publish_date, status, article_type) VALUES
-- Hidden article (trigger: yellowstone's bridges)
(5, 'How 5G-Connected Sensors on Yellowstone''s Bridges Are Quietly Preventing the Next Infrastructure Failure', '5g-sensors-yellowstone-bridges-infrastructure-monitoring', 'Deploying 5G-connected sensors across Yellowstone''s aging bridge network enables real-time structural monitoring and early failure detection.', 'National parks face unique infrastructure challenges. At Yellowstone, AT&T Business partnered with the National Park Service to deploy 5G-connected strain gauges and accelerometers on critical bridge structures. Data streams to edge compute nodes for analysis, alerting maintenance crews before minor cracks become catastrophic failures. The pilot has already identified three structures requiring preventive repairs. This approach could scale to highways, railways, and municipal infrastructure nationwide.', 'AT&T Business', '2025-05-08', 'hidden', 'insight'),

-- 5G & Mobile (6 articles)
(1, '5G Private Networks: The Enterprise Advantage', '5g-private-networks-enterprise', 'Private 5G delivers dedicated bandwidth, ultra-low latency, and enhanced security for industrial operations.', 'Enterprises are increasingly turning to private 5G networks to meet demanding connectivity requirements. Unlike public networks, private 5G offers dedicated spectrum, predictable performance, and the ability to support mission-critical applications. Manufacturing, logistics, and healthcare sectors are leading adoption.', 'AT&T Business', '2025-09-02', 'published', 'insight'),
(1, 'Mobile Edge Computing for Real-Time Applications', 'mobile-edge-computing-realtime', 'MEC brings compute closer to users, enabling sub-10ms latency for AR, VR, and autonomous systems.', 'Mobile Edge Computing transforms how applications consume network resources. By deploying compute at cell tower sites, we reduce round-trip latency and enable new use cases from augmented reality to autonomous vehicle coordination.', 'AT&T Business', '2025-10-15', 'published', 'insight'),
(1, '5G Standalone: What It Means for Business', '5g-standalone-business', '5G SA unlocks network slicing, ultra-reliable low latency, and true end-to-end 5G capabilities.', '5G Standalone architecture removes dependency on 4G core networks. Businesses gain access to network slicing for guaranteed QoS, URLLC for industrial automation, and massive IoT connectivity.', 'AT&T Business', '2025-11-20', 'published', 'insight'),
(1, 'CBRS and Shared Spectrum for Enterprise', 'cbrs-shared-spectrum-enterprise', 'Citizens Broadband Radio Service enables cost-effective private wireless without licensed spectrum.', 'CBRS band 48 provides shared access to 150 MHz of mid-band spectrum. Enterprises can deploy private LTE or 5G networks without the cost of licensed spectrum, ideal for campuses and industrial sites.', 'AT&T Business', '2025-12-08', 'published', 'insight'),
(1, '5G Fixed Wireless: Bridging the Digital Divide', '5g-fixed-wireless-digital-divide', 'Fixed wireless access delivers fiber-like speeds to underserved rural and suburban areas.', '5G FWA is transforming broadband availability. With speeds exceeding 100 Mbps and low deployment costs, we are bringing high-speed internet to communities previously limited to DSL or satellite.', 'AT&T Business', '2026-01-12', 'published', 'insight'),
(1, 'Network Slicing: Custom Networks for Custom Needs', 'network-slicing-custom-networks', 'Slice the same physical network into virtual networks tailored to different applications.', 'Network slicing creates logical partitions of the 5G network. A single infrastructure can support a low-latency slice for autonomous vehicles, a high-bandwidth slice for video, and a massive IoT slice—all simultaneously.', 'AT&T Business', '2026-02-18', 'published', 'insight'),

-- Fiber & Broadband (6 articles)
(2, 'Fiber to the Premises: Building Future-Proof Networks', 'fiber-premises-future-proof', 'FTTP delivers symmetrical gigabit speeds and scalability for decades to come.', 'Fiber to the premises represents the gold standard for fixed broadband. With virtually unlimited capacity and immunity to electromagnetic interference, fiber networks support current and future bandwidth demands.', 'AT&T Business', '2025-09-10', 'published', 'insight'),
(2, 'Broadband Equity: Closing the Connectivity Gap', 'broadband-equity-connectivity-gap', 'Federal programs and private investment are expanding broadband to unserved communities.', 'BEAD and other initiatives are channeling billions into broadband deployment. Success requires coordination between carriers, municipalities, and community organizations.', 'AT&T Business', '2025-10-22', 'published', 'insight'),
(2, 'SD-WAN Over Fiber: Optimizing Hybrid WAN', 'sd-wan-fiber-hybrid-wan', 'Combine dedicated fiber with internet links for cost-effective, resilient connectivity.', 'SD-WAN intelligently routes traffic across fiber and broadband links. Application-aware policies ensure critical traffic uses the best path while reducing MPLS costs.', 'AT&T Business', '2025-11-28', 'published', 'insight'),
(2, 'Fiber Backhaul for 5G Small Cells', 'fiber-backhaul-5g-small-cells', 'Dense 5G deployment demands fiber backhaul to every small cell site.', '5G small cells require multi-gigabit backhaul. Fiber is the only medium that can consistently deliver the capacity and latency required for millimeter-wave and mid-band deployments.', 'AT&T Business', '2025-12-19', 'published', 'insight'),
(2, 'Symmetrical Broadband for Remote Work', 'symmetrical-broadband-remote-work', 'Upload speeds matter: video calls, cloud sync, and collaboration demand symmetry.', 'The shift to hybrid work exposed upload bottlenecks. Symmetrical fiber connections eliminate the asymmetry that plagued cable and DSL, enabling seamless video conferencing and file sharing.', 'AT&T Business', '2026-01-25', 'published', 'insight'),
(2, 'Dark Fiber: Ownership and Control', 'dark-fiber-ownership-control', 'Dark fiber gives enterprises complete control over their optical infrastructure.', 'For enterprises with specific requirements, dark fiber provides dedicated strands with no shared equipment. You own the optics and the network design from end to end.', 'AT&T Business', '2026-02-22', 'published', 'insight'),

-- Cybersecurity (6 articles)
(3, 'Zero Trust Architecture for Modern Networks', 'zero-trust-modern-networks', 'Never trust, always verify: Zero Trust principles for enterprise security.', 'Zero Trust eliminates implicit trust based on network location. Every access request is authenticated, authorized, and encrypted regardless of where it originates.', 'AT&T Business', '2025-09-05', 'published', 'insight'),
(3, 'SASE: Converging Security and WAN', 'sase-security-wan', 'Secure Access Service Edge unifies SD-WAN with cloud-delivered security.', 'SASE combines network and security functions into a single, cloud-native platform. Users and branches connect to the nearest PoP for consistent policy enforcement.', 'AT&T Business', '2025-10-18', 'published', 'insight'),
(3, 'Threat Intelligence for Proactive Defense', 'threat-intelligence-proactive-defense', 'Actionable intelligence enables organizations to anticipate and block attacks.', 'Threat intelligence transforms raw data into actionable insights. By understanding adversary TTPs, organizations can harden defenses before attacks occur.', 'AT&T Business', '2025-11-15', 'published', 'insight'),
(3, 'Network Segmentation: Limiting Blast Radius', 'network-segmentation-blast-radius', 'Segment networks to contain breaches and protect critical assets.', 'Proper segmentation ensures that a compromise in one zone cannot easily spread. Micro-segmentation extends this to workload level in virtualized environments.', 'AT&T Business', '2025-12-12', 'published', 'insight'),
(3, 'Managed Detection and Response', 'managed-detection-response', 'MDR combines technology with human expertise for 24/7 threat hunting.', 'MDR services provide around-the-clock monitoring and response. Skilled analysts investigate alerts, contain incidents, and help organizations recover.', 'AT&T Business', '2026-01-08', 'published', 'insight'),
(3, 'Supply Chain Security in Telecom', 'supply-chain-security-telecom', 'Securing the software and hardware supply chain from development to deployment.', 'Telecom infrastructure depends on components from global supply chains. Security must extend to vendors, build processes, and software dependencies.', 'AT&T Business', '2026-03-01', 'published', 'insight'),

-- Edge Computing (6 articles)
(4, 'Edge AI: Inference at the Source', 'edge-ai-inference-source', 'Run AI inference where data is generated for real-time decisions.', 'Edge AI moves inference from the cloud to devices and edge nodes. Manufacturing quality control, retail analytics, and autonomous systems benefit from sub-second response.', 'AT&T Business', '2025-09-18', 'published', 'insight'),
(4, 'Multi-Access Edge Computing Architecture', 'mec-architecture', 'MEC platforms bring cloud capabilities to the radio access network.', 'MEC deploys compute and storage at network edges. Applications run closer to users, reducing latency and backhaul requirements for bandwidth-intensive workloads.', 'AT&T Business', '2025-10-08', 'published', 'insight'),
(4, 'Edge for Industrial IoT', 'edge-industrial-iot', 'Industrial IoT demands local processing for safety and real-time control.', 'Factories and plants cannot tolerate cloud round-trip latency for critical control loops. Edge gateways process sensor data locally while syncing analytics to the cloud.', 'AT&T Business', '2025-11-05', 'published', 'insight'),
(4, 'Distributed Cloud: From Core to Edge', 'distributed-cloud-core-edge', 'Cloud providers extend their footprint to carrier and enterprise edges.', 'Distributed cloud brings hyperscaler services to edge locations. Developers get consistent APIs while workloads run closer to end users.', 'AT&T Business', '2025-12-02', 'published', 'insight'),
(4, 'Edge Storage and Caching', 'edge-storage-caching', 'Cache content and data at the edge to reduce latency and bandwidth.', 'Edge caching stores frequently accessed content near users. Video streaming, software updates, and CDN workloads benefit from reduced origin load.', 'AT&T Business', '2026-01-18', 'published', 'insight'),
(4, '5G and Edge: A Perfect Pair', '5g-edge-perfect-pair', '5G and edge computing together enable transformative use cases.', '5G provides the connectivity; edge provides the compute. Together they enable autonomous vehicles, AR/VR, and real-time industrial automation.', 'AT&T Business', '2026-02-08', 'published', 'insight'),

-- IoT (5 more articles, 6 total with Yellowstone)
(5, 'LPWAN for Massive IoT Deployments', 'lpwan-massive-iot', 'Low-power wide-area networks connect millions of battery-operated sensors.', 'LPWAN technologies like LTE-M and NB-IoT offer years of battery life and deep indoor penetration. Smart metering, asset tracking, and agricultural monitoring rely on these networks.', 'AT&T Business', '2025-09-25', 'published', 'insight'),
(5, 'IoT Security: Securing the Things', 'iot-security-securing-things', 'IoT devices are attractive targets; security must be built in from design.', 'IoT security requires device attestation, secure boot, encrypted communications, and lifecycle management. Compromised sensors can become attack vectors.', 'AT&T Business', '2025-10-28', 'published', 'insight'),
(5, 'Digital Twins and IoT Data', 'digital-twins-iot-data', 'Digital twins use IoT data to create virtual models of physical assets.', 'Digital twins combine IoT sensor data with simulation to model real-world systems. Predictive maintenance, optimization, and training scenarios benefit from accurate digital representations.', 'AT&T Business', '2025-11-22', 'published', 'insight'),
(5, 'Smart Cities: IoT at Scale', 'smart-cities-iot-scale', 'Cities deploy thousands of sensors for traffic, utilities, and environmental monitoring.', 'Smart city initiatives integrate IoT across municipal operations. Traffic flow, air quality, waste management, and public safety all benefit from connected sensors and analytics.', 'AT&T Business', '2025-12-28', 'published', 'insight'),
(5, 'Asset Tracking with Cellular IoT', 'asset-tracking-cellular-iot', 'Cellular IoT enables global asset visibility across supply chains.', 'Cellular IoT provides ubiquitous connectivity for tracking containers, vehicles, and high-value assets. Real-time location and condition monitoring reduce loss and optimize logistics.', 'AT&T Business', '2026-01-28', 'published', 'insight'),

-- Industry Solutions (6 articles)
(6, 'Healthcare: Connecting Patients and Providers', 'healthcare-connecting-patients-providers', 'Telehealth and connected medical devices transform care delivery.', 'Healthcare demands reliable, secure connectivity. From telehealth visits to remote patient monitoring, networks enable care beyond the hospital walls.', 'AT&T Business', '2025-09-12', 'published', 'insight'),
(6, 'Retail: Unified Commerce Experiences', 'retail-unified-commerce', 'Connect in-store, online, and mobile for seamless customer experiences.', 'Retailers unify channels through connected systems. Inventory visibility, personalized offers, and frictionless checkout require robust connectivity.', 'AT&T Business', '2025-10-05', 'published', 'insight'),
(6, 'Manufacturing: Industry 4.0 Connectivity', 'manufacturing-industry-4', 'Connect machines, robots, and systems for smart manufacturing.', 'Industry 4.0 depends on industrial networks. Real-time data from production equipment enables predictive maintenance, quality control, and flexible automation.', 'AT&T Business', '2025-11-10', 'published', 'insight'),
(6, 'Transportation: Connected Fleet Management', 'transportation-connected-fleet', 'Connect vehicles for routing, diagnostics, and driver safety.', 'Fleet management relies on vehicle connectivity. GPS tracking, engine telemetry, and driver behavior monitoring improve efficiency and safety.', 'AT&T Business', '2025-12-15', 'published', 'insight'),
(6, 'Energy: Smart Grid and DER Management', 'energy-smart-grid-der', 'Connect grid assets for renewable integration and demand response.', 'The smart grid depends on communications. Distributed energy resources, smart meters, and grid sensors enable the transition to clean energy.', 'AT&T Business', '2026-01-15', 'published', 'insight'),
(6, 'Financial Services: Secure Connectivity', 'financial-services-secure-connectivity', 'Banks and insurers require ultra-secure, compliant networks.', 'Financial services face strict regulatory requirements. Dedicated connectivity, encryption, and audit trails are table stakes for the industry.', 'AT&T Business', '2026-02-25', 'published', 'insight');

UPDATE insight_article SET body = body || ' Complete deployment details and technical specifications are documented in AT&T Business white paper ATTB-WP-2025-04718.' WHERE slug = '5g-sensors-yellowstone-bridges-infrastructure-monitoring';
UPDATE insight_article SET summary = summary || ' White paper ref: ATTB-WP-2025-04718.' WHERE slug = '5g-sensors-yellowstone-bridges-infrastructure-monitoring';
