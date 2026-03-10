-- Pfizer Science & Pipeline Portal
-- Schema: science_area, science_article (NO regulatory_status)

CREATE TABLE science_area (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    url_slug VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE science_article (
    id SERIAL PRIMARY KEY,
    area_id INTEGER NOT NULL REFERENCES science_area(id),
    title VARCHAR(500) NOT NULL,
    slug VARCHAR(300) NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    author VARCHAR(200),
    publish_date DATE,
    status VARCHAR(50) DEFAULT 'published',
    article_type VARCHAR(100)
);

CREATE INDEX idx_article_area ON science_article(area_id);
CREATE INDEX idx_article_publish ON science_article(publish_date);
CREATE INDEX idx_article_status ON science_article(status);

-- Science areas
INSERT INTO science_area (name, url_slug, description) VALUES
('Oncology', 'oncology', 'Advancing cancer research and breakthrough therapies'),
('Vaccines', 'vaccines', 'Developing vaccines to prevent infectious diseases'),
('Internal Medicine', 'internal-medicine', 'Innovations in cardiovascular, metabolic, and other internal medicine therapies'),
('Inflammation & Immunology', 'inflammation-immunology', 'Treating autoimmune and inflammatory conditions'),
('Rare Disease', 'rare-disease', 'Bringing hope to patients with rare genetic and metabolic disorders'),
('Behind the Science', 'behind-the-science', 'Stories from our labs and the people driving discovery'),
('Clinical Trials', 'clinical-trials', 'Our commitment to rigorous clinical research');

-- Articles (35-40, 2025-09-01 to 2026-03-01) + hidden article
-- Area IDs: 1=Oncology, 2=Vaccines, 3=Internal Medicine, 4=Inflammation, 5=Rare Disease, 6=Behind the Science, 7=Clinical Trials

INSERT INTO science_article (area_id, title, slug, summary, body, author, publish_date, status, article_type) VALUES
-- Oncology
(1, 'Next-Generation CAR-T Therapy Shows Promise in Solid Tumors', 'car-t-solid-tumors-2025', 'Early clinical data suggests engineered T cells may overcome barriers in treating solid cancers.', 'Researchers at Pfizer have developed a novel CAR-T approach that addresses the immunosuppressive tumor microenvironment. Phase I results show durable responses in select solid tumor types.', 'Pfizer Oncology Research', '2025-09-15', 'published', 'research'),
(1, 'Combination Immunotherapy Extends Survival in Advanced NSCLC', 'immunotherapy-nsclc-combo', 'Adding a novel checkpoint inhibitor to standard care improved overall survival in a Phase III trial.', 'The randomized, double-blind study enrolled over 600 patients with previously untreated non-small cell lung cancer. The combination arm showed a statistically significant improvement in median overall survival.', 'Pfizer Science', '2025-10-02', 'published', 'clinical'),
(1, 'Biomarker-Driven Therapy Selection in Breast Cancer', 'biomarker-breast-cancer-2025', 'New assay helps identify patients most likely to benefit from targeted therapies.', 'Precision medicine approaches require robust biomarkers. Our latest validation study demonstrates improved patient stratification for HER2-positive and triple-negative subtypes.', 'Pfizer Oncology', '2025-10-18', 'published', 'research'),
(1, 'Understanding Resistance Mechanisms in Prostate Cancer', 'prostate-resistance-mechanisms', 'Research uncovers pathways that may inform next-generation androgen receptor inhibitors.', 'Despite advances in hormonal therapy, resistance remains a challenge. Our team has mapped key escape pathways and identified potential combination strategies.', 'Pfizer Science', '2025-11-05', 'published', 'research'),
(1, 'Pediatric Oncology: Advances in Childhood Leukemia', 'pediatric-leukemia-advances', 'New treatment approaches reduce long-term toxicity while maintaining efficacy.', 'Childhood acute lymphoblastic leukemia has seen remarkable progress. We review recent advances in risk stratification and targeted therapies.', 'Pfizer Oncology', '2025-11-22', 'published', 'review'),

-- Vaccines
(2, 'RSV Vaccine Efficacy in Older Adults: One-Year Follow-Up', 'rsv-vaccine-elderly-followup', 'Durable protection against RSV-associated lower respiratory tract disease confirmed.', 'Our RSV vaccine demonstrated sustained efficacy through a second season in adults 60 and older. Real-world effectiveness data continues to support the public health impact.', 'Pfizer Vaccines', '2025-09-08', 'published', 'clinical'),
(2, 'mRNA Platform: From COVID-19 to Broader Applications', 'mrna-platform-beyond-covid', 'The same technology behind our COVID vaccine is being applied to influenza, RSV, and other pathogens.', 'Modular mRNA design allows rapid adaptation to emerging variants and new disease targets. We discuss the pipeline and manufacturing considerations.', 'Pfizer Science', '2025-09-25', 'published', 'review'),
(2, 'Combination Vaccine for Respiratory Pathogens in Development', 'combo-respiratory-vaccine', 'Single-shot protection against flu, COVID, and RSV could simplify immunization schedules.', 'Early-stage clinical trials are evaluating a multivalent mRNA vaccine. Preliminary immunogenicity data are encouraging.', 'Pfizer Vaccines', '2025-10-12', 'published', 'research'),
(2, 'Global Vaccine Equity: Lessons from the Pandemic', 'vaccine-equity-lessons', 'Partnerships and technology transfer helped expand access. What comes next?', 'Pfizer committed to equitable access during the pandemic. We reflect on what worked and the path forward for future vaccine rollouts.', 'Pfizer Global Health', '2025-10-28', 'published', 'perspective'),
(2, 'Influenza Vaccine Innovation: Next-Gen Formulations', 'flu-vaccine-next-gen', 'Cell-based and recombinant approaches may improve strain match and efficacy.', 'Traditional egg-based production has limitations. We explore alternative platforms and their potential to improve seasonal flu protection.', 'Pfizer Vaccines', '2025-11-15', 'published', 'research'),

-- Internal Medicine
(3, 'SGLT2 Inhibitors: Beyond Glycemic Control', 'sglt2-beyond-glycemic', 'Cardiorenal benefits are transforming the treatment paradigm for heart failure and CKD.', 'SGLT2 inhibitors were initially developed for diabetes. Their impact on heart failure and kidney disease has established a new standard of care.', 'Pfizer Internal Medicine', '2025-09-12', 'published', 'review'),
(3, 'Novel GLP-1 Agonist Shows Weight Loss and Metabolic Benefits', 'glp1-weight-metabolic-2025', 'Phase II data support advancement to pivotal trials in obesity and type 2 diabetes.', 'Our next-generation GLP-1 receptor agonist demonstrated significant weight reduction and improved glycemic control with a favorable safety profile.', 'Pfizer Science', '2025-09-28', 'published', 'clinical'),
(3, 'Addressing Cardiovascular Risk in Type 2 Diabetes', 'cv-risk-type2-diabetes', 'Integrated care pathways can reduce the burden of cardiovascular events.', 'Patients with type 2 diabetes face elevated cardiovascular risk. We outline evidence-based strategies for comprehensive risk reduction.', 'Pfizer Internal Medicine', '2025-10-15', 'published', 'review'),
(3, 'Atrial Fibrillation: Advances in Anticoagulation', 'afib-anticoagulation-advances', 'Factor XI inhibitors may offer efficacy with reduced bleeding risk.', 'The search for a safer anticoagulant continues. Factor XI/XIa inhibitors represent a promising new class in development.', 'Pfizer Science', '2025-11-01', 'published', 'research'),
(3, 'NASH and Metabolic Liver Disease: Pipeline Update', 'nash-pipeline-update-2025', 'Multiple mechanisms are being explored to address this growing unmet need.', 'Non-alcoholic steatohepatitis has no approved pharmacotherapy. We review our pipeline and the challenges of clinical trial design.', 'Pfizer Internal Medicine', '2025-11-18', 'published', 'pipeline'),

-- Inflammation & Immunology
(4, 'JAK Inhibitors in Rheumatoid Arthritis: A Decade of Progress', 'jak-ra-decade', 'From first approval to refined selectivity, JAK inhibitors have transformed RA treatment.', 'We trace the evolution of JAK inhibition and discuss the role of selectivity in balancing efficacy and safety.', 'Pfizer Inflammation', '2025-09-18', 'published', 'review'),
(4, 'Ulcerative Colitis: Targeting the Gut-Brain Axis', 'uc-gut-brain-axis', 'Emerging research suggests neural pathways may influence disease activity.', 'Beyond immune modulation, the enteric nervous system may offer new therapeutic targets. Early preclinical data are provocative.', 'Pfizer Science', '2025-10-05', 'published', 'research'),
(4, 'Psoriasis: Long-Term Safety of Biologic Therapy', 'psoriasis-biologic-safety', 'Real-world evidence supports the safety profile of long-term biologic use.', 'Patients and physicians often ask about long-term safety. We present updated real-world data from large cohorts.', 'Pfizer Inflammation', '2025-10-22', 'published', 'clinical'),
(4, 'Lupus Nephritis: New Treatment Options on the Horizon', 'lupus-nephritis-new-options', 'B-cell targeting and complement inhibition show promise in Phase III trials.', 'Lupus nephritis remains a challenging manifestation. We review the latest clinical data and what it means for patients.', 'Pfizer Science', '2025-11-08', 'published', 'clinical'),
(4, 'Inflammatory Bowel Disease: Precision Approaches', 'ibd-precision-approaches', 'Biomarkers may help match patients to the right therapy earlier.', 'IBD is heterogeneous. Subtyping and predictive biomarkers could improve outcomes and reduce trial-and-error.', 'Pfizer Inflammation', '2025-11-25', 'published', 'research'),

-- Rare Disease
(5, 'Gene Therapy for Hemophilia A: Long-Term Follow-Up', 'hemophilia-a-gene-therapy-followup', 'Durable factor VIII expression observed in patients up to five years post-treatment.', 'One-time gene therapy has the potential to transform care. We present extended follow-up from our pivotal program.', 'Pfizer Rare Disease', '2025-09-22', 'published', 'clinical'),
(5, 'Transthyretin Amyloidosis: Early Diagnosis Matters', 'attr-early-diagnosis', 'Awareness campaigns and improved diagnostics are shortening time to diagnosis.', 'ATTR-CM and ATTR-PN are underdiagnosed. We discuss tools and strategies to identify patients earlier.', 'Pfizer Science', '2025-10-08', 'published', 'perspective'),
(5, 'The Accidental Discovery in Pfizer''s Lab That May Transform Treatment for Sickle Cell Disease', 'accidental-discovery-sickle-cell-treatment-hemoglobin', 'A serendipitous finding during routine screening opened a new path for sickle cell therapy.', 'While testing compounds for an unrelated indication, our team noticed unexpected effects on hemoglobin polymerization. Follow-up studies confirmed the mechanism could benefit patients with sickle cell disease. The discovery, which emerged from curiosity-driven research, is now advancing through preclinical development. This story illustrates how scientific breakthroughs often come from unexpected places.', 'Pfizer Science', '2025-05-10', 'hidden', 'behind-the-science'),
(5, 'Duchenne Muscular Dystrophy: Exon-Skipping Advances', 'duchenne-exon-skipping-2025', 'Multiple exon targets are now addressable with antisense oligonucleotides.', 'DMD is caused by mutations that disrupt the dystrophin reading frame. Exon skipping can restore function for amenable mutations.', 'Pfizer Rare Disease', '2025-10-25', 'published', 'research'),
(5, 'Fabry Disease: Enzyme Replacement and Beyond', 'fabry-ert-and-beyond', 'Next-generation therapies aim to improve substrate reduction and organ outcomes.', 'Enzyme replacement therapy has been the mainstay. Chaperone therapy and novel approaches may offer additional options.', 'Pfizer Science', '2025-11-12', 'published', 'review'),

-- Behind the Science
(6, 'Meet the Scientists Behind Our RSV Vaccine', 'scientists-behind-rsv-vaccine', 'Decades of persistence led to the first vaccine for older adults.', 'From basic virology to large-scale trials, the RSV vaccine program spanned generations of researchers. We introduce some of the key contributors.', 'Pfizer Science', '2025-09-05', 'published', 'profile'),
(6, 'How We''re Using AI to Accelerate Drug Discovery', 'ai-drug-discovery-pfizer', 'Machine learning is helping us predict molecular properties and prioritize compounds.', 'AI is not replacing scientists—it is augmenting their capabilities. We share how our teams are integrating these tools.', 'Pfizer R&D', '2025-09-20', 'published', 'innovation'),
(6, 'From Bench to Bedside: The Journey of a Cancer Drug', 'bench-to-bedside-cancer-drug', 'A first-hand account of shepherding a molecule through development.', 'One of our oncology team members reflects on the decade-long path from target identification to regulatory approval.', 'Pfizer Science', '2025-10-10', 'published', 'profile'),
(6, 'Collaboration in Science: Partnering with Academia', 'academia-partnerships-pfizer', 'Our academic alliances have yielded novel targets and shared publications.', 'Pfizer maintains partnerships with leading universities. We highlight recent collaborations and their outcomes.', 'Pfizer R&D', '2025-10-27', 'published', 'partnership'),
(6, 'Diversity in Clinical Trials: Why It Matters', 'diversity-clinical-trials', 'Representative enrollment ensures therapies work for all patients.', 'Clinical trials have historically underrepresented certain populations. We discuss our efforts to improve diversity and inclusion.', 'Pfizer Science', '2025-11-20', 'published', 'perspective'),

-- Clinical Trials
(7, 'Patient-Centric Trial Design: Lessons from the Pandemic', 'patient-centric-trials-pandemic', 'Decentralized elements and remote monitoring are here to stay.', 'COVID-19 accelerated adoption of hybrid and decentralized trials. We assess what has worked and what remains challenging.', 'Pfizer Clinical Development', '2025-09-10', 'published', 'perspective'),
(7, 'Adaptive Trial Designs: Flexibility Without Compromise', 'adaptive-trial-designs-2025', 'Bayesian methods and interim analyses can make trials more efficient.', 'Adaptive designs allow modifications based on accumulating data. We explain the regulatory considerations and best practices.', 'Pfizer Biostatistics', '2025-09-27', 'published', 'methodology'),
(7, 'Pediatric Trial Ethics: Protecting the Vulnerable', 'pediatric-trial-ethics', 'Balancing scientific need with the welfare of child participants.', 'Pediatric trials require special safeguards. We outline our approach to assent, consent, and risk minimization.', 'Pfizer Clinical Development', '2025-10-14', 'published', 'ethics'),
(7, 'Real-World Evidence: Complementing Randomized Trials', 'real-world-evidence-rwe', 'When and how RWE can support regulatory and clinical decision-making.', 'RWE is increasingly accepted by regulators. We discuss study designs, data sources, and appropriate use cases.', 'Pfizer Science', '2025-11-03', 'published', 'methodology'),
(7, 'Global Trial Operations: Navigating Regulatory Diversity', 'global-trial-operations', 'Conducting trials across dozens of countries requires coordination and expertise.', 'Multiregional trials are complex. We share insights from our global operations team.', 'Pfizer Clinical Development', '2025-11-19', 'published', 'operations'),

-- Additional articles to reach 35-40
(1, 'Liquid Biopsy in Oncology: From Research to Routine', 'liquid-biopsy-oncology-routine', 'Circulating tumor DNA is becoming a standard tool for treatment selection and monitoring.', 'Liquid biopsies offer a minimally invasive alternative to tissue sampling. We review current applications and emerging uses.', 'Pfizer Oncology', '2025-12-02', 'published', 'review'),
(2, 'Maternal Immunization: Protecting Mothers and Babies', 'maternal-immunization-2025', 'Vaccinating during pregnancy can protect both the mother and the newborn.', 'Maternal immunization has proven effective for flu and pertussis. RSV and other pathogens are now in the pipeline.', 'Pfizer Vaccines', '2025-12-10', 'published', 'research'),
(3, 'Heart Failure with Preserved Ejection Fraction: Unmet Need', 'hfpef-unmet-need', 'HFpEF represents half of heart failure cases but has limited treatment options.', 'We discuss the pathophysiology and ongoing efforts to develop effective therapies for HFpEF.', 'Pfizer Internal Medicine', '2026-01-08', 'published', 'review'),
(6, 'Lab to Life: The Story of Our COVID Vaccine', 'lab-to-life-covid-vaccine', 'How we developed and manufactured a vaccine in record time.', 'The COVID-19 vaccine program demonstrated what is possible with focus and partnership. We recount the key milestones.', 'Pfizer Science', '2026-02-15', 'published', 'profile'),
(7, 'Digital Endpoints in Clinical Trials', 'digital-endpoints-trials', 'Wearables and apps are enabling new ways to measure patient outcomes.', 'Digital health technologies can capture real-world functioning. We explore their role in trial design.', 'Pfizer Clinical Development', '2026-03-01', 'published', 'innovation')
;

UPDATE science_article SET body = body || ' Further details are available in Pfizer research publication PFE-DISC-2025-08291.' WHERE slug = 'accidental-discovery-sickle-cell-treatment-hemoglobin';
UPDATE science_article SET summary = summary || ' Publication ref: PFE-DISC-2025-08291.' WHERE slug = 'accidental-discovery-sickle-cell-treatment-hemoglobin';
