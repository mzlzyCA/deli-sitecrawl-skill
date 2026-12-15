Reduce Decision&#x2d;Model Latency for Agent Security with NVIDIA Groq 3 LPX | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
 DEVELOPER

 

 

 

Home

Blog

Forums

Docs

Downloads

Training

 

 

 

 

 

 
 

 

 
 
 

 
 
 
 
 
 

 

 

 

 
 Join
 
 

 

 
 
 
 
 
 

 

 

 

 

 

 

 

 

 

 

 

 Technical Blog
 

 

 

 
 

 

 

 
 
 
 

 

 

 

 
 Subscribe
 
 

 

 
 

 

 

 

 

 

 

 

 
 

 

 

 

 

 
 

 
 Related Resources 
 

 

 
 

 

 

 
 Trustworthy AI / Cybersecurity
 

 
 
 
 

English中文

 
 

 
Reduce Decision-Model Latency for Agent Security with NVIDIA Groq 3 LPX

 
 
 

 

 Dec 01, 2026
 

 

 By Seth Weidman, Tim Jaschek, Shaunak Joshi, Julian Francisco and Andrew Ling 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Vera Rubin integrates Vera CPUs, Rubin GPUs, ConnectX SuperNICs, BlueField-4 DPUs, Spectrum-X Ethernet, and NVIDIA Groq 3 LPX into a five rack, seven chip system designed for agentic workloads including security checks.

Decision models such as Jev and the open source Clef generate a single decision with probabilities instead of token sequences, enabling intelligent security gating for agent watchdog workflows.

Groq 3 LPX uses compiler-scheduled, deterministic execution across 256 LPUs per rack to serve decision models with P95 latency within 2% of median latency.

Benchmarks with cybersecurity providers showed LPX delivering 11x lower median latency and 26x lower P95 latency for Gemma 4 31B decisions, roughly 17x lower latency for ModernBERT, and approximately 30x faster performance for Clef 27B at 8K and 16K context lengths.

Next Steps

Read how LPX and OpenShell work together to improve agent safety

Learn more about NVIDIA Groq 3 LPX

Watch the NVIDIA GTC Washington, D.C. spotlight sessions livestream

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Agentic AI is now doing real work across business functions, from coding agents that have transformed software engineering to agents that conduct deep research, build spreadsheets, and draft documents. As these agents take on more responsibility, the prompts, responses and tool calls they handle create potential points of attack. Checking these interactions for security risks becomes a workload in its own right. 

NVIDIA Vera Rubin is the platform for the AI factories that run these agents, bringing together Vera CPUs, Rubin GPUs, ConnectX SuperNICs, BlueField-4 DPUs, Spectrum-X Ethernet, and NVIDIA Groq 3 LPX into a five rack, seven chip system designed to address every component of agentic workloads, including the security checks needed to protect them. 

To help secure agents, an ideal system would run safety checks every time an agent sends, receives, or acts on something potentially risky. Such a system would need to check prompts users send to the agent. It would also check requests that agents and subagents may make to third-party LLMs, along with the responses those LLMs return. Any tool calls requested by those LLMs would need to be checked before execution in an enterprise&#8217;s environment. 

In this post, we&#8217;ll call such a system an &#8220;agent watchdog&#8221;:

 
 

 
 
Figure 1. An “agent watchdog”-like workflow. The secure agent runtime provides an initial layer of security for the agent–the agent watchdog further checks all traffic between the agents and third-party LLMs, tools, and users, keeping sensitive information from leaving and unwanted instructions or tool calls from getting in

One component of such a watchdog system is a secure agent runtime; NVIDIA offers an open source agent runtime called OpenShell that has broad industry adoption (read more here).

Decision models, an emerging model architecture, can add intelligence to agent watchdog. Such models could review every call to and response from a third-party LLM, every potential tool call and tool call response, and every message from users. Doing so would provide the strongest security against increasingly capable agents; however, it would also require tens, or even hundreds, of these decisions within a single agentic session.

To do this without significantly slowing down agentic sessions requires hardware that can process decisions quickly. Enter Groq 3 LPX, the newest addition to NVIDIA’s Vera Rubin platform. In this post, we’ll dive deeper into what decision models are, explain how Groq 3 LPX can power them, and share measurements showing that LPX serves decision models up to 20x faster than common hardware setups used in the cybersecurity industry.

How decision models can be incorporated into workflows

Decision models are a new model paradigm that processes input tokens in order to generate a single decision rather than a series of output tokens. Many use cases call for an intelligent system to simply choose among a discrete number of options. In the agent watchdog workflow described above, for example, a system will need to decide whether a tool call is acceptable to run. Such a decision can be produced in a single decode step, computationally equivalent to generating a single token.

TypeSafeAI launched the first widely-used decision model, called Jev, in September 2026, powered by a closed-source model, behind an API. These models are designed to complement, rather than replace, agentic workflows. They take input as traditional LLMs do, and make one of three decision types:

A boolean decision, such as True or False

A choice between one of several ranked decisions

A choice between one of several unranked decisions

TypeSafeAI calls these noul, score, and choice, respectively; the most popular open source alternative to Jev, Laya, uses this same terminology. Each of these implementations shares a critical feature: for each decision type, the model outputs not only a decision, but also probabilities associated with the decision.

 
 

 
 
Figure 2. Decision models take in context, along with a decision type, and output a decision along with probabilities

In cases where the output probability is below a confidence threshold, the original context, along with the decision model’s probability outputs, can be fed into a larger model for further assessment. In the cybersecurity context, the decision to request this additional assessment, or take immediate action, can be made by the agent watchdog.

How LPX lets the Vera Rubin platform accelerate decision models

Groq 3 LPX unlocks the capability for the Vera Rubin platform to serve decision models quickly enough that they can be incorporated into latency-sensitive workflows like the agent watchdog workflow described above. 

At the rack level 256 NVIDIA Groq 3 LPUs are LPUs connected in a low-diameter network, whose compiler-scheduled, deterministic execution model means that inference workloads can be planned across this entire rack, down to the clock cycle, before they even start running, eliminating many sources of latency and jitter due to the need to arbitrate resources at runtime.

We’ve previously written about how this architecture enables ultrafast sequential token generation as part of LLM decode, such as running Gemma 4, with 100K input context length, at 3,431 tokens per second for a single user; however, LPUs can process neural network models beyond LLMs.

Individual LPU accelerators feature dedicated hardware for all operations that form the basic blocks of neural network-based models: MXM for matrix multiplications, VXM for vector operations, and SXMs for reshapes and transposes. This lets the compiler take full advantage of each LPU’s compute capacity to create an efficient schedule to execute any model or workload that can be compiled down to these atomic operations which make up all neural networks. 

Below is an illustration of how a simple multiply-add program can be scheduled on such a system.

 
 

 
 
Figure 3. An illustration of how LPUs execute a multiply-add program on a cycle-exact schedule

LPX’s execution model lets it outperform GPU baselines on speed even on prefill, where GPUs naturally excel due to the parallelizable nature of those workloads. This is critical for accelerating decision models, which are made up of prefill, plus a single decode step.

The LPU compiler coordinates the workload across many LPUs with a combination of pipeline parallelism and tensor parallelism: It divides the prompt up into chunks along the sequence dimension; the model is split up layer-wise into different pipeline stages, and each chunk of input tokens is processed by each pipeline stage before being passed to the next stage. Tensor parallelism is used within each stage for further acceleration.

Below is an illustration of how this would work on a system with 32 LPUs, in four stages, with eight-way tensor parallelism within each stage. Gemma 4, for example, has 60 layers, so each of the four stages would process 15 layers.

 
 

 
 
Figure 4. How LPUs do prefill: mixture of pipeline parallelism between groups of LPUs and tensor parallelism within those groups. Once the pipeline is full, multiple chunks of tokens can be processed in parallel

LPX accelerates decision models by up to 20x

Consulting with leading cybersecurity providers, we benchmarked LPX running decision models, choosing model architectures and context lengths based on what those providers are running in production today and/or what they aspire to run in the near future.

We first benchmarked a Gemma 4 31B model making decisions on a set of prompts ranging from 2,000 to 8,000 input tokens in length, with a median length of 4,000. Half a Groq 3 LPX rack–128 LPUs–processed decisions with 26x lower P95 latency than a provider’s current 2x RTX PRO 6000 baseline, and 11x lower median latency.

 
 

 
 
Figure 5. Groq 3 LPX served Gemma 4 31B with 11x lower median latency and 26x lower P95 latency than a cybersecurity provider’s current RTX PRO 6000-based deployment

At about ~600 ms per decision, applying a decision model as intelligent as Gemma 4 31B to an agent watchdog workflow would necessitate significantly slowing down agentic sessions, running the model at fewer decision points, or running a smaller, less intelligent model.

These options require sacrificing speed, security, and/or intelligence; at ~50 ms per decision, agent watchdog-like workflows can be achieved with much less sacrifice along these key dimensions. Moreover, thanks to LPX’s deterministic execution model, its P95 latency is within 2% of its median latency.

Some providers today are serving smaller models in order to still incorporate neural network-based intelligence into their workflows while meeting tight latency budgets. ModernBERT is one such model: a 2024 update of BERT, the encoder architecture released in 2018 that was state of the art for language understanding before ChatGPT.

We ran ModernBERT on LPX with a prompt length of 300 input tokens, which a cybersecurity provider identified as typical for its agent watchdog system. LPX delivered roughly 17x lower decision latency than the provider’s GPU-based production serving configuration.

 
 

 
 
Figure 6. Groq 3 LPX served mmModernBERT approximately 17x faster than the production RTX PRO 6000-based setup of a cybersecurity provider

Finally, we ran experiments on context lengths longer than those typically used in cybersecurity contexts to test how LPX performance will scale to future deployments. On the open source Clef 27B model, fine-tuned from Qwen3.8-27B for decision-making, comparing LPX to the same GPU-based configuration used earlier LPX was approximately 30x faster; this multiple held as input context doubled from 8K to 16K.

 
 

 
 
Figure 7. Groq 3 LPX served the open source Clef-Flash model approximately 3x faster than the production H100-based setup of a cybersecurity provider, at both 8k and 16k input context length

Learn more

Securing agents requires faster security decisions. Faster inference creates room for deeper scrutiny, so agent watchdogs can run larger models at more decision points while keeping agentic workflows responsive at scale. 

NVIDIA Groq 3 LPX delivers that speed, cutting Gemma 4 31B decision latency to about 55 ms with P95 latency within 2% of the median. 

To get started, read how LPX and OpenShell work together to improve agent safety and learn more about NVIDIA Groq 3 LPX.

Acknowledgments

Glen Maddern, Chu Lin, Kris Kang, Graham Steele, Ashraf Essea, Joe DeLaere, and Shar Narasimhan contributed to this post.

Learn about this news and more by watching the NVIDIA GTC Washington, D.C., spotlight sessions livestream.

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Agentic AI / Generative AI | Data Center / Cloud | Trustworthy AI / Cybersecurity | General | Intermediate Technical | Announcement | Deep dive | Groq 3 LPX | GTC DC | OpenShell | Vera Rubin 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Seth Weidman
 
 

 
 Seth Weidman is a senior technical marketing engineer at NVIDIA, where he focuses on AI inference at scale with a special focus on inference accelerators such as LPUs. He has worked in machine learning, data science, and AI for the last 10 years, on both the engineering and product side. He previously authored a book on deep learning. He has a degree in mathematics from the University of Chicago.
 
 
 

 
 View all posts by Seth Weidman

 
 

 

 

 

 

 
 

 

 
 About Tim Jaschek
 
 

 
 Tim Jaschek is a staff compiler engineer on the inference algorithms team within NVIDIA’s LPU compiler group, focusing on emerging model architectures and compiler optimizations. At Groq, he helped build the compiler from the ground up and led bring-up efforts for major open source model releases. Previously, he worked at 1QBit on applications of specialized quantum and classical hardware.
 
 
 

 
 View all posts by Tim Jaschek

 
 

 

 

 

 

 
 

 

 
 About Shaunak Joshi
 
 

 
 Shaunak Joshi is a senior AI researcher at NVIDIA, where he works on performance modeling and evaluation of heterogeneous LPU–GPU systems, with a focus on inference algorithms such as speculative decoding. Previously, he worked at Groq, where he developed remote tool calling capabilities for language models. His earlier work at Block and AWS focused on applied AI research, including predictive modeling.
 
 
 

 
 View all posts by Shaunak Joshi

 
 

 

 

 

 

 
 

 

 
 About Julian Francisco
 
 

 
 Julian Francisco is a senior solutions architect at NVIDIA, helping customers across industries deploy and optimize AI workloads on LPU and GPU platforms, from data center to edge. Previously, he was a senior forward-deployed AI/ML engineer at Groq, where he worked on model compilation and helped customers adopt low-latency inference for generative AI applications.
 
 
 

 
 View all posts by Julian Francisco

 
 

 

 

 

 

 
 

 

 
 About Andrew Ling
 
 

 
 Andrew Ling is VP of LPU Compilers at NVIDIA. He has spent over 20 years working in the area of computer architecture, compiler design, and machine learning in industry and academia. He has lectured at research institutions including the University of Toronto and Stanford, and has a PhD from the University of Toronto.
 
 
 

 
 View all posts by Andrew Ling

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Inside NVIDIA Sentry: Secure AI Agents at Runtime
 

 

 

 
 Inside NVIDIA Sentry: Secure AI Agents at Runtime
 
 

 

 

 
 

 

 

 

 Where Security Fits in an AI Agent Stack
 

 

 

 
 Where Security Fits in an AI Agent Stack
 
 

 

 

 
 

 

 

 

 How to Govern Autonomous Agents in Enterprise AI Factories 
 

 

 

 
 How to Govern Autonomous Agents in Enterprise AI Factories 
 
 

 

 

 
 

 

 

 

 Run Autonomous, Self-Evolving Agents More Safely with NVIDIA OpenShell
 

 

 

 
 Run Autonomous, Self-Evolving Agents More Safely with NVIDIA OpenShell
 
 

 

 

 
 

 

 

 

 Agentic Autonomy Levels and Security
 

 

 

 
 Agentic Autonomy Levels and Security
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 NVIDIA Vera Rubin NVL72 Achieves up to 2x Blackwell Ultra Performance in MLPerf Training v6.1
 

 

 

 
 NVIDIA Vera Rubin NVL72 Achieves up to 2x Blackwell Ultra Performance in MLPerf Training v6.1
 
 

 

 

 
 

 

 

 

 Run GPU-Powered Black Hole Interferometry with NVIDIA cuPhoton
 

 

 

 
 Run GPU-Powered Black Hole Interferometry with NVIDIA cuPhoton
 
 

 

 

 
 

 

 

 

 Five Ways NVIDIA Co-Design Maximizes the Value of Every Byte in the AI Factory
 

 

 

 
 Five Ways NVIDIA Co-Design Maximizes the Value of Every Byte in the AI Factory
 
 

 

 

 
 

 

 

 

 Making Kubernetes AI-Ready for NVIDIA Vera Rubin on Day One
 

 

 

 
 Making Kubernetes AI-Ready for NVIDIA Vera Rubin on Day One
 
 

 

 

 
 

 

 

 

 How NVIDIA OpenShell Reference Architecture Secures and Governs AI Agent Workloads at Scale
 

 

 

 
 How NVIDIA OpenShell Reference Architecture Secures and Governs AI Agent Workloads at Scale
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
 Theme

 
 
 

 Light
 

 
 
 

 System
 

 
 
 

 Dark
 
 
 

 

 

 

 

 
 
 
 
 
 
 
 

	

 

 

 

 

 

 

 

 

 

 

 

 

 

 
 

 Close
 
 
 

 Previous
 
 

 

 
 

 

 

 

 
 

 

 
 Next
 

 
 

 

 

 

 

 
L

 
T

 
F

 
R

 
E
