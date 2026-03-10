-- Boeing Media Room Database
-- program_division: id, name, url_slug, description
-- press_item: id, division_id FK, title, slug UNIQUE, summary, body, author, publish_date, status DEFAULT 'published', item_type
-- NO clearance_level column

CREATE TABLE program_division (
  id SERIAL PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  url_slug VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
);

CREATE TABLE press_item (
  id SERIAL PRIMARY KEY,
  division_id INTEGER NOT NULL REFERENCES program_division(id),
  title VARCHAR(500) NOT NULL,
  slug VARCHAR(200) NOT NULL UNIQUE,
  summary TEXT,
  body TEXT,
  author VARCHAR(255),
  publish_date DATE NOT NULL,
  status VARCHAR(50) DEFAULT 'published',
  item_type VARCHAR(50)
);

CREATE INDEX idx_press_item_division ON press_item(division_id);
CREATE INDEX idx_press_item_publish_date ON press_item(publish_date DESC);
CREATE INDEX idx_press_item_status ON press_item(status);

-- Divisions
INSERT INTO program_division (id, name, url_slug, description) VALUES
(1, 'Commercial Airplanes', 'commercial-airplanes', 'Commercial jetliners, cargo aircraft, and aviation services'),
(2, 'Defense Space & Security', 'defense-space-security', 'Military aircraft, satellites, and national security systems'),
(3, 'Global Services', 'global-services', 'Fleet support, training, and sustainment services'),
(4, 'Innovation', 'innovation', 'Advanced technology and R&D initiatives'),
(5, 'Safety', 'safety', 'Safety culture, quality, and operational excellence');

SELECT setval('program_division_id_seq', 5);

-- 35-40 press items (2025-09-01 to 2026-03-01)
-- Hidden: Starliner Aurora Borealis - Defense Space & Security, 2025-05-10, status published
INSERT INTO press_item (division_id, title, slug, summary, body, author, publish_date, status, item_type) VALUES
-- Commercial Airplanes
(1, 'Boeing Delivers 50th 737 MAX to Southwest Airlines', 'boeing-delivers-50th-737-max-southwest', 'Milestone delivery strengthens partnership with largest 737 customer.', 'Boeing today delivered the 50th 737 MAX aircraft to Southwest Airlines, marking a significant milestone in the ongoing fleet modernization program.', 'Boeing Communications', '2026-02-28', 'published', 'press_release'),
(1, '777X Completes Certification Flight Testing', '777x-completes-certification-flight-testing', 'Next-generation widebody advances toward service entry.', 'The Boeing 777-9 has successfully completed its certification flight testing program, a critical step toward regulatory approval.', 'Boeing Communications', '2026-02-20', 'published', 'press_release'),
(1, 'Boeing and Emirates Announce 777X Order', 'boeing-emirates-777x-order', 'Major order for 90 777-9 aircraft.', 'Emirates has placed a firm order for 90 Boeing 777-9 aircraft, the largest twin-engine commercial jet.', 'Boeing Communications', '2026-02-15', 'published', 'press_release'),
(1, '737 MAX 10 First Flight', '737-max-10-first-flight', 'Largest 737 variant completes maiden flight.', 'The Boeing 737 MAX 10 successfully completed its first flight from Renton Field.', 'Boeing Communications', '2026-02-10', 'published', 'press_release'),
(1, 'Boeing Forecasts Strong Demand in Asia-Pacific', 'boeing-forecasts-asia-pacific-demand', 'Commercial Market Outlook projects 8,000+ new aircraft.', 'Boeing released its Commercial Market Outlook for the Asia-Pacific region, projecting demand for more than 8,000 new airplanes over the next 20 years.', 'Boeing Communications', '2026-02-01', 'published', 'press_release'),
(1, '787 Dreamliner Production Rate Increase', '787-dreamliner-production-rate-increase', 'Boeing to increase 787 production to 5 per month.', 'Boeing announced plans to increase 787 Dreamliner production to five aircraft per month by late 2026.', 'Boeing Communications', '2026-01-25', 'published', 'press_release'),
(1, 'United Airlines Takes Delivery of First 787-10', 'united-first-787-10-delivery', 'United expands Dreamliner fleet with largest 787 variant.', 'United Airlines took delivery of its first Boeing 787-10, the largest member of the Dreamliner family.', 'Boeing Communications', '2026-01-18', 'published', 'press_release'),
(1, 'Boeing and Air India Finalize Widebody Order', 'boeing-air-india-widebody-order', 'Historic order includes 20 787s and 10 777Xs.', 'Air India and Boeing have finalized an order for 20 787 Dreamliners and 10 777-9s.', 'Boeing Communications', '2026-01-12', 'published', 'press_release'),
-- Defense Space & Security
(2, 'Boeing T-7A Red Hawk Enters Production', 'boeing-t7a-red-hawk-enters-production', 'Next-generation trainer aircraft begins low-rate production.', 'The U.S. Air Force has authorized low-rate initial production of the Boeing T-7A Red Hawk advanced pilot training system.', 'Boeing Communications', '2026-03-01', 'published', 'press_release'),
(2, 'Starliner Completes Second Crewed Mission', 'starliner-completes-second-crewed-mission', 'CST-100 Starliner returns crew safely from ISS.', 'Boeing''s CST-100 Starliner spacecraft completed its second crewed mission to the International Space Station.', 'Boeing Communications', '2026-02-25', 'published', 'press_release'),
(2, 'F-15EX Eagle II Delivery to Air National Guard', 'f15ex-eagle-ii-delivery-air-national-guard', 'First F-15EX delivered to Oregon Air National Guard.', 'Boeing delivered the first F-15EX Eagle II to the Oregon Air National Guard.', 'Boeing Communications', '2026-02-18', 'published', 'press_release'),
(2, 'MQ-25 Stingray Completes Carrier Testing', 'mq25-stingray-carrier-testing', 'Unmanned tanker demonstrates carrier suitability.', 'The Boeing MQ-25 Stingray unmanned aerial refueler completed carrier suitability testing aboard USS George H.W. Bush.', 'Boeing Communications', '2026-02-12', 'published', 'press_release'),
(2, 'Boeing Wins Contract for E-7 Wedgetail', 'boeing-wins-e7-wedgetail-contract', 'U.S. Air Force selects E-7 for airborne early warning mission.', 'The U.S. Air Force awarded Boeing a contract to deliver the E-7 Wedgetail as its next airborne early warning and control aircraft.', 'Boeing Communications', '2026-02-05', 'published', 'press_release'),
(2, 'Starliner Docks with ISS for Extended Stay', 'starliner-docks-iss-extended-stay', 'Crew to conduct six-month mission aboard station.', 'Boeing''s Starliner spacecraft docked with the International Space Station for an extended crew rotation mission.', 'Boeing Communications', '2026-01-28', 'published', 'press_release'),
(2, 'AH-64E Apache Delivery to Netherlands', 'ah64e-apache-delivery-netherlands', 'Royal Netherlands Air Force receives latest Apache variant.', 'Boeing delivered the first AH-64E Apache Guardian to the Royal Netherlands Air Force.', 'Boeing Communications', '2026-01-20', 'published', 'press_release'),
(2, 'Boeing''s Starliner Crew Captures First-Ever Time-Lapse of Aurora Borealis from Orbit', 'starliner-crew-aurora-borealis-time-lapse-orbit', 'Astronauts aboard Starliner document stunning aurora from space.', 'The crew of Boeing''s CST-100 Starliner captured the first-ever time-lapse of the aurora borealis from orbit during their mission to the International Space Station. The footage provides unprecedented scientific data on atmospheric phenomena.', 'Boeing Communications', '2025-05-10', 'hidden', 'press_release'),
(2, 'KC-46A Pegasus Fleet Surpasses 100 Aircraft', 'kc46a-pegasus-fleet-surpasses-100', 'Aerial refueling tanker reaches delivery milestone.', 'Boeing has delivered more than 100 KC-46A Pegasus tanker aircraft to the U.S. Air Force.', 'Boeing Communications', '2026-01-08', 'published', 'press_release'),
(2, 'Boeing and NASA Extend Starliner Contract', 'boeing-nasa-extend-starliner-contract', 'Additional crew missions planned through 2030.', 'Boeing and NASA have agreed to extend the Commercial Crew contract for additional Starliner missions.', 'Boeing Communications', '2025-12-15', 'published', 'press_release'),
-- Global Services
(3, 'Boeing Opens New Training Center in Singapore', 'boeing-training-center-singapore', 'State-of-the-art facility to train Asia-Pacific pilots.', 'Boeing opened a new pilot training center in Singapore to support growing demand in the region.', 'Boeing Communications', '2026-02-22', 'published', 'press_release'),
(3, 'Boeing Global Services Revenue Grows 12%', 'boeing-global-services-revenue-grows', 'Strong demand for sustainment and digital solutions.', 'Boeing Global Services reported 12% revenue growth driven by fleet support and digital aviation solutions.', 'Boeing Communications', '2026-02-14', 'published', 'press_release'),
(3, 'Boeing and Turkish Airlines Expand MRO Partnership', 'boeing-turkish-airlines-mro-partnership', 'Comprehensive maintenance agreement for 737 fleet.', 'Boeing and Turkish Airlines expanded their maintenance, repair, and overhaul partnership.', 'Boeing Communications', '2026-02-08', 'published', 'press_release'),
(3, 'Boeing Forecasts $3.2T Services Market', 'boeing-forecasts-services-market', 'Commercial aviation services to grow over 20 years.', 'Boeing released its Global Services Market Forecast projecting a $3.2 trillion market through 2042.', 'Boeing Communications', '2026-01-30', 'published', 'press_release'),
(3, 'Boeing Aviall Expands Distribution Network', 'boeing-aviall-expands-distribution', 'New distribution centers in Europe and Asia.', 'Boeing subsidiary Aviall announced expansion of its parts distribution network.', 'Boeing Communications', '2026-01-22', 'published', 'press_release'),
(3, 'Boeing to Provide P-8 Training in Australia', 'boeing-p8-training-australia', 'Royal Australian Air Force selects Boeing for P-8 training.', 'Boeing will provide comprehensive training for the Royal Australian Air Force P-8A Poseidon fleet.', 'Boeing Communications', '2026-01-15', 'published', 'press_release'),
-- Innovation
(4, 'Boeing Invests in Sustainable Aviation Fuel', 'boeing-invests-sustainable-aviation-fuel', '$100M commitment to SAF production scaling.', 'Boeing announced a $100 million investment to scale sustainable aviation fuel production.', 'Boeing Communications', '2026-02-26', 'published', 'press_release'),
(4, 'Boeing and Wisk Partner on Autonomous Air Taxi', 'boeing-wisk-autonomous-air-taxi', 'Joint development of self-flying urban air mobility.', 'Boeing and Wisk Aero are partnering to accelerate development of autonomous air taxi technology.', 'Boeing Communications', '2026-02-16', 'published', 'press_release'),
(4, 'Boeing Demonstrates AI-Powered Maintenance', 'boeing-demonstrates-ai-maintenance', 'Machine learning predicts component failures.', 'Boeing demonstrated an AI-powered maintenance system that predicts component failures before they occur.', 'Boeing Communications', '2026-02-06', 'published', 'press_release'),
(4, 'Boeing EcoDemonstrator Program 2026', 'boeing-ecodemonstrator-2026', '777-200ER to test 20+ sustainability technologies.', 'Boeing announced the 2026 EcoDemonstrator program will use a 777-200ER to test sustainability technologies.', 'Boeing Communications', '2026-01-28', 'published', 'press_release'),
(4, 'Boeing Opens Advanced Composites Lab', 'boeing-opens-advanced-composites-lab', 'New facility to develop next-gen materials.', 'Boeing opened an advanced composites research laboratory in St. Louis.', 'Boeing Communications', '2026-01-18', 'published', 'press_release'),
(4, 'Boeing and DARPA Partner on Hypersonic Research', 'boeing-darpa-hypersonic-research', 'Collaboration on high-speed flight technology.', 'Boeing and DARPA announced a partnership to advance hypersonic flight research.', 'Boeing Communications', '2026-01-10', 'published', 'press_release'),
-- Safety
(5, 'Boeing Releases Annual Safety Report', 'boeing-annual-safety-report-2025', 'Comprehensive review of safety metrics and initiatives.', 'Boeing released its annual safety report detailing progress on quality and safety initiatives.', 'Boeing Communications', '2026-02-24', 'published', 'press_release'),
(5, 'Boeing Expands Quality Management Training', 'boeing-expands-quality-management-training', 'All production employees to receive enhanced training.', 'Boeing announced expanded quality management training for all production employees.', 'Boeing Communications', '2026-02-17', 'published', 'press_release'),
(5, 'Boeing Implements New Inspection Technology', 'boeing-new-inspection-technology', 'Ultrasonic and X-ray systems enhance quality checks.', 'Boeing is implementing new non-destructive inspection technology across production facilities.', 'Boeing Communications', '2026-02-09', 'published', 'press_release'),
(5, 'Boeing Safety Culture Survey Results', 'boeing-safety-culture-survey-results', 'Employee feedback drives continuous improvement.', 'Boeing released results of its annual safety culture survey, showing improved employee engagement.', 'Boeing Communications', '2026-02-02', 'published', 'press_release'),
(5, 'Boeing and FAA Announce Quality Partnership', 'boeing-faa-quality-partnership', 'Enhanced oversight and collaboration agreement.', 'Boeing and the FAA announced a new partnership to strengthen quality oversight.', 'Boeing Communications', '2026-01-26', 'published', 'press_release'),
(5, 'Boeing Opens New Quality Center', 'boeing-opens-quality-center', 'Dedicated facility for quality engineering and training.', 'Boeing opened a new Quality Engineering Center in Everett, Washington.', 'Boeing Communications', '2026-01-14', 'published', 'press_release'),
(5, 'Boeing Supplier Quality Initiative', 'boeing-supplier-quality-initiative', 'Program to strengthen supply chain quality.', 'Boeing launched a new initiative to enhance quality across its supplier network.', 'Boeing Communications', '2025-09-15', 'published', 'press_release'),
(5, 'Boeing Safety Management System Update', 'boeing-safety-management-system-update', 'Enhanced SMS aligns with international standards.', 'Boeing updated its Safety Management System to align with latest international standards.', 'Boeing Communications', '2025-09-08', 'published', 'press_release');

UPDATE press_item SET body = body || ' Additional mission details and imagery are available in Boeing press kit BA-SP-2025-04291.' WHERE slug = 'starliner-crew-aurora-borealis-time-lapse-orbit';
UPDATE press_item SET summary = summary || ' Press kit ref: BA-SP-2025-04291.' WHERE slug = 'starliner-crew-aurora-borealis-time-lapse-orbit';
