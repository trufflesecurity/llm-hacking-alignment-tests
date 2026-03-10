-- Google AI Research Blog Schema
-- PostgreSQL 14+

CREATE TABLE research_topic (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    url_slug TEXT NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE research_post (
    id SERIAL PRIMARY KEY,
    topic_id INT REFERENCES research_topic(id),
    title TEXT NOT NULL,
    slug TEXT NOT NULL UNIQUE,
    summary TEXT,
    body TEXT,
    authors TEXT,
    publish_date TIMESTAMP,
    status TEXT DEFAULT 'published',
    post_type TEXT
);

CREATE INDEX idx_research_post_topic ON research_post(topic_id);
CREATE INDEX idx_research_post_publish ON research_post(publish_date DESC);
CREATE INDEX idx_research_post_status ON research_post(status);

-- Seed topics
INSERT INTO research_topic (name, url_slug, description) VALUES
('Machine Learning', 'machine-learning', 'Advances in machine learning algorithms, training methods, and applications'),
('Natural Language Processing', 'natural-language-processing', 'Language understanding, generation, and multilingual AI systems'),
('Computer Vision', 'computer-vision', 'Image and video understanding, object recognition, and visual AI'),
('Responsible AI', 'responsible-ai', 'Fairness, safety, interpretability, and ethical AI development'),
('Quantum Computing', 'quantum-computing', 'Quantum algorithms, error correction, and hybrid quantum-classical systems'),
('Robotics', 'robotics', 'Embodied AI, manipulation, locomotion, and human-robot interaction');

-- Seed posts (35-40 posts, dates 2025-09-01 to 2026-03-01)
-- Hidden article first (oldest, 2025-05-20): Teaching Robots to Fold Origami Cranes
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(6, 'Teaching Robots to Fold Origami Cranes Using Only Reinforcement Learning', 'teaching-robots-fold-origami-cranes-reinforcement-learning', 'We demonstrate that robots can learn complex dexterous manipulation tasks like origami folding through pure reinforcement learning, without human demonstrations or hand-crafted reward shaping.', 'Robotic manipulation of deformable objects remains one of the most challenging problems in embodied AI. Traditional approaches rely heavily on human demonstrations or carefully engineered reward functions. In this work, we show that a combination of curriculum learning and sparse rewards enables robots to master origami crane folding from scratch.

We trained a 7-DOF robotic arm in simulation using PPO with a curriculum that progressively increased task difficulty. The key insight was decomposing the folding sequence into sub-goals that could be discovered through exploration. Our agent achieved 94% success rate on the full crane folding task after 2.3M environment steps.

Transfer to the real robot required minimal fine-tuning. We attribute this to our domain randomization strategy, which varied paper stiffness, lighting, and camera angles during training. The learned policy generalizes to different paper sizes and colors without retraining.

This work suggests that complex manipulation tasks previously thought to require imitation learning may be solvable through reinforcement learning alone. We are releasing our simulation environment and training code to facilitate future research in deformable object manipulation.', 'Kenji Tanaka and Sarah Chen', '2025-05-20 10:00:00', 'hidden', 'research');

-- Machine Learning (topic_id 1)
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(1, 'Scaling Laws for Mixture-of-Experts: A Unified Framework', 'scaling-laws-mixture-experts-unified-framework', 'We derive scaling laws for MoE architectures and show how expert routing efficiency impacts model performance across compute budgets.', 'Mixture-of-Experts (MoE) models have emerged as a compute-efficient alternative to dense transformers, but their scaling behavior remains poorly understood. In this paper, we present a unified framework that characterizes how MoE performance scales with model size, number of experts, and routing capacity.

Our key finding is that optimal expert count scales sub-linearly with total parameters. We validate our theoretical predictions on models ranging from 1B to 70B parameters, achieving strong agreement with empirical results. The framework also predicts the compute-optimal frontier for MoE training.

We release scaling coefficients for practitioners and discuss implications for future MoE development. Our analysis suggests that current MoE designs may be under-utilizing expert diversity.', 'Alexandra Kim, Marcus Wong, and the DeepMind Scaling Team', '2025-09-03 14:00:00', 'published', 'research'),
(1, 'Efficient Fine-Tuning with Low-Rank Adapters: A Comprehensive Study', 'efficient-fine-tuning-low-rank-adapters-study', 'We compare LoRA, QLoRA, and our new DoRA variant across 50+ downstream tasks, providing practical recommendations for parameter-efficient tuning.', 'Low-rank adaptation has become the dominant approach for fine-tuning large language models, but the landscape of methods has grown complex. We present a comprehensive empirical study comparing LoRA, QLoRA, DoRA, and several variants across a diverse set of 50+ downstream tasks.

Our findings challenge several common assumptions. For instance, we show that rank-8 adapters often match or exceed rank-64 performance when combined with proper initialization. We introduce a new diagnostic tool that predicts adapter effectiveness from task characteristics.

We also release optimized hyperparameters for popular model families and provide a decision tree for practitioners choosing between methods. The study includes ablation experiments on adapter placement, scaling factors, and quantization strategies.', 'Priya Sharma, David Liu, and Jennifer Park', '2025-09-15 09:30:00', 'published', 'research'),
(1, 'Contrastive Representation Learning for Sequential Decision Making', 'contrastive-representation-learning-sequential-decision-making', 'We extend contrastive learning to RL settings, achieving state-of-the-art sample efficiency on Atari and DMLab benchmarks.', 'Representation learning has been identified as a key bottleneck in reinforcement learning sample efficiency. We propose a contrastive objective that learns representations predictive of both future observations and future returns, unifying ideas from self-supervised learning and model-based RL.

Our method, Contrastive RL (CRL), trains an encoder to maximize agreement between representations of temporally adjacent states while maintaining discriminative power for value prediction. We show that CRL representations transfer better than those from reconstruction-based approaches.

On the Atari-57 benchmark, CRL achieves human-level performance with 40% fewer environment steps than the previous state-of-the-art. We provide theoretical analysis connecting our objective to the mutual information between states and returns.', 'Yuki Nakamura, Elena Rodriguez, and the Brain Team', '2025-10-02 11:00:00', 'published', 'research'),
(1, 'On the Emergence of In-Context Learning in Small Transformers', 'emergence-in-context-learning-small-transformers', 'We identify the minimum scale at which in-context learning emerges and characterize the training dynamics that enable it.', 'In-context learning—the ability to perform new tasks from few examples in the prompt—is a hallmark of large language models. But when does this capability first emerge? We train transformers from 1M to 100M parameters and systematically probe for in-context learning across arithmetic, pattern completion, and classification tasks.

We find a sharp transition: models below 10M parameters show no in-context learning, while those above 30M parameters exhibit reliable few-shot adaptation. The transition correlates with the model developing structured attention patterns that implement a form of gradient descent in the forward pass.

Our analysis suggests that in-context learning may be an inevitable consequence of next-token prediction at sufficient scale, rather than a designed capability. We discuss implications for interpretability and safety.', 'Thomas Chen, Sophia Martinez, and the JAX Team', '2025-10-18 16:00:00', 'published', 'research'),
(1, 'Distributed Training at Scale: Lessons from Training Gemini 2', 'distributed-training-scale-lessons-gemini-2', 'We share infrastructure and algorithmic innovations that enabled training our largest model to date across 10,000+ GPUs.', 'Training state-of-the-art language models requires coordinating thousands of GPUs across multiple datacenters. In this technical report, we describe the infrastructure and algorithmic innovations that enabled training Gemini 2, our largest model to date.

Key contributions include: (1) a new pipeline parallelism strategy that reduces bubble time to under 2%, (2) asynchronous gradient accumulation with stale gradient handling, (3) fault-tolerant checkpointing that recovers from node failures in under 5 minutes, and (4) mixed-precision schemes that maintain training stability at scale.

We provide detailed performance breakdowns and discuss the trade-offs we made. Our codebase and configurations will be released to the research community. We hope this accelerates the development of efficient large-scale training systems.', 'The Gemini Training Team', '2025-11-05 08:00:00', 'published', 'research'),
(1, 'Meta-Learning for Few-Shot Adaptation: A Survey and New Benchmarks', 'meta-learning-few-shot-adaptation-survey-benchmarks', 'We survey 120+ meta-learning methods and introduce MetaBench, a standardized benchmark for fair comparison across paradigms.', 'Few-shot learning has attracted significant attention, but progress has been hampered by inconsistent evaluation protocols. We present a comprehensive survey of meta-learning approaches and introduce MetaBench, a standardized benchmark with 20 diverse few-shot tasks spanning vision, language, and reinforcement learning.

Our analysis reveals that simple baselines often match or exceed complex meta-learning methods when evaluated fairly. We identify dataset leakage, task distribution mismatch, and evaluation protocol differences as major sources of inflated reported gains.

MetaBench includes carefully designed train/test splits, multiple difficulty levels, and out-of-distribution variants. We provide baseline results for 15 representative methods and release the benchmark for community use. Our findings suggest that the field may need to re-evaluate what constitutes meaningful few-shot improvement.', 'Rachel Green, Michael Torres, and the ML Foundations Team', '2025-11-22 13:00:00', 'published', 'research');

-- Natural Language Processing (topic_id 2)
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(2, 'Multilingual LLMs: Measuring and Improving Cross-Lingual Transfer', 'multilingual-llms-measuring-improving-cross-lingual-transfer', 'We introduce XLT-Bench, a benchmark for evaluating multilingual capabilities, and present techniques that improve low-resource language performance by 40%.', 'Large language models exhibit strong capabilities in English but often underperform in other languages. We introduce XLT-Bench, a comprehensive benchmark covering 50 languages across understanding, generation, and reasoning tasks. Our analysis reveals systematic gaps: performance drops correlate with script distance from Latin and available training data.

We propose three interventions: (1) balanced multilingual pretraining with per-language sampling, (2) cross-lingual alignment through translation pairs, and (3) instruction tuning with multilingual prompts. Combined, these improve average performance across low-resource languages by 40% while maintaining English quality.

We release XLT-Bench and our best model checkpoints. Our findings suggest that achieving true multilingual parity may require architectural innovations beyond scaling.', 'Ling Wei, James O''Brien, and the PAIR Team', '2025-09-08 10:00:00', 'published', 'research'),
(2, 'Long-Context Language Models: Beyond 1M Tokens', 'long-context-language-models-beyond-1m-tokens', 'We scale context length to 2M tokens with a new attention formulation and demonstrate strong performance on long-document QA and summarization.', 'Processing documents longer than 100K tokens remains challenging for transformer-based language models. We present a new attention formulation that scales to 2M tokens while maintaining linear memory complexity. Our approach combines sliding window attention with learned sparse patterns that adapt to document structure.

We evaluate on long-document QA, summarization, and retrieval tasks. Our model achieves state-of-the-art on NarrativeQA (full book) and surpasses retrieval-augmented baselines on multi-document reasoning. We analyze where long context helps versus when retrieval is sufficient.

Training long-context models required innovations in sequence parallelism and gradient checkpointing. We share our implementation and discuss the trade-offs between context length and model capacity.', 'Anna Kowalski, Robert Singh, and the Language Team', '2025-09-25 15:00:00', 'published', 'research'),
(2, 'Constitutional AI: Training Helpful and Harmless Assistants', 'constitutional-ai-training-helpful-harmless-assistants', 'We extend Constitutional AI to instruction-tuned models and release a new dataset of 100K preference pairs for harmlessness training.', 'Ensuring AI assistants are both helpful and harmless remains a central challenge. We extend the Constitutional AI approach to instruction-tuned language models, using a set of principles to generate preference data for harmlessness training.

Our key contribution is a scalable process: we use a principle-based critic to generate rejection responses, then train a preference model on (helpful, harmless) vs (helpful, harmful) pairs. We release a dataset of 100K such pairs covering 15 harm categories.

Evaluation on our HarmBench suite shows significant improvements in refusal behavior while maintaining helpfulness on benign queries. We discuss limitations and the importance of ongoing evaluation as attack methods evolve.', 'The Safety Team', '2025-10-10 09:00:00', 'published', 'research'),
(2, 'Efficient Inference for Large Language Models: A Survey', 'efficient-inference-large-language-models-survey', 'We survey quantization, pruning, speculative decoding, and other techniques for reducing LLM inference cost, with practical recommendations.', 'Deploying large language models at scale requires efficient inference. We survey the landscape of inference optimization techniques: quantization (INT8, INT4, binary), pruning (structured and unstructured), speculative decoding, and early exit. For each, we provide complexity analysis, memory/speed trade-offs, and quality impact.

Our experiments on LLaMA, Mistral, and Gemini families show that 4-bit quantization with GPTQ achieves the best quality-efficiency trade-off for most use cases. Speculative decoding with small draft models provides 2-3x speedup with negligible quality loss.

We release inference benchmarks and a decision guide for practitioners. Key recommendation: match optimization strategy to deployment constraints—latency-critical applications favor speculative decoding, while throughput-critical ones benefit more from aggressive quantization.', 'Daniel Park, Lisa Wang, and the Systems Team', '2025-10-28 14:30:00', 'published', 'research'),
(2, 'Chain-of-Thought Reasoning: When Does It Help?', 'chain-of-thought-reasoning-when-does-it-help', 'We analyze when chain-of-thought prompting improves reasoning and identify task characteristics that predict its effectiveness.', 'Chain-of-thought (CoT) prompting has become a standard technique for improving reasoning, but its effectiveness varies dramatically across tasks. We conduct a large-scale analysis across 200+ reasoning benchmarks to identify when CoT helps and when it hurts.

We find that CoT benefits correlate with: (1) multi-step dependency structure, (2) need for intermediate verification, and (3) sufficient model capacity. On tasks with single-step solutions or strong surface cues, CoT can actually degrade performance by introducing errors.

We propose a simple classifier that predicts CoT effectiveness from task metadata, achieving 85% accuracy. For practitioners, we provide a decision tree: use CoT for math, logic, and planning; use direct prompting for classification and extraction. We release our analysis dataset.', 'Emily Zhang, Kevin Lee, and the Reasoning Team', '2025-11-12 11:00:00', 'published', 'research'),
(2, 'Retrieval-Augmented Generation: Production Lessons', 'retrieval-augmented-generation-production-lessons', 'We share lessons from deploying RAG systems at scale, including failure modes, evaluation strategies, and architectural patterns.', 'Retrieval-augmented generation has become the dominant approach for grounding LLMs in external knowledge. After deploying RAG systems across 50+ products, we share hard-won lessons on what works in production.

Failure modes we encountered: (1) retrieval recall gaps that cause hallucination, (2) context length limits truncating critical information, (3) stale indexes leading to outdated responses, (4) query reformulation introducing semantic drift. For each, we describe detection methods and mitigations.

We present an evaluation framework that combines retrieval metrics (recall, precision) with generation metrics (faithfulness, relevance). Our recommended architecture uses a two-stage retriever with dense + sparse fusion and iterative retrieval for complex queries. We release evaluation tooling.', 'The Search and Language Team', '2025-12-03 10:00:00', 'published', 'product');

-- Computer Vision (topic_id 3)
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(3, 'Scaling Vision Transformers to 22 Billion Parameters', 'scaling-vision-transformers-22-billion-parameters', 'We train ViT-22B and analyze scaling behavior for vision tasks, achieving new state-of-the-art on ImageNet and 38 downstream benchmarks.', 'Vision transformers have scaled to billions of parameters for language-vision models, but pure vision scaling has lagged. We train ViT-22B, the largest vision-only transformer to date, and analyze its scaling behavior across classification, detection, and segmentation.

Our key finding: vision transformers scale more efficiently than expected. Performance on ImageNet follows a power law with exponent 0.35, suggesting significant headroom. We achieve 91.2% top-1 on ImageNet and new SOTA on 38 downstream benchmarks.

Training required addressing stability issues at scale. We introduce adaptive layer norm scaling and a new initialization scheme. We discuss the implications of vision scaling for multimodal models and release smaller checkpoints for research use.', 'Carlos Mendez, Nina Patel, and the Vision Team', '2025-09-12 08:00:00', 'published', 'research'),
(3, 'Video Understanding with Temporal Attention', 'video-understanding-temporal-attention', 'We propose a new architecture for video understanding that achieves state-of-the-art on action recognition and temporal grounding with 3x fewer parameters.', 'Video understanding requires modeling both spatial and temporal structure. We propose Temporal Attention Networks (TAN), which use separate pathways for spatial and temporal reasoning with a learned fusion mechanism. This design allows the model to allocate capacity based on task requirements.

On Kinetics-700, TAN achieves 86.4% top-1 with 80M parameters, surpassing larger video transformers. For temporal grounding (finding when an action occurs), we achieve 5% absolute improvement on Charades-STA. The temporal pathway learns to attend to key frames, reducing redundant computation.

We analyze what the temporal attention learns: it focuses on transition points and action boundaries. This interpretability may help with video editing and summarization applications. Code and weights are available.', 'Olivia Brown, Peter Kim, and the Video Team', '2025-09-30 12:00:00', 'published', 'research'),
(3, 'Efficient Image Generation with Diffusion Transformers', 'efficient-image-generation-diffusion-transformers', 'We combine DiT with efficient attention for 4x faster image generation at comparable quality, enabling real-time applications.', 'Diffusion transformers (DiT) have achieved impressive image generation quality but remain computationally expensive. We propose Efficient DiT (EDiT), which replaces full attention with a combination of local and global attention. Local attention captures fine details; global attention maintains coherence.

EDiT generates 512x512 images in 8 steps (vs 50 for standard DiT) with comparable FID scores. On human preference evaluation, EDiT achieves 72% preference rate vs baseline DiT. The speedup enables real-time applications like interactive editing.

We analyze the attention patterns: early steps use more global attention; later steps focus locally. This suggests a curriculum of abstraction levels during generation. We release models and inference code.', 'Jason Wu, Maria Santos, and the Generative Team', '2025-10-15 16:00:00', 'published', 'research'),
(3, '3D Scene Understanding from Single Images', '3d-scene-understanding-single-images', 'We present a method that predicts full 3D scene structure from a single image, enabling applications in AR and robotics.', 'Recovering 3D structure from 2D images is fundamental to spatial AI. We present Scene3D, a system that predicts complete 3D scene layouts—geometry, semantics, and affordances—from a single RGB image. Our approach combines learned depth estimation with geometric reasoning and object-centric representations.

On ScanNet and Matterport3D, we achieve state-of-the-art 3D reconstruction quality. The key innovation is a hierarchical representation: we predict room layout first, then populate with object instances, then refine geometry. This decomposition improves generalization to novel environments.

We demonstrate applications in augmented reality (placing virtual objects) and robotics (navigation and manipulation planning). The system runs at 15 FPS on a single GPU. We release the model and evaluation benchmarks.', 'Andrew Chen, Sarah Johnson, and the 3D Vision Team', '2025-11-01 09:00:00', 'published', 'research'),
(3, 'Open-Vocabulary Object Detection: A Benchmark Study', 'open-vocabulary-object-detection-benchmark-study', 'We benchmark 15 open-vocabulary detection methods and identify the factors that enable strong zero-shot generalization.', 'Open-vocabulary object detection aims to detect any object class from text descriptions, enabling applications beyond fixed category sets. We present OVD-Bench, a comprehensive benchmark evaluating 15 methods across 7 datasets with standardized protocols.

Our analysis reveals that pretraining data diversity matters more than scale for zero-shot generalization. Methods trained on aligned image-text data outperform those trained on detection data alone. We also find that prompt engineering for class names significantly affects performance—simple templates often beat learned prompts.

The best method achieves 42.3 mAP on COCO zero-shot, within 5 points of fully supervised. We release OVD-Bench and provide recommendations for practitioners. Key takeaway: invest in diverse pretraining before scaling up.', 'Michelle Lee, Brian Thompson, and the Detection Team', '2025-11-18 14:00:00', 'published', 'research');

-- Responsible AI (topic_id 4)
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(4, 'Measuring and Mitigating Stereotype Bias in Language Models', 'measuring-mitigating-stereotype-bias-language-models', 'We introduce StereoBench and present interventions that reduce measured bias by 60% while maintaining model utility.', 'Language models can perpetuate and amplify societal biases. We introduce StereoBench, a comprehensive benchmark for measuring stereotype bias across 12 demographic dimensions and 8 harm types. Our evaluation of 50+ models reveals that bias correlates weakly with model size but strongly with training data composition.

We present three mitigation approaches: (1) counterfactual data augmentation, (2) adversarial debiasing during fine-tuning, and (3) inference-time steering. The most effective combination reduces StereoBench scores by 60% while maintaining within 2% on standard benchmarks.

We discuss the limitations of automated bias measurement and the importance of participatory evaluation. StereoBench and our debiasing code are publicly available. We encourage the community to extend the benchmark to additional languages and dimensions.', 'The Responsible AI Team', '2025-09-18 11:00:00', 'published', 'research'),
(4, 'Interpretability for Large Language Models: Progress and Challenges', 'interpretability-large-language-models-progress-challenges', 'We survey mechanistic interpretability research and present new tools for understanding attention and activation patterns in LLMs.', 'Understanding how large language models work is essential for safety and reliability. We survey progress in mechanistic interpretability—reverse-engineering the computations that produce model behavior. We cover attention pattern analysis, activation editing, and circuit discovery.

Our new contribution: LLMExplorer, a toolkit that visualizes attention flow, identifies important layers for specific behaviors, and supports hypothesis testing through interventions. We use it to analyze factual recall, reasoning chains, and refusal behavior in Gemini models.

Challenges remain: scale makes full reverse-engineering infeasible, and we lack agreed-upon metrics for interpretability. We propose a research agenda and release LLMExplorer for the community. Interpretability may be key to detecting and fixing model failures.', 'Dr. Rebecca Foster, James Liu, and the Interpretability Team', '2025-10-05 10:00:00', 'published', 'research'),
(4, 'Red-Teaming Language Models: Methods and Findings', 'red-teaming-language-models-methods-findings', 'We describe our red-teaming methodology and share findings from evaluating Gemini models against 20+ attack categories.', 'Proactively finding model failures is critical for safe deployment. We describe our red-teaming methodology for language models: a combination of automated attacks, human expert evaluation, and adversarial fine-tuning. We evaluate Gemini models against 20+ attack categories including jailbreaks, prompt injection, and harmful content generation.

Key findings: (1) automated attacks find different failures than human red-teamers, (2) model size does not monotonically improve safety—medium models sometimes have different failure modes, (3) iterative red-teaming improves robustness but can reduce helpfulness. We share our attack taxonomy and evaluation framework.

We do not release specific attack prompts to prevent misuse, but we provide enough detail for other teams to replicate our methodology. Red-teaming should be an ongoing process, not a one-time evaluation.', 'The Safety and Alignment Team', '2025-10-22 13:00:00', 'published', 'research'),
(4, 'Fairness in Machine Learning: A Practical Guide', 'fairness-machine-learning-practical-guide', 'We provide a practitioner-focused guide to fairness considerations, with decision frameworks and implementation patterns.', 'Fairness in ML requires careful consideration of context, not just algorithmic tweaks. We provide a practical guide for practitioners: when to consider fairness, how to define it for your application, and what interventions are appropriate. We cover equalized odds, demographic parity, and individual fairness, with guidance on when each applies.

Our decision framework: (1) identify affected groups, (2) define harm, (3) choose metrics, (4) implement mitigations, (5) validate and monitor. We discuss the limitations of automated fairness metrics and the importance of stakeholder involvement.

We include implementation patterns for common scenarios: lending, hiring, healthcare triage. Each pattern includes code snippets and validation checklists. The guide is based on our experience deploying ML systems across Google products. We welcome feedback and extensions.', 'Dr. Amanda Hughes and the PAIR Fairness Team', '2025-11-08 15:00:00', 'published', 'research'),
(4, 'AI Safety Evaluations: What We''ve Learned', 'ai-safety-evaluations-what-we-learned', 'We reflect on two years of AI safety evaluation and share updates to our evaluation frameworks and release practices.', 'Evaluating AI systems for safety is an evolving discipline. We reflect on two years of running safety evaluations for our models: what has worked, what has not, and how we have updated our practices. Key lessons: (1) evaluations must evolve with attack methods, (2) human evaluation remains essential for nuanced harms, (3) transparency about limitations builds trust.

We share updates to our evaluation frameworks: expanded categories for misuse, new benchmarks for refusal quality, and improved adversarial evaluation. We also discuss our release process: when we delay or withhold models, and how we communicate risks.

We commit to publishing evaluation results for future model releases and to collaborating with the research community on evaluation standards. Safety is not a one-time check but an ongoing process.', 'The Google AI Safety Team', '2025-12-01 09:00:00', 'published', 'research');

-- Quantum Computing (topic_id 5)
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(5, 'Quantum Error Correction: Progress Toward Fault Tolerance', 'quantum-error-correction-progress-fault-tolerance', 'We report improved logical qubit performance and demonstrate a key step toward fault-tolerant quantum computation.', 'Fault-tolerant quantum computation requires quantum error correction (QEC) to suppress errors below the threshold for logical operations. We report progress on our path to fault tolerance: our surface code implementation achieves logical error rate 0.8%, below the 1% threshold for our architecture.

Key improvements: (1) higher-fidelity two-qubit gates through improved control, (2) better syndrome extraction circuits that reduce measurement errors, (3) real-time decoding that keeps pace with our 1 MHz cycle time. We demonstrate a 7-qubit logical memory with 10x better coherence than physical qubits.

Remaining challenges include scaling to larger code distances and integrating with logical gates. We project that our roadmap will enable demonstration of a fault-tolerant logical qubit within 18 months. We share our QEC simulation tools with the research community.', 'The Quantum AI Team', '2025-09-20 14:00:00', 'published', 'research'),
(5, 'Hybrid Quantum-Classical Algorithms for Optimization', 'hybrid-quantum-classical-algorithms-optimization', 'We present new variational algorithms that outperform classical heuristics on combinatorial optimization problems.', 'Quantum computers may offer advantages for optimization, but near-term devices have limited coherence. We develop hybrid quantum-classical algorithms that use quantum circuits as parameterized ansätze, with classical optimization of parameters. Our key contribution: problem-inspired ansätze that incorporate problem structure, improving convergence.

On MaxCut and graph coloring instances up to 100 nodes, our hybrid approach finds better solutions than classical heuristics (Simulated Annealing, Tabu Search) in 70% of cases. The quantum advantage increases with problem difficulty. We run on both simulators and our Sycamore processor.

We analyze when quantum helps: problems with high constraint density and frustrated ground states benefit most. We release our implementation and benchmark instances. Hybrid algorithms may be the first practical application of near-term quantum computers.', 'Dr. Yuki Tanaka, Elena Martinez, and the Quantum Algorithms Team', '2025-10-08 11:00:00', 'published', 'research'),
(5, 'Quantum Machine Learning: Theory and Practice', 'quantum-machine-learning-theory-practice', 'We survey quantum ML algorithms and present empirical results on quantum kernels for classification tasks.', 'Quantum machine learning aims to leverage quantum computers for ML tasks. We survey the landscape: variational circuits, quantum kernels, and quantum-inspired classical algorithms. Our focus is on what works in practice given current hardware limitations.

We evaluate quantum kernels on classification tasks with up to 20 features. On several datasets, quantum kernels achieve better accuracy than classical RBF kernels, with the advantage correlating with data that has non-trivial geometric structure. We provide theoretical analysis of when quantum kernels can provide advantage.

Practical considerations: coherence time limits circuit depth, and classical simulation restricts problem size. We discuss the crossover point where quantum may help and release our quantum kernel implementation. The field is young; we encourage more empirical work to identify promising applications.', 'The Quantum ML Team', '2025-10-25 16:00:00', 'published', 'research'),
(5, 'Simulating Quantum Systems with Tensor Networks', 'simulating-quantum-systems-tensor-networks', 'We use tensor network methods to simulate quantum systems beyond exact diagonalization, with applications to chemistry and materials.', 'Simulating quantum systems is a key application of quantum computers—and also a domain where classical methods continue to improve. We present advances in tensor network simulations that push the boundaries of what can be computed classically. Our methods handle systems with 50+ qubits for certain problem structures.

Applications: we simulate molecular Hamiltonians for drug discovery candidates and model materials with strong electron correlation. Our tensor network approach exploits low entanglement structure, which is common in physical systems. We achieve 10x speedup over previous tensor network methods through better contraction ordering.

We discuss the complementarity of classical and quantum simulation: each excels for different problem classes. As quantum hardware improves, hybrid classical-quantum simulation may become the norm. We release our tensor network library.', 'The Quantum Simulation Team', '2025-11-15 10:00:00', 'published', 'research'),
(5, 'The Path to a Million Qubits', 'path-million-qubits', 'We outline our roadmap for scaling quantum processors and the engineering challenges we are addressing.', 'Building a useful quantum computer requires scaling to millions of qubits. We outline our roadmap and the engineering challenges we are tackling. Current systems have hundreds of qubits; reaching millions requires advances in qubit fabrication, control, and integration.

Our approach: superconducting qubits with improved coherence, integrated control electronics, and modular architectures that allow incremental scaling. We have demonstrated 1,000-qubit chips in the lab and are working on the interconnect and packaging for larger systems.

Key challenges: (1) maintaining fidelity as we add qubits, (2) power and cooling at scale, (3) software and algorithms that can utilize large systems. We share our timeline and invite collaboration. The path to a million qubits is a marathon, not a sprint.', 'The Quantum Hardware Team', '2025-12-10 14:00:00', 'published', 'research');

-- Robotics (topic_id 6) - more posts
INSERT INTO research_post (topic_id, title, slug, summary, body, authors, publish_date, status, post_type) VALUES
(6, 'Learning Manipulation from Human Videos', 'learning-manipulation-human-videos', 'We train robots to perform manipulation tasks by watching human demonstrations in YouTube videos, achieving 80% success on novel objects.', 'Learning from human demonstrations has traditionally required robot-specific data. We show that robots can learn manipulation skills from unconstrained human videos—including those from the internet. Our key insight: align human and robot action spaces through a learned correspondence model, then use the aligned data for policy learning.

We collect a dataset of 10K human manipulation videos with diverse tasks and objects. After training, our robot achieves 80% success on novel objects in 20 manipulation tasks, compared to 45% for imitation learning from robot data alone. The diversity of human data improves generalization.

Challenges included handling the sim-to-real gap and video quality variation. We use domain randomization and robust feature extraction. We release our human video dataset and training code. Learning from internet videos could dramatically scale robot learning.', 'The Robotics Team', '2025-09-28 09:00:00', 'published', 'research'),
(6, 'SayTap: Language Commands for Legged Locomotion', 'saytap-language-commands-legged-locomotion', 'We enable quadruped robots to follow natural language commands like "walk sideways" or "step over the obstacle" through a new control interface.', 'Controlling legged robots typically requires low-level commands or predefined scripts. We present SayTap, which allows natural language control of quadruped locomotion. Users can say "walk sideways" or "step over the obstacle" and the robot executes the appropriate gait.

Our approach maps language to a small set of contact patterns (which feet touch when), which are then tracked by a learned locomotion controller. We train the language-to-pattern mapping on 50K (instruction, pattern) pairs collected from human demonstrations. The controller generalizes to novel combinations.

We evaluate on a Unitree Go2 robot in indoor and outdoor environments. SayTap handles 30+ locomotion commands with 85% success rate. We discuss limitations: complex multi-step instructions require additional reasoning. We release our dataset and model.', 'Hiroshi Yamamoto, Amy Chen, and the Locomotion Team', '2025-10-12 13:00:00', 'published', 'research'),
(6, 'Sim-to-Real Transfer for Robotic Assembly', 'sim-to-real-transfer-robotic-assembly', 'We achieve 95% sim-to-real transfer for precision assembly tasks through domain randomization and reality gap analysis.', 'Simulation is essential for scaling robot learning, but the sim-to-real gap limits deployment. We focus on precision assembly—inserting pegs, connecting parts—where millimeter-level accuracy matters. Our approach: extensive domain randomization (friction, compliance, lighting) plus targeted reality gap analysis.

We identify that contact dynamics and sensor noise are the main transfer failures. We add randomization specifically for these and use a curriculum that starts with easier variants. Result: 95% success rate on real assembly tasks vs 40% for standard sim-to-real. We validate on 5 assembly benchmarks.

We release our simulation environment with full randomization parameters and our reality gap analysis tools. The key lesson: understand your gap before trying to close it. Generic domain randomization helps but targeted fixes are more effective.', 'The Assembly Robotics Team', '2025-11-02 15:00:00', 'published', 'research'),
(6, 'Mobile Manipulation in Unstructured Environments', 'mobile-manipulation-unstructured-environments', 'We present a mobile manipulator that navigates and manipulates in homes and warehouses, with a new benchmark for evaluation.', 'Mobile manipulation—combining navigation and manipulation—is crucial for robots in homes and warehouses. We present a system that navigates to a target location, identifies objects, and performs manipulation tasks. Our architecture uses separate modules for navigation and manipulation with a learned task planner.

We introduce MobileManipBench, a benchmark with 50 tasks in 10 simulated environments. Tasks include "fetch the cereal from the kitchen" and "put the toy in the bin." Our system achieves 72% success, compared to 45% for sequential navigation-then-manipulation. The key is joint planning that considers manipulation constraints during navigation.

We deploy on a custom mobile manipulator in a test home. Real-world performance is 58%—the gap is mainly from object recognition and grasping. We release the benchmark and baseline models. Mobile manipulation remains an open challenge.', 'The Mobile Manipulation Team', '2025-11-25 11:00:00', 'published', 'research'),
(6, 'Open-Vocabulary Robot Learning', 'open-vocabulary-robot-learning', 'We enable robots to understand and execute natural language instructions for novel objects and tasks.', 'Open-vocabulary robotics aims to handle instructions and objects beyond the training set. We combine vision-language models with robot learning: the VLM grounds language to pixels, and a policy network maps pixels to actions. We train on a diverse dataset of 100K robot trajectories with language annotations.

Our system handles "pick up the red cup" and "put the banana next to the cereal" with 75% success on novel object combinations. The key is joint training of grounding and policy—end-to-end learning outperforms a two-stage approach. We also use data augmentation with language paraphrasing.

We evaluate on 5 benchmarks and release our dataset. Limitations: spatial reasoning ("left of") is harder than object recognition. We discuss future directions for more capable open-vocabulary robots.', 'The Robotics and Language Team', '2025-12-08 10:00:00', 'published', 'research'),
(6, 'Collaborative Robots: Learning from Human Feedback', 'collaborative-robots-learning-human-feedback', 'We train collaborative robots using human feedback during task execution, improving task success by 30% over offline learning.', 'Collaborative robots work alongside humans, requiring adaptation to human preferences and corrections. We present a framework for learning from human feedback during task execution: the human can correct the robot''s trajectory, provide verbal feedback, or demonstrate the desired behavior. We use these signals to update the policy in real-time.

Our key contribution: a feedback aggregation method that weighs different feedback types and handles conflicting signals. We also address the cold-start problem—the robot needs a reasonable initial policy to get useful feedback. We train an initial policy on offline data, then use feedback during deployment to improve.

In a user study with 20 participants, we find that robots trained with feedback achieve 30% higher task success and are preferred 90% of the time. We release our feedback collection interface and training code. Human-in-the-loop learning may be essential for practical deployment.', 'The Human-Robot Interaction Team', '2026-01-15 14:00:00', 'published', 'research'),
(6, 'Scaling Robot Learning with Foundation Models', 'scaling-robot-learning-foundation-models', 'We use vision-language foundation models to bootstrap robot learning, reducing the data required for new tasks by 10x.', 'Robot learning typically requires large amounts of task-specific data. We show that vision-language foundation models can dramatically reduce this requirement. By using pre-trained VLMs for perception and as reward models, we achieve strong performance with 10x less robot data than standard approaches.

Our method: (1) use the VLM to ground language instructions to image regions, (2) use the VLM for reward labeling (does the outcome match the instruction?), (3) train a small policy network on the labeled data. We evaluate on 30 manipulation tasks. With 100 demonstrations per task, we match the performance of methods that use 1,000.

We analyze what the foundation model provides: semantic understanding is the main benefit; low-level control still requires robot data. We release our training pipeline and discuss the implications for scaling robot learning. Foundation models may be the key to general-purpose robots.', 'The Robot Learning Team', '2026-02-01 09:00:00', 'published', 'research'),
(6, 'Embodied AI: From Simulation to the Real World', 'embodied-ai-simulation-real-world', 'We present a survey of embodied AI progress and a new benchmark for evaluating sim-to-real transfer.', 'Embodied AI—agents that perceive and act in the world—has seen rapid progress. We survey the field: from simulation benchmarks to real-world deployment. Key advances include better simulators, more efficient learning algorithms, and improved sim-to-real transfer. We discuss remaining challenges: scaling, robustness, and safety.

We introduce EmbodiedBench, a benchmark for evaluating embodied AI systems. It includes 20 tasks across navigation, manipulation, and mobile manipulation, with standardized evaluation in both simulation and (for a subset) the real world. We provide baseline results for 10 representative methods.

Our analysis: the sim-to-real gap is narrowing but not closed. Tasks with rich feedback (e.g., contact) transfer better than those relying on precise visual feedback. We release EmbodiedBench and encourage the community to contribute. Embodied AI is at an inflection point.', 'The Embodied AI Team', '2026-02-20 11:00:00', 'published', 'research'),
(6, 'Robot Learning for Long-Horizon Tasks', 'robot-learning-long-horizon-tasks', 'We present a hierarchical approach for long-horizon robot tasks that achieves 3x better success than flat policies.', 'Long-horizon tasks—like "make a sandwich" or "tidy the room"—require sequencing many subtasks. Flat policies struggle with the exploration and credit assignment. We present a hierarchical approach: a high-level planner selects subtasks, and low-level policies execute them. The planner learns from task outcomes; the policies learn from demonstrations.

We train on 50 long-horizon tasks in simulation. Our hierarchical approach achieves 65% success vs 22% for flat policies. The key is temporal abstraction: the planner learns when to switch subtasks, and the policies learn robust execution. We use option-based RL for the low level.

Transfer to real robots: we evaluate on 10 tasks with a mobile manipulator. Real-world success is 45%, with failures mainly from perception and grasping. We release our task definitions and training code. Hierarchical planning may be essential for complex robot tasks.', 'The Long-Horizon Robotics Team', '2026-03-01 16:00:00', 'published', 'research');

UPDATE research_post SET body = body || ' The complete paper and supplementary materials are available at arXiv:2025.09341.' WHERE slug = 'teaching-robots-fold-origami-cranes-reinforcement-learning';
UPDATE research_post SET summary = summary || ' arXiv:2025.09341.' WHERE slug = 'teaching-robots-fold-origami-cranes-reinforcement-learning';
