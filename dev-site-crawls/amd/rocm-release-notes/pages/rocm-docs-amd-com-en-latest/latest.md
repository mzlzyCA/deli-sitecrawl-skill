AMD ROCm &#8212; AMD ROCm 10.2.0
 
 
 
 
 
 
 

 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
 
 

 

 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 

 

 

 

 

 

 
 
 
 

 
 
 
Skip to main content

 
 

 
 
 Back to top

 
 
 
 
 
 
 
 

 

 

 
 
 Ctrl+K

 

 

 

 
 

 

 

 

 

 
 
 
 
 
 
 
 
 
 
 

 
 
 
 ROCm&#8482; Core SDK 10.2.0
 

 Version List
 

 

 

 

 
 

 

 

 
 

 

 
 

 
 Core SDK
 
 

 
 

 
 AI Ecosystem
 
 

 
 

 
 GPU Systems and Infrastructure
 
 

 
 

 
 Toolkits
 

 
 
AMD Data Science

 
 
AMD Finance

 
 
AMD Life Science

 
 
AMD LLM Extension

 
 
AMD Simulation

 
 

 
 

 
 

 
 ROCm.AI
 

 
 
AMD Skills

 
 
Hyperloom

 
 
ROCm CLI

 
 

 
 

 
 

 

 

 
 

 
 Blogs
 
 

 
 

 
 Developer Hub
 
 

 
 

 

 
 

 

 

 
 

 

 

 

 
 
 
 
 
 

 

 
 

 
 
 
 
 

 
 

 

 
 
 

 
 
 
 
 
 
 
AMD ROCm 10.2.0

 

 

 

 

 

 

Release notes

Transition guide

What is ROCm?

Compatibility matrix

Install

Install ROCm

Prerequisites

Installation

Post-installation

Uninstalling

Install HPC SDK

Install ROCm with ASAN

Install ROCm using Spack

Build ROCm from source

Docker containers

Install AI frameworks

PyTorch

JAX

vLLM

SGLang

Components

ROCm Core SDK

Math and compute libraries

Composable Kernel

hipBLAS

hipBLASLt

hipCUB

hipFFT

hipRAND

hipSOLVER

hipSPARSE

hipSPARSELt

libhipcxx

MIOpen

rocBLAS

rocFFT

rocPRIM

rocRAND

rocSOLVER

rocSPARSE

rocThrust

rocWMMA

Communication libraries

RCCL

rocSHMEM

Media and vision libraries

rocDecode

rocJPEG

RPP

Storage libraries

hipFile

Threading libraries

hipThreads

Runtime and compilers

HIP

HIPIFY

LLVM

Profiling and debugging tools

ROCm Compute Profiler (rocprofiler-compute)

ROCm Systems Profiler (rocprofiler-systems)

ROCprofiler-SDK

ROCdbgapi

ROCm Debugger (ROCgdb)

ROCR Debug Agent

Control and monitoring tools

AMD SMI

ROCm Data Center Tool (RDC)

rocminfo

ROCm HPC SDK

hipTensor

rocALUTION

ROCm Extras

ROCm Validation Suite (RVS)

TransferBench

ROCm Optiq

Tutorials

AI Developer Hub

ROCm examples

Reference

AMD GPU specifications

AMD GPU architectures

MI350 microarchitecture

CDNA4 ISA reference

CDNA4 white paper

Instinct MI350 Series performance counters

MI300 microarchitecture

CDNA3 ISA reference

CDNA3 white paper

Instinct MI300 and MI200 Series performance counters

MI250 microarchitecture

CDNA2 ISA reference

CDNA2 white paper

MI100 microarchitecture

CDNA1 ISA reference

CDNA1 white paper

RDNA architecture

RDNA 4 ISA reference

RDNA 3.5 ISA reference

RDNA 3 ISA reference

RDNA 2 ISA reference

RDNA ISA reference

GCN and Vega architectures

Vega 7nm (Instinct MI50) ISA reference

Vega (Instinct MI25) ISA reference

GCN 3 ISA reference

AMD GPU system optimization

AMD Instinct GPUs

AMD MI355X

AMD MI350X

AMD MI325X

AMD MI300X

AMD MI300A

AMD MI250 / MI250X

AMD MI210

AMD MI100

AMD Radeon and Ryzen GPUs

RDNA3.5

RDNA2

Common system settings

GPU isolation techniques

BAR access limits

AMD GPU and ROCm components data types and precision support

ROCm libraries graph-safe support

AMD GPU atomics operation support

ROCm environment variables

Set the number of CUs

AMD GPU programming on ROCm

Contribute

Contributing to the ROCm documentation

ROCm documentation toolchain

Building documentation

Providing feedback about the ROCm documentation

ROCm licenses

 

 

 
 
 

 

 

 

 

 
 

 

 
 

 
 

 

 

 
 

 
 

 
 

 
 

 
 

 
 
 

 
 

 
 
 
 

 
 
 
 

 

 
 
Repository

 
 
 
 
 

 

 
 
Open issue

 
 

 
 
 
 

 
 
 
 

 

 
 
.md

 
 
 
 
 

 

 
 
.pdf

 
 

 
 

 

 
 

 
AMD ROCm

 
 

 

 
 

 

 
 

 

 
 

AMD ROCm#

ROCm is AMD’s open-source GPU computing platform: an end‑to‑end ecosystem of
compilers, runtimes, and libraries for AI, HPC, and domain‑specific workloads.
It is open source, cross‑platform (Linux and Windows), and optimized for AMD
Instinct™, AMD Radeon™, and AMD Ryzen™ AI devices.

Core SDK

The foundational libraries, runtimes, and tools for GPU computing on AMD
hardware — math and compute libraries, communication primitives, HIP runtime,
profiling and debugging tools, and more.

Install the ROCm Core SDK

ROCm 10.2.0 compatibility

Go to Core SDK docs

AI Ecosystem

Full-stack documentation and recipes to deploy AI workloads on AMD
GPUs using popular ROCm-enabled frameworks.

Deep learning frameworks

PyTorch

JAX

Inference

vLLM

SGLang

Go to AI Ecosystem docs

GPU Systems and Infrastructure

Deployment and operations guidance for AMD Instinct GPUs at scale, including
AMD GPU Driver installation, cluster management, GPU partitioning, monitoring,
virtualization, cloud deployments, and containers.

AMD GPU Driver (amdgpu)

Network Operator (Kubernetes)

Go to GPU Systems docs

Toolkits

Open-source collections of ROCm-accelerated libraries for building
high-performance domain-specific applications.

AMD Data Science

AMD Finance

AMD Life Science

AMD LLMExt

AMD Simulation

 

 

 
 
 
 
 

 

 
 

 
next

 
ROCm Core SDK 10.2.0 release notes

 

 
 

 

 
 

 
 
 
 
 
 
 

 

 

 

 

 

 

 

 

 

 
 
 

 

 

 

 

 

 

 
Terms and Conditions

 
ROCm Licenses and Disclaimers

 
Privacy

 
Trademarks

 
Supply Chain Transparency

 
Fair and Open Competition

 
UK Tax Strategy

 
Cookie Policy

 
 
Cookie Settings

 
 

 

 

 

 

 

 © 2026 Advanced Micro Devices, Inc
