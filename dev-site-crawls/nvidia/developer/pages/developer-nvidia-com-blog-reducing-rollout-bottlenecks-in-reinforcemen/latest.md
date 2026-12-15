Reducing Rollout Bottlenecks in Reinforcement Learning with NVIDIA Dynamo | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 

 
 

 

 

 
 Agentic AI / Generative AI
 

 
 
 
 

English中文

 
 

 
Reducing Rollout Bottlenecks in Reinforcement Learning with NVIDIA Dynamo

 
 
 

 

 Nov 19, 2026
 

 

 By Amr Elmeleegy, Harry Kim and Kyle Kranen 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Dynamo provides a serving layer that coordinates distributed rollout generation for reinforcement learning training.

KV-aware routing balances cache reuse and worker load to reduce redundant prompt computation and rollout delays.

ModelExpress accelerates weight distribution by transferring compressed delta updates and reusing weights already resident in GPU memory.

Recovery mechanisms detect worker failures, reroute requests to healthy capacity, and enable replacement workers to catch up using checkpoint and delta loading.

Open-source integrations connect Dynamo to existing RL stacks including verl, NeMo RL, Slime, and prime-rl.

Next Steps

Explore the Dynamo RL documentation to begin scaling inference for reinforcement learning training.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Reinforcement learning (RL) uses rewards to train models to solve problems and complete tasks more successfully. 

Inference drives this process. Workers generate rollouts: sequences of model outputs, actions, and environment interactions. The RL framework scores the results, updates model weights, and sends those weights back to the workers for the next round.

As RL training scales, redundant compute work, slow rollouts, weight updates, and worker failures can waste GPU capacity and delay training. 

NVIDIA Dynamo provides the serving layer to address these constraints, helping teams generate more accepted training samples and complete training iterations faster. 

This blog post explains the rollout bottlenecks that slow RL training and how Dynamo addresses them through routing, ModelExpress weight updates, and recovery.

 
 

 
 
Figure 1. The RL loop generates rollouts, assigns rewards, and updates model weights before repeating

1. Why RL needs distributed rollout infrastructure

A reasoning rollout may contain one response. A coding-agent rollout can involve repository exploration, edits, tool calls, and tests. These differences create an uneven workload across inference workers.

Three constraints determine how effectively that workload supports training.

Rollout completion time. When training requires a group of samples, the slowest required rollout can delay the next step. Distributing request counts evenly across GPUs does not necessarily distribute work evenly.

Repeated context. Multiple attempts often begin with identical instructions, task descriptions, or coding repository context. Recomputing those prefixes consumes GPU capacity before new output is generated.

Weight freshness. Training produces new model weights throughout the run. Workers must receive them according to the algorithm’s requirements for sampling and acceptable staleness.

Addressing these constraints can let teams complete more iterations within a fixed compute budget. The right optimization depends on which constraint limits the workload.

 
 

 
 
Figure 2. The three constraints on RL training: slow rollouts, redundant prompt processing, and timely weight updates

2. The Dynamo architecture for RL

Dynamo sits between rollout orchestration and inference workers. The RL framework submits generation requests; Dynamo routes them to eligible capacity; inference engines execute the model.

 
 

 
 
Figure 3. Dynamo coordinates rollout serving, the RL framework controls training and ModelExpress distributes weights

The responsibilities of each component remain explicit:

Component

Role

RL framework

Optimization, rewards, environments, checkpoints, and sample acceptance

Dynamo

Routing, worker management, serving controls, and telemetry

Inference engine

Generation and application of updated weights

ModelExpress

Model-weight and artifact distribution through supported integrations

Table 1. Component responsibilities in the Dynamo RL training loop

The generation and weight administration follow distinct paths. Requests use the shared serving frontend, while refresh operations target selected workers under framework control. This lets the framework determine when workers may generate samples and which results are eligible for training.

The separation allows teams to improve serving without transferring ownership of the learning process. Routing decisions determine where generation runs; the framework determines whether the resulting samples satisfy its training requirements. See the RL integration reference.

3. How Dynamo accelerates routing, weight distribution, and recovery

KV-aware routing: Reduce repeated prompt computation

RL often generates several solutions to the same task using a shared prompt. Sending these requests to a worker that has cached the prompt avoids repeated processing, saving GPU compute. But sending every request to that worker can create a queue, delaying rollouts and the next training step. 

Dynamo’s router balances KV cache reuse and worker load to reduce redundant computation and waiting. The objective is earlier completion of the samples needed for training. 

 
 

 
 
Figure 4. Dynamo balances cache reuse and worker load to reduce rollout delays

ModelExpress: Reduce recurring weight-distribution overhead

RL training repeatedly updates the model. Sending a full checkpoint to every rollout worker takes time and can interrupt generation.

ModelExpress reduces this overhead by reusing weights already available in the cluster instead of loading from remote storage. Compatible workers can copy weights directly from another GPU over NIXL.

 
 

 
 
Figure 5. ModelExpress loads weights from a running worker’s GPU memory, making them available sooner than loading from storage

Delta weight transfer reduces the data sent between updates. Instead of moving the full model, it sends a compressed representation of what changed. Workers reconstruct the new weights from the matching base version, reducing transfer time and network traffic.

This also helps recovery. A replacement worker can load a checkpoint and apply subsequent deltas to catch up with the training run. Healthy workers can continue generating rollouts while capacity is restored.

 
 

 
 
Figure 6. ModelExpress accelerates weight updates by transferring compressed changes instead of the full model

The RL framework coordinates when workers apply updates, handles cached state, and checks readiness before accepting new samples.

Recovery: Limit the impact of worker failures

Long training runs must accommodate worker failures without unnecessarily interrupting healthy capacity.

Dynamo detects worker loss, directs new requests toward eligible workers and adds replacement workers to routing once ready, keeping rollout generation moving when a worker fails. 

Supported configurations also enable migration for eligible in-flight requests and graceful draining. 

The RL framework handles interrupted samples and ensures replacements use the required weights. 

 
 

 
 
Figure 7. Dynamo reroutes supported sessions to healthy workers, using saved history to avoid restarting the full rollout

Dynamo in RL workflows

Dynamo adoption in RL spans frontier-model development, managed infrastructure and open source frameworks:

Microsoft AI used NVIDIA Dynamo to support RL rollout inference during post-training.

CoreWeave uses Dynamo and ModelExpress to accelerate model weight updates by up to 15×. 

Cognition used Dynamo to manage inference workers and route rollouts during the post-training of SWE-1.7.

Prime Intellect uses Dynamo for distributed inference orchestration.

H Company used Dynamo and ModelExpress to reduce average training-step time by up to 20% and GPU-hours by up to 5%.

Open-source integrations connect Dynamo to existing RL stacks, including verl, NeMo RL, Slime, and prime-rl.

Get started with Dynamo for RL

Efficient RL infrastructure keeps rollout generation, weight distribution, and worker recovery moving together. Dynamo brings these serving capabilities into the training loop, helping teams turn distributed GPU capacity into accepted training samples and faster iterations.

Explore the Dynamo RL documentation and start scaling the inference behind your next model.

Acknowledgments

Aichen Feng, Biswa Ranjan Panda, Elaine Hou, Hyunjae Woo, Jinyan Chen, John Thomson, Sean Choi, Sophia Yang, William Arnold, and Zhongdongming Dai contributed to this post. 

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Agentic AI / Generative AI | Data Center / Cloud | Developer Tools & Techniques | Cloud Services | Dynamo | Intermediate Technical | News | CUDA | DSX | Hopper | Kubernetes | LLMs | NeMo 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Amr Elmeleegy
 
 

 
 Amr Elmeleegy is a principal product marketing manager for accelerated computing in the data center, focused on the NVIDIA AI inference platform. Previously, he held business development and product marketing roles at AWS and SAP. He holds an MBA from the UC Berkeley Haas School of Business and a bachelor’s degree in electrical engineering from Cairo University.
 
 
 

 
 View all posts by Amr Elmeleegy

 
 

 

 

 

 

 
 

 

 
 About Harry Kim
 
 

 
 Harry Kim is a Principal Product Manager at NVIDIA enabling performant and scalable AI/ML inference with Triton. He has experience working on recommendation systems at Meta, AI infrastructure at Intel AI, and Ads ranking and recommendation at Google. He holds a PhD in Statistics from UC Berkeley.
 
 
 

 
 View all posts by Harry Kim

 
 

 

 

 

 

 
 

 

 
 About Kyle Kranen
 
 

 
 Kyle Kranen is a deep learning software engineer at NVIDIA. He received a BS in electrical engineering and computer sciences from the University of California, Berkeley. At NVIDIA, his research is currently concentrated on recommender systems and time-series modeling.
 
 
 

 
 View all posts by Kyle Kranen

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Accelerating Reinforcement Learning Weight Refit with the Reshard Collective
 

 

 

 
 Accelerating Reinforcement Learning Weight Refit with the Reshard Collective
 
 

 

 

 
 

 

 

 

 NVIDIA Vera CPU Delivers High Performance, Bandwidth, and Efficiency for AI Factories
 

 

 

 
 NVIDIA Vera CPU Delivers High Performance, Bandwidth, and Efficiency for AI Factories
 
 

 

 

 
 

 

 

 

 Building Scalable and Fault-Tolerant NCCL Applications
 

 

 

 
 Building Scalable and Fault-Tolerant NCCL Applications
 
 

 

 

 
 

 

 

 

 NVIDIA Dynamo Adds GPU Autoscaling, Kubernetes Automation, and Networking Optimizations
 

 

 

 
 NVIDIA Dynamo Adds GPU Autoscaling, Kubernetes Automation, and Networking Optimizations
 
 

 

 

 
 

 

 

 

 NVIDIA Dynamo, A Low-Latency Distributed Inference Framework for Scaling Reasoning AI Models
 

 

 

 
 NVIDIA Dynamo, A Low-Latency Distributed Inference Framework for Scaling Reasoning AI Models
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Post-Training NVIDIA Nemotron to Increase Accuracy in Your Scientific Domain
 

 

 

 
 Post-Training NVIDIA Nemotron to Increase Accuracy in Your Scientific Domain
 
 

 

 

 
 

 

 

 

 How NVIDIA Factory Operations Blueprint Coordinates AI Agents to Investigate Production Issues
 

 

 

 
 How NVIDIA Factory Operations Blueprint Coordinates AI Agents to Investigate Production Issues
 
 

 

 

 
 

 

 

 

 Use NVIDIA NeMo to Turn Agent Failures into Tests and Harness Fixes
 

 

 

 
 Use NVIDIA NeMo to Turn Agent Failures into Tests and Harness Fixes
 
 

 

 

 
 

 

 

 

 Fine-Tuning NVIDIA Nemotron to Know Local Rules, Not Just Local Languages
 

 

 

 
 Fine-Tuning NVIDIA Nemotron to Know Local Rules, Not Just Local Languages
 
 

 

 

 
 

 

 

 

 Running Frontier-Class AI Models Across 8 NVIDIA DGX Spark Nodes
 

 

 

 
 Running Frontier-Class AI Models Across 8 NVIDIA DGX Spark Nodes
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
