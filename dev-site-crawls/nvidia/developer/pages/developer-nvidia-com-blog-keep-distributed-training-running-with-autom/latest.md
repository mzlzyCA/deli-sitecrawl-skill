Keep Distributed Training Running with Automated Workload Recovery | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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

 
 

 
Keep Distributed Training Running with Automated Workload Recovery

 
 
 

 

 Nov 02, 2026
 

 

 By Ripple Patel, Ian Gibbs, Rick Izzo, Ashwin Poojary and Dong Ahn 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Recovery automates workload-level recovery across a cluster's training jobs around the clock, detecting interruptions through application logs, GPU metrics, and scheduler signals.

The service coordinates a four-stage recovery loop that detects anomalies, attributes failures, isolates implicated nodes, and restarts or stops workloads based on configured policy.

Integration with Slurm uses a reference Advisor Controller deployable via Helm chart in either in-cluster or SSH mode, keeping the recovery service independent of scheduler internals.

New deployments start in monitor mode by default, publishing recovery recommendations without taking scheduler actions so operators can validate signal quality before enabling autonomous recovery.

A persistent audit trail records every detection pattern, action taken, timestamp, workload identifier, and attribution verdict, with the Recovery Console providing a live operator dashboard across scheduler types.

Production monitoring on one training cluster from July 9 to October 9 covered nearly 200 jobs per day and recorded approximately 8,550 anomaly detections with mean detection and recovery-action latencies of 69 and 94 seconds respectively.

Next Steps

Clone the dsx-ai-factory/NVIDIA-Recovery repository to access the source code and issue tracker.

Run the quickstart guide to deploy NVIDIA Recovery locally without a physical GPU.

Review the operator deployment guide for in-cluster and SSH-based Slurm deployment instructions.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

As distributed AI training scales, failures across hardware and software dependencies increasingly disrupt training progress, making fast, reliable recovery essential. A stalled training rank can trigger an NVIDIA Collective Communications Library (NCCL) timeout, a GPU node can stop responding to the scheduler, or a straggler can slow the entire job. Each disruption is manageable on its own, but the cumulative impact and recovery overhead determine how efficiently the system converts wall-clock time into productive training progress or goodput.

Manual recovery becomes unsustainable when it must cover every training job across a cluster, around the clock, at scale. Each interruption demands log analysis, fault isolation, and a restart from a saved checkpoint, while affected GPUs remain idle during recovery. As the number and size of training jobs grow, overlapping failures increase the engineering burden and wasted GPU-hours. Without continuous coverage, those losses can accumulate, increasing overall compute costs and extending time to train.

NVIDIA Recovery, part of NVIDIA DSX OS, the modular software portfolio with the NVIDIA DSX AI Factory Platform, is an open-source, workload-level service that automates recovery across a cluster’s training jobs, around the clock. It detects interruptions using application logs, GPU metrics, and scheduler signals, uses failure attribution to identify implicated resources, and coordinates isolation and checkpoint restarts from checkpoints on healthy capacity. By automating this recovery loop across workloads, it handles concurrent interruptions, reduces manual intervention, and helps sustain training goodput. This post explains how the recovery loop works, how NVIDIA Recovery integrates with Slurm, and how to deploy it on your own cluster.

Workload recovery is a distinct AI factory concern

Our previous NVIDIA DGX Cloud resilience post, GTC talk and NVIDIA Mission Control 2.5 post describe a layered approach to keeping training productive. NVIDIA Recovery builds on that architecture by connecting infrastructure remediation to workload recovery.

Break-fix automation identifies faulty nodes, removes them from service, and routes hardware for remediation. Framework-level libraries such as NVRx provide recovery, hang detection, and straggler mitigation within individual training jobs, but each user must configure and manage these capabilities for their own workloads. Cluster workload managers such as Slurm manage resource allocation, queuing, and container execution.

Workload recovery is a distinct coordination problem: restoring productive training requires attributing failures to their causes, deciding whether and where affected jobs should restart, and acting consistently across workloads that share infrastructure. Addressing this problem requires a cluster-level control loop that integrates infrastructure remediation, framework-level recovery, and cluster workload management, with operational metrics that track recovery latency, recovery success rate, and time to restore productive training.

Multi-level NVIDIA health and resilience stack

As shown in Figure 1, below, NVIDIA Recovery provides the dedicated workload recovery layer within the DSX OS Stack. Node health monitoring and isolation depend on the cluster’s orchestration and workload management stack. Kubernetes deployments use NVSentinel to monitor GPU health metrics and XID events and automatically cordon and drain faulty nodes. Many Slurm sites check node health with custom prolog and epilog scripts. The slurm-operator from the Slinky project natively supports and injects these same scripts when running Slurm on Kubernetes. Within individual training jobs, NVRx provides a library for in-job recovery and hang detection. NVIDIA Recovery coordinates recovery across workloads at the cluster level, integrating with these capabilities to manage job restarts, placement, and node exclusion.

 
 

 
 
Figure 1. NVIDIA Recovery’s role in health and resilience integration

These layers operate independently without hard dependencies, allowing you to adopt each modular component or plug in your own platform component to integrate. For example, if your cluster already relies on NVSentinel or NVIDIA Health Validation, you can integrate NVIDIA Recovery with little or no changes to your existing health workflows. 

For environments already running NVRx, NVIDIA Recovery fills the gap that in-job restart cannot reach by managing the cross-workload lifecycle and node exclusion. When paired with NVIDIA Attribution, it receives rich cross-layer diagnostic verdicts that enrich the persistent audit trail.

Cost of the gap

At cluster scale, rare per-GPU failures compound. Even if each GPU operates without failure on a given day with 99.9% probability, a job spanning 10,000 GPUs completes that day uninterrupted with a probability of only 0.99910,000 ≈ 0.005%. This explains why, in an 11-month study of 24,000 A100 GPUs at Meta, hardware failures interrupted fewer than 1% of jobs while those jobs accounted for 19% of GPU runtime: the largest, longest-running jobs are the most exposed.

NVIDIA Recovery automates recovery across a cluster’s training workloads, and is useful for both small and large distributed runs. Across many smaller jobs, interruptions accumulate, increasing the operational burden. In large jobs, each interruption affects more GPUs, amplifying the compute cost of recovery. Automated recovery addresses both challenges.

Our production observations underscore the need for such efficient, automated recovery that scales across cluster workloads: from July 9 to Oct. 9, NVIDIA Recovery monitoring on one training cluster covered nearly 200 jobs per day and recorded approximately 8,550 anomaly detections, with mean detection and recovery-action latencies of 69 and 94 seconds, respectively. This unattended, cluster-wide response reduces dependence on individual engineers and per-user recovery arrangements as interruptions accumulate. Recovery-action latency ends at the automated action; scheduling and checkpoint restoration determine when productive training resumes. 

The automated recovery loop

NVIDIA Recovery coordinates recovery across the cluster’s training workloads. Four stages organize the loop, with actions determined by the interruption and configured policy:

Detect: The Anomaly Detector combines application logs and scheduler signals to identify crashes, hangs, and stragglers. It recognizes PyTorch and NCCL failures, CUDA errors, and interconnect failure patterns. Missing progress signals or recognized communication-hang patterns indicate potential hangs; sustained throughput degradation relative to a recent baseline indicates potential stragglers. 

Attribute: NVIDIA Recovery uses the scheduler signals and application logs gathered during detection to classify the interruption and guide recovery actions. Optional integration with NVIDIA Attribution adds deeper diagnosis to distinguish hardware faults, system-software issues, and application bugs. This evidence informs node exclusion and enriches the audit trail. Operators can also integrate their own attribution service and adopt NVIDIA Recovery independently.

Isolate: The Anomaly Remediator applies the recovery recommendation, excluding implicated nodes from subsequent restart attempts or stopping the workload when further retries would be unproductive. It tracks implicated nodes across attempts to avoid recurring failures. In addition, a safety net (watchdog service) allows normal scheduling to proceed if a recovery decision takes too long or outright fails, preventing workloads from waiting indefinitely.

Restart or Stop: The scheduler integration acts on NVIDIA Recovery’s recommendation through the Advisor API to restart the workload or stop unproductive retries. On restart, the application resumes from its last saved checkpoint using its existing restart logic. If the job fails to save a new checkpoint across a configurable number of attempts, further retries can be stopped. The audit trail records restart and stop decisions, with allocation restart, restored training progress, and training completion tracked as distinct events.

 
 

 
 
Figure 2. NVIDIA Recovery’s automated recovery loop

NVIDIA Recovery integration with workload schedulers

NVIDIA Recovery runs as a control-plane service and communicates with the cluster’s scheduler integration through an HTTP or gRPC API. It supports Slurm, with Kubernetes support on the roadmap. Recovery recommendations follow a common API contract, which a cluster-side controller translates into actions for the workload manager. This keeps NVIDIA Recovery independent of scheduler internals and avoids changes to application code.

For Slurm, the reference Advisor Controller is available for easy deployment as a Helm chart. It supports two modes: 1) In-cluster mode where the controller runs within the cluster; 2) SSH mode where the control plane connects to Slurm remotely, without adding an in-cluster service. This provides an option when deploying a new cluster component requires a change window or security review. 

NVIDIA Recovery records each recovery recommendation before the controller acts, creating an audit trail of intended actions. If the controller restarts during recovery, it checks the current scheduler state before proceeding, a safeguard against repeating actions already completed. 

Running it: Monitor mode and the audit trail

New deployments start in monitor mode by default. In this mode, NVIDIA Recovery publishes advice and records what it would have done, and it takes no scheduler actions. Review that advice, compare the decisions with what your own engineers would have done, and switch to action mode per cluster once you are satisfied with the signal-to-noise ratio.

controller:
 environment: prod
 acknowledgeSchedulerActions: false

watchdog:
 enabled: true
 mode: observe
 acknowledgeSchedulerActions: false
 environmentPattern: prod

IBM Research took this path on their Slurm cluster. They ran in monitor mode first, compared the advice with their own manual recovery decisions, and enabled autonomous action after validating the signal. Verda, a neocloud provider, deployed on Victoria Logs rather than Loki and collaborated on a VictoriaLogs connector for the repository, jump starting the OSS partner program.

NVIDIA Recovery writes each action to a persistent, queryable audit trail. Each entry captures the matched detection pattern, the action taken (kill, requeue, release, or node exclusion), the timestamp, the workload identifier, and the NVIDIA Attribution verdict when one was returned. Policy-engine actions and watchdog actions land in the same trail, so the record has no gaps.

The Recovery Console is the operator dashboard. It shows live workload state across scheduler types, surfaces anomaly flags inline, and gives you a per-workload timeline of every detection event and recovery action.

Video 1. A walkthrough of NVIDIA Recovery with Slurm on Kubernetes, from environment setup and job configuration to a job failure, automatic recovery, and attribution

NVIDIA Recovery is available in the dsx-ai-factory/NVIDIA-Recovery GitHub repo under the Apache 2.0 license. Getting a first workload under recovery takes three steps:

Install the chart. NVIDIA Recovery deploys from a single Helm umbrella chart. A bundled MySQL sub-chart ships with it so you can run the quickstart locally without provisioning a database or a physical GPU. For production, point the chart at a managed MySQL service. The operator deployment guide in the repository covers both paths and the current version requirements for Kubernetes, Helm, and Slurm.

Validate your signals. Point the chart at your existing Loki or Victoria Logs endpoint and your Prometheus scrape target, then run the log ingestion configurator before your first workload. It tests your signals against the NVIDIA Recovery contract, maps label names that differ from the defaults, and surfaces mismatches before they become silent failures.

Opt a workload in. Add one directive to your sbatch submission script:

#SBATCH --comment=&#039;{"nvidia-recovery":{"environment":"prod","mode":"observe"}}&#039;

From there, NVIDIA Recovery monitors the workload through application logs and scheduler signals. In monitor mode, it publishes recovery recommendations without taking action. After validating those recommendations in the Recovery Console, enable autonomous recovery by setting mode to action and acknowledgeSchedulerActions to true in the Helm values.

Additional resources cover the rest:

The dsx-ai-factory/nvidia-recovery GitHub repo, for the source and the issue tracker.

The quickstart guide, which runs without a physical GPU.

The operator deployment guide, for in-cluster and SSH-based Slurm deployments.

The architecture reference, for how the control plane fits together.

NVIDIA Attribution is the recommended companion deployment. It gives NVIDIA Recovery a deeper diagnostic verdict and a richer audit trail; it is optional, and it ships alongside NVIDIA Recovery. 

What Comes Next

This Version recovers Slurm jobs, including Slurm on Kubernetes through slurm-operator. Two capabilities come next. Recovery for Slurm job arrays gives the hyperparameter sweeps many teams run as arrays the same protection as single jobs: each failed task is recovered on its own, and Recovery stops when failures look systemic. Native Kubernetes recovery starts with JobSet and Kubeflow PyTorchJob, using the open-source Workload Map project to support each workload type. 

Beyond those, the roadmap covers sharper failure classification, a clearer record of every recovery decision in the dashboard and the API so you can feed it into your own observability tools, and the work toward a stable release. Upvote and comment on roadmap issues to shape what comes first. 

IBM Research has deployed NVIDIA Recovery for training workloads and is working with the team on refining failure patterns from them. Verda, the first NVIDIA Cloud Partner to deploy it, runs NVIDIA Recovery with VictoriaLogs and has submitted its first pull requests. As more adopters contribute, their changes go through the same review as NVIDIA’s own. 

NVIDIA Recovery is part of DSX OS, NVIDIA’s open-source software layer for AI factory operations. It is licensed under Apache 2.0.

Get started 

NVIDIA Recovery automates the recovery cycle that manual processes leave to an engineer at 3 a.m. Clone the repository, run the configurator against your telemetry stack, and opt a workload in. The first interruption will show you what the loop looks like end to end.

The dsx-ai-factory/nvidia-recovery GitHub repo, for the source and the issue tracker

The quickstart guide, which runs without a physical GPU

The operator deployment guide, for in-cluster and SSH-based Slurm deployments

The architecture reference, for how the control plane fits together

Acknowledgments

Abhishek Jha, Alex Kondratenko, Amy You, Andrew McHarg, Ashwin Poojary, Ashwini Awatiger, Benjamin Schmaus, Bob Schatz, Collin Neale, Dave Yao, Deepak Narayanan, Dilpreet Singh, Divyansh Jain, Dong H. Ahn, Dorrin Poorkay, Evan Briones, Gargi Prasad, Haim Elisha, Hamzeh Doostie, Harmandeep Singh, Harri Lin, Himanshu Soni, Ian Gibbs, Jason Sewall, Kumar Anik, Maer Rodrigues de Melo, Megan Chao, Mike Houston, Orlando Gentil, Oscar Bejarano Ardila, Pavan Kumar Gondhi, Prateek Gera, Rajan Singh, Rakshit Sanadhya, Rajasi Purandare, Ripple Patel, Rick Izzo, Ruoxi Zhang, Satish Pasumarthi, Shelby Thomas, Stefania Alborghetti, Tony Wang, Vincent Pun, and Yugal Jain contributed to this post. 

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Agentic AI / Generative AI | Data Center / Cloud | General | HPC / Scientific Computing | DGX Cloud | DSX | Intermediate Technical | Announcement | Tutorial | DSX AI Factory Platform | Infrastructure 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Ripple Patel
 
 

 
 Ripple Patel is a senior technical program manager at NVIDIA, leading AI platform and infrastructure resiliency programs for NVIDIA DSX. Her work covers the NVIDIA multi-cloud AI platform for sovereign AI and enterprise providers, autonomous workload-level recovery for frontier training campaigns such as Nemotron, and cluster fleet bring-up. Previously, she led AI infrastructure and research technology programs at Google and Dolby Laboratories. She holds a B.A.Sc. in Management Engineering from the University of Waterloo and is PMP-certified.
 
 
 

 
 View all posts by Ripple Patel

 
 

 

 

 

 

 
 

 

 
 About Ian Gibbs
 
 

 
 Ian Gibbs is a senior technical product manager at NVIDIA, where he leads product for NVIDIA Recovery and works to make large-scale AI training more resilient and efficient. He helped build Amazon SageMaker HyperPod at AWS from concept into a major service for resilient model training. Before AWS, he led product and data science teams at General Motors that built AI systems for product safety surveillance and OnStar.
 
 
 

 
 View all posts by Ian Gibbs

 
 

 

 

 

 

 
 

 

 
 About Rick Izzo
 
 

 
 Rick Izzo has spent well over a decade building open-source AI tooling and scientific computing infra. He began as a medical imaging researcher & open source maintainer, then co-founded Tensor[werk], later acquired by Lightning AI. Notable past projects include VMTK, RedisAI, Hangar, and PyTorch Lightning. Since joining NVIDIA, Rick has maintained and championed the NVIDIA Recovery project, designing scheduler-neutral recovery interfaces applicable across both Slurm and Kubernetes.
 
 
 

 
 View all posts by Rick Izzo

 
 

 

 

 

 

 
 

 

 
 About Ashwin Poojary
 
 

 
 Ashwin Poojary is a director of engineering at NVIDIA, where he leads teams focused on AI platform and infrastructure resilience. Before joining NVIDIA, Ashwin managed large-scale infrastructure at Twitter, following earlier roles at Facebook, Google, Juniper Networks and Alcatel-Lucent.
 
 
 

 
 View all posts by Ashwin Poojary

 
 

 

 

 

 

 
 

 

 
 About Dong Ahn
 
 

 
 Dong H. Ahn is an AI infrastructure architect and distinguished engineer at NVIDIA. He builds AI factory control planes that combine agentic AI, automated recovery, and Slurm and Kubernetes orchestration to improve reliability and goodput across HPC and cloud infrastructure. He architected NVIDIA Recovery, a reference implementation integrated into NVIDIA Mission Control and DGX Cloud and used across NVIDIA’s fleet of more than 100,000 GPUs. Previously, he spent more than 20 years at Lawrence Livermore National Laboratory, where he led development of the Flux framework, which now manages the El Capitan exascale supercomputer. His work has earned R&D 100 Awards in 2011 and 2021.
 
 
 

 
 View all posts by Dong Ahn

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Configure, Certify, and Operate Kubernetes GPU Clusters with NVIDIA DSX OS
 

 

 

 
 Configure, Certify, and Operate Kubernetes GPU Clusters with NVIDIA DSX OS
 
 

 

 

 
 

 

 

 

 Diagnose Distributed AI Workload Failures with NVIDIA Attribution
 

 

 

 
 Diagnose Distributed AI Workload Failures with NVIDIA Attribution
 
 

 

 

 
 

 

 

 

 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 

 

 

 
 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 
 

 

 

 
 

 

 

 

 How NVIDIA Mission Control 2.5 Brings Autonomous Recovery to Kubernetes
 

 

 

 
 How NVIDIA Mission Control 2.5 Brings Autonomous Recovery to Kubernetes
 
 

 

 

 
 

 

 

 

 Ensuring Reliable Model Training on NVIDIA DGX Cloud
 

 

 

 
 Ensuring Reliable Model Training on NVIDIA DGX Cloud
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Making Kubernetes AI-Ready for NVIDIA Vera Rubin on Day One
 

 

 

 
 Making Kubernetes AI-Ready for NVIDIA Vera Rubin on Day One
 
 

 

 

 
 

 

 

 

 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 

 

 

 
 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 
 

 

 

 
 

 

 

 

 Topology-Aware Workload Scheduling with NVIDIA Topograph
 

 

 

 
 Topology-Aware Workload Scheduling with NVIDIA Topograph
 
 

 

 

 
 

 

 

 

 How to Carry User Identity Across Federated Kubernetes and AI Platforms
 

 

 

 
 How to Carry User Identity Across Federated Kubernetes and AI Platforms
 
 

 

 

 
 

 

 

 

 Giga-Scale AI and the Ethernet Evolution: How Spectrum-X Ethernet Rewrites the Rules
 

 

 

 
 Giga-Scale AI and the Ethernet Evolution: How Spectrum-X Ethernet Rewrites the Rules
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
