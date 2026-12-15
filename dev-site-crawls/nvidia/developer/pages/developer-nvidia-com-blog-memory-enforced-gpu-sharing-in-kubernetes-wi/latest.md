Memory&#x2d;Enforced GPU Sharing in Kubernetes with NVIDIA CUDA 13.4 | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 

 
 

 

 

 
 Data Center / Cloud
 

 
 
 
 

English한국어中文

 
 

 
Memory-Enforced GPU Sharing in Kubernetes with NVIDIA CUDA 13.4

 

 Using the open-source GPU Fractioning Operator and KAI Scheduler to enforce per-workload memory limits at scale

 

 
 
 

 

 Oct 27, 2026
 

 

 By Ekin Karabulut, David Lifshitz and Hagay Sharon 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

GPU Fractioning Operator is a new open-source Kubernetes operator hosted under the KAI Scheduler organization on GitHub.

It runs alongside the NVIDIA GPU Operator to set up and supervise Multi-Process Service (MPS) on every GPU node, apply per-workload memory limits and compute modes, and measure memory and compute use per GPU fraction rather than per whole GPU.

CUDA 13.4 introduces a memory boundary enforcement that is transparent to applications, offering exact memory amounts, guaranteed minimums with burstable maximums, and a choice between time-slicing and sm-sharing compute modes.

KAI Scheduler v0.18.0 integrates with GPU Fractioning through its NvFractions GPU-sharing mode, writing per-container Pod annotations that specify memory requests, limits, compute mode, and GPU device assignments for the operator to enforce on the node.

Administrators can enable NvFractions during KAI Scheduler installation with a Helm flag, and workloads declare fractional GPU requirements using annotations such as absolute memory sizes, portion-based fractions, optional burst limits, and compute mode selection.

Next Steps

Explore the GPU Fractioning Operator repository for installation and configuration instructions.

Review the admin guide and user guide for the three GPU sharing mechanisms.

Join the Slack channel or bi-weekly community meetings to ask questions and contribute.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Many AI workloads need only a fraction of a GPU. Giving each one an entire device can leave capacity idle; sharing GPUs lets platform teams serve more workloads with the infrastructure they already have.

NVIDIA GPUs already support several approaches to sharing. Multi-instance GPU (MIG) splits a GPU into hardware-isolated instances that are transparent to the application, time-slicing lets several processes take turns without memory enforcement, and Multi-Process Service (MPS) lets them run concurrently in separate address spaces (sm-sharing).

CUDA 13.4 now enforces a memory boundary that is transparent to the application with a new time-sharing mode, alongside the compute sharing mode (sm-sharing) that already existed in MPS. 

Here is what the CUDA release brings:

An exact memory amount: A workload asks for a memory size and CUDA holds it there. An allocation above that size fails, just as it would on a smaller GPU.

A range: A workload gets a guaranteed minimum plus a maximum it can grow into when memory is free.

A compute mode: Each workload can choose to use its compute in an sm-sharing mode rather than using the default time-sharing mode. 

A transparent memory limit: Each workload sees only a fraction of the GPU memory.

The missing piece: Getting there from Kubernetes

CUDA provides the memory enforcement capability, but a Kubernetes cluster can&#8217;t use it on its own. On every GPU node, something has to:

Run and supervise the daemons that these features depend on

Apply each Pod container&#8217;s memory limits and compute mode before the process starts

Report what each fraction actually uses, rather than what the whole GPU uses

This work belongs on the node, independent of whichever scheduler placed the workload.

GPU fractioning: An open-source Kubernetes operator

A new open-source Kubernetes operator, gpu-fractioning, is hosted under the KAI Scheduler organization on GitHub. It runs next to the NVIDIA GPU Operator, which provides the driver and the container runtime setup.

GPU Fractioning Operator handles three jobs: 

It sets up and runs MPS on every GPU node. 

It applies each workload&#8217;s memory limits and compute mode.

It measures memory and compute use per fraction rather than per GPU.

How schedulers pass GPU allocations to the operator

The developers write the resource and mode annotations in the pod YAML. Then the scheduler selects the GPUs for a workload and records its memory allocation and compute-sharing mode in per-container Pod annotations. GPU Fractioning Operator reads those annotations and configures the assigned GPUs to apply the workload’s memory limits and compute mode:

Annotation

Meaning

nvidia.com/container.<name>.gpu-memory.request

Guaranteed GPU memory

nvidia.com/container.<name>.gpu-memory.limit

Maximum the container may grow into

nvidia.com/container.<name>.gpu-compute.mode

time-slicing (default) or sm-sharing

nvidia.com/container.<name>.gpus.devices

Which GPUs the container was assigned

Table 1: Per-container Pod annotations that GPU Fractioning Operator reads to enforce a GPU fraction

Any Kubernetes scheduler that can write these annotations can enforce GPU fractions with CUDA. The scheduler still has its own job: choosing a GPU with enough free memory and never mixing compute modes on one GPU. 

Using GPU Fractioning with KAI Scheduler

KAI Scheduler is the first scheduler integrated with gpu-fractioning. Starting with v0.18.0, KAI Scheduler has a GPU-sharing mode called NvFractions. KAI Scheduler picks which slice of which GPU each workload gets and writes the annotations (see Table 1, above), and gpu-fractioning enforces them on the node. 

KAI Scheduler&#8217;s other sharing modes stay available, and administrators choose one per cluster. It can be enabled when KAI is installed:

helm upgrade -i kai-scheduler oci://ghcr.io/kai-scheduler/kai-scheduler/kai-scheduler \
 -n kai-scheduler --create-namespace \
 --set global.nvFractions.set=true

This also installs gpu-fractioning as a dependency. From then on, you describe a fractional workload with Pod annotations. 

There are four important annotations that answer four questions:

1. How much memory is needed 
2. How far the workload may grow
3. How compute is shared
4. How many GPUs it spans

How much memory: The request

There are two ways to request memory: 

1. As an absolute size: Use the per-container NVIDIA annotation and standard Kubernetes units:

The container name (app) is part of the key, so it always targets the right container.

2. As a portion of a GPU by using KAI Scheduler&#8217;s existing annotation:

gpu-fraction: "0.5"

How far it may grow: The limit

This ability is new in KAI Scheduler. A workload can declare a guaranteed minimum (the request) and a maximum it may burst into when memory is free. Which limit annotation you use depends on how you wrote the request:

Request Type

Annotation

Example

Absolute Size

nvidia.com/container.<c>.gpu-memory.limit

“80Gi”

A Portion 

kai.scheduler/container.<c>.gpu-memory.portion.limit

“0.8”

Table 2: Which limit annotation to use for each type of memory request

The limit is optional. If it is omitted, the limit equals the request and the workload is capped at exactly what it asked for. A portion limit must be greater than the gpu-fraction and less than 1.

How compute is shared: Time sharing or sm-sharing

 
 

 
 
Figure 1. Time-slicing divides the GPU&#8217;s time. SM-sharing divides its streaming multiprocessors (sm)

Compute can now be divided. Call n the number of workloads sharing a GPU: either way each gets roughly 1/n of the compute, and what differs is whether they take turns or run together.

Time-slicing is serial: Workloads take turns on the whole GPU, and when every one of them uses its full slice each gets about 1/n of the time. Time left unused by one workload is shared equally between the others. This is the default. Each workload runs in its own error domain, i.e. full error isolation.

SM-sharing is parallel: The GPU&#8217;s streaming multiprocessors (SMs) are split between workloads and all run at once, continuously. Nothing is carved out in advance. The GPU hardware allocates and releases SMs as workloads need them. When every workload is busy the split settles at roughly 1/n; when one goes quiet its SMs go to the others, and a single active workload can use them all. In this mode, workloads share a single error domain. 

Compute mode is now explicit and can be set per container:

nvidia.com/container.app.gpu-compute.mode: "sm-sharing" # or "time-slicing"

A shared GPU runs one compute mode at a time, so KAI Scheduler never places a time-slicing workload and an sm-sharing workload on the same GPU. KAI Scheduler tracks this per GPU, not per node, so one node can host both modes on different GPUs.

How many GPUs are utilized

To get fractional capacity on several devices, add:

gpu-fraction-num-devices: "4"

The request applies to each device. A 40Gi request with four devices gets 40Gi on each of four GPUs.

Putting it together: Examples of GPU fractioning

An absolute size with room to burst on four GPUs with SM-sharing:

apiVersion: v1
kind: Pod
metadata:
 name: inference
 labels:
 kai.scheduler/queue: default-queue
 annotations:
 nvidia.com/container.app.gpu-memory.request: "40Gi"
 nvidia.com/container.app.gpu-memory.limit: "60Gi" # optional
 nvidia.com/container.app.gpu-compute.mode: "sm-sharing" # optional, default time-slicing
 gpu-fraction-num-devices: "4" # optional, default 1
spec:
 schedulerName: kai-scheduler
 containers:
 - name: app
 image: nvcr.io/nvidia/cuda:13.0.2-base-ubuntu24.04

This is an inference server split across four GPUs that needs a guaranteed 40Gi on each GPU, can use up to 60Gi when neighbors are idle, and runs alongside other workloads instead of waiting its turn. SM-sharing puts the workloads in one error domain, so use it for workloads you trust to run together.

Half a GPU that may grow to 80% on two GPUs with time slicing (default):

metadata:
 annotations:
 gpu-fraction: "0.5"
 gpu-fraction.limit: "0.8" # optional
 nvidia.com/container.app.gpu-compute.mode: "time-slicing" # optional
 gpu-fraction-num-devices: "2" # optional
spec:
 schedulerName: kai-scheduler
 containers:
 - name: app

This is an example for a development or batch job, such as notebooks or small fine-tuning runs, that need a guaranteed half of each of two GPUs and can grow to 80% when memory is free. Time-slicing gives each workload its own error domain, so a crash in one job doesn&#8217;t affect its neighbors. Running nvidia-smi in the container should show two GPUs, each with this workload&#8217;s fractional memory share.

Getting started

KAI Scheduler and the GPU Fractioning Operator are both on GitHub under the KAI Scheduler organization, with installation and configuration instructions for all three sharing mechanisms (See admin and user guides). Join the Slack channel or bi-weekly community meetings to ask your questions and contribute.

For more information about CUDA 13.4, refer to the announcement.

You can also get involved during KubeCon + CloudNativeCon NA 2026 in Salt Lake City, Utah, Nov. 9-12. 

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Data Center / Cloud | Developer Tools & Techniques | MLOps | Cloud Services | CUDA | Intermediate Technical | Announcement | Tutorial | Cloud Networking | DSX | Kubernetes | Open Source | Software-Defined Data Center 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Ekin Karabulut
 
 

 
 Ekin Karabulut is a data scientist and developer advocate previously at Run:ai, now at NVIDIA, exploring the efficient usage of large models in different production scenarios. Previously she worked on privacy implications of federated learning, focused on distributed training techniques and got fascinated by inefficiencies in GPU usage in research and industry settings. She established the AI Infrastructure Club and is based in Munich, Germany.
 
 
 

 
 View all posts by Ekin Karabulut

 
 

 

 

 

 

 
 

 

 
 About David Lifshitz
 
 

 
 David Lifshitz is a senior software engineer at NVIDIA, specializing in Kubernetes scheduling and GPU resource management for AI workloads. He is a maintainer of KAI Scheduler, an open-source CNCF Sandbox project that optimizes GPU resource allocation for AI and machine learning workloads. Previously at Run:ai, David helped develop the scheduling technology that powers the NVIDIA Run:ai platform. Drawing on his background in backend engineering, he focuses on building scalable systems that make efficient use of shared compute resources.
 
 
 

 
 View all posts by David Lifshitz

 
 

 

 

 

 

 
 

 

 
 About Hagay Sharon
 
 

 
 Hagay Sharon is a product manager with over two decades of experience, both in senior R&D and product management roles in areas of Networking, Cyber Security, and AI/ML products. Hagay joined NVIDIA as part of the Run:ai acquisition, where he serves as the product manager of Run:ai/KAI Scheduler, and Core GPU sharing areas. Hagay specializes in advanced Kubernetes AI scheduling, AI resources management, and GPU sharing technologies such as Run:ai fractions and SWAP technologies. His focus is on building sophisticated technological capabilities into the Run:ai/KAI product, turning them into end-user usable solutions and features.
 
 
 

 
 View all posts by Hagay Sharon

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 CUDA Toolkit 13.4 Adds Windows on Arm Support and Greater Control over Shared GPUs
 

 

 

 
 CUDA Toolkit 13.4 Adds Windows on Arm Support and Greater Control over Shared GPUs
 
 

 

 

 
 

 

 

 

 How to Run Isolated Tenant Kubernetes Clusters on Shared GPU Infrastructure
 

 

 

 
 How to Run Isolated Tenant Kubernetes Clusters on Shared GPU Infrastructure
 
 

 

 

 
 

 

 

 

 Streamline AI Infrastructure with NVIDIA Run:ai on Microsoft Azure
 

 

 

 
 Streamline AI Infrastructure with NVIDIA Run:ai on Microsoft Azure
 
 

 

 

 
 

 

 

 

 Practical Tips for Preventing GPU Fragmentation for Volcano Scheduler
 

 

 

 
 Practical Tips for Preventing GPU Fragmentation for Volcano Scheduler
 
 

 

 

 
 

 

 

 

 Improving GPU Utilization in Kubernetes
 

 

 

 
 Improving GPU Utilization in Kubernetes
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Tackling GPU Bottlenecks in Plane-Wave DFT with K-Point Batching and Mixed Precision
 

 

 

 
 Tackling GPU Bottlenecks in Plane-Wave DFT with K-Point Batching and Mixed Precision
 
 

 

 

 
 

 

 

 

 NVIDIA Vera Rubin NVL72 Achieves up to 2x Blackwell Ultra Performance in MLPerf Training v6.1
 

 

 

 
 NVIDIA Vera Rubin NVL72 Achieves up to 2x Blackwell Ultra Performance in MLPerf Training v6.1
 
 

 

 

 
 

 

 

 

 Agent Substrate: Advancing Kubernetes for Agents at Scale
 

 

 

 
 Agent Substrate: Advancing Kubernetes for Agents at Scale
 
 

 

 

 
 

 

 

 

 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 

 

 

 
 How NVIDIA Minerva Turns Telemetry Chaos Into Peak GPU Yield
 
 

 

 

 
 

 

 

 

 How SWE-Serve Exposes the Gap Between Local Tests and Live Serving
 

 

 

 
 How SWE-Serve Exposes the Gap Between Local Tests and Live Serving
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
