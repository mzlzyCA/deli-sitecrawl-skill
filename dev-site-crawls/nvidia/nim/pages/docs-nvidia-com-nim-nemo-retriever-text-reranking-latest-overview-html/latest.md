Overview of NVIDIA NeMo Retriever Reranking NIM &#8212; NeMo Retriever Reranking NIM
 
 
 
 
 
 
 
 
 

 

 

 

 

 

 

 

 
 
 
 
 

 
 
 
 
 
 
 
 
 
 
 
 

 

 

 

 

 

 
 
 
 

 

 
 
 

 
 
 
Skip to main content

 
 

 
 
 Back to top

 
 
 

 
 
 Ctrl+K

 

 

 

 
 

 
 
 
 
 
 

 
 

 
 
 

 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
NeMo Retriever Reranking NIM

 

 
 

 
 

 
 

 
 

 
 Choose version 
 
 
 

 
 

 
 

 
 
 

 
 

 

 
 Search
 Ctrl+K

 

 
 
 

 
 
 

 
 

 
 

 
 
 

 
 Search
 Ctrl+K

 

 

 
 
 
 
 

 

 

 

 

 
 
 
 
 

 

 
 
 

 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
NeMo Retriever Reranking NIM

 

 
 

 
 
 

 
 
 
 

 
 Choose version 
 
 
 

 
 

 
 
 

 
 
 
 

 
 

 
 
 

 
 

 
 

 
 

 

 
Table of Contents

 

Reranking NIM

Overview

Release Notes

Support Matrix

Performance and Memory

Get Started

Get Started

Configure

Deploy on Kubernetes

User Guide

Custom Model Artifact Support

LangChain Playbook

Observability

Optimization

Security

Troubleshoot

Use Reranking NIM

API Usage Examples (OpenAPI)

API Usage Examples (gRPC)

Reference

API Reference (OpenAPI)

API Reference (gRPC)

Environment Variables

Helm Chart Parameters

Notices

Governing Terms

 

 
 
 

 

 

 
 

 
 
 

 

 
 

 
 

 
 

 

 
 

 
 
 
 

 
Overview of NVIDIA NeMo Retriever Reranking NIM

 

 
 

 
 
 

 
 

 

 Is this page helpful?
 

 
 

 

 
 
 
 

 

 
 

Overview of NVIDIA NeMo Retriever Reranking NIM#

The NVIDIA NeMo Retriever Reranking API provide easy access to state-of-the-art models that are foundational building blocks for enterprise semantic search applications, delivering accurate answers quickly at scale. Developers can use these APIs to create robust copilots, chatbots, and AI assistants from start to finish. NeMo Retriever Reranking models are built on the NVIDIA software platform, incorporating CUDA to offer out-of-the-box GPU acceleration.

Nemotron models are a core part of the NVIDIA Agent Knowledge Foundation, helping agents retrieve the right evidence from unstructured enterprise data. For more information, refer to NVIDIA Agent Toolkit announcement.

The following NeMo Retriever microservices provide superior natural language processing and understanding, boosting retrieval performance:

NeMo Retriever Embedding NIM - Boosts question-answering retrieval performance, providing high-quality embeddings for many downstream NLP tasks.

NeMo Retriever Reranking NIM - Enhances the retrieval performance further with a fine-tuned reranker, finding the most relevant passages to provide as context when querying an LLM.

The Latest Release#

Put the most relevant evidence in front of your agents.
Nemotron Rerank 2.4 brings the Nemotron 3.5 Rerank 8B model into a GPU-accelerated NIM,
helping teams refine retrieved results across text and visually rich documents before passing context to enterprise agentic applications.

Release 2.4 includes the following:

Multimodal reranking for enterprise documents: the Nemotron 3.5 Rerank 8B model scores text passages, page images, or both, including pages with tables, charts, and infographics.

Multilingual by design, for global search and RAG experiences.

Long context: the model supports up to 32,768 tokens for each query and passage pair.

Flexible integration: an OpenAI-compatible HTTP API and a KServe V2 gRPC API, with FP16 inference on nine NVIDIA GPUs, including NVIDIA GB10 (DGX Spark).

For details, refer to Release Notes for NVIDIA NeMo Retriever Reranking NIM.

NeMo Retriever Reranking NIM#

NVIDIA NeMo Retriever Reranking NIM (Reranking NIM) reorders citations by how well they match a query. This is a key step in the retrieval process, especially when the retrieval pipeline involves citations from different datastores that each have their own algorithms for measuring similarity.

Architecture#

The following diagram shows how the NeMo Retriever Reranking API can help a question-answering RAG application find the most relevant data in an enterprise setting.

Each NeMo Retriever Reranking NIM packages a reranking model, such as nvidia/Nemotron-3.5-Rerank-1B-BF16, into a Docker container image and exposes ranking APIs that can be integrated into retrieval and RAG pipelines. The Nemotron 3.5 Rerank models score a text query against text-only, image-only, or text-and-image passages, so applications can rerank document pages, slides, screenshots, and passages that include visual evidence. For more information about the supported models, refer to Support Matrix.

All NeMo Retriever Reranking NIM Docker containers expose an HTTP API and a KServe V2 gRPC API.
For details, refer to API Usage Examples (OpenAPI) for NVIDIA NeMo Retriever Reranking NIM, API Usage Examples (gRPC) for NVIDIA NeMo Retriever Reranking NIM, and API Reference (OpenAPI) for NVIDIA NeMo Retriever Reranking NIM.

Note

For VLM reranking requests, the query is always text. Images are provided on passages.

Custom Model Artifacts#

Model artifacts typically consist of a framework, architecture, and weights.
As long as the framework and architecture match a supported model, you can use your own custom weights.

Starting with release 2.5, you can use your own model weights, such as a fine-tuned checkpoint, if they are compatible with a model listed in Support Matrix.
Mount a Hugging Face-style safetensors model directory at the model path in the container, and the NIM checks the checkpoint for compatibility at startup.
For details, refer to Custom Model Artifact Support in NVIDIA NeMo Retriever Reranking NIM.

Enterprise-Ready Features#

The Reranking NIM comes with enterprise-ready features, such as a high-performance inference server, flexible integration, and enterprise-grade security.

High Performance – The Reranking NIM is optimized for high-performance deep learning inference on NVIDIA GPUs.

Scalable Deployment – The Reranking NIM seamlessly scales from a few users to millions.

Flexible Integration – The Reranking NIM can be easily incorporated into existing data pipelines and applications. Developers are provided with an OpenAI-compatible API in addition to custom NVIDIA extensions.

Enterprise-Grade Security – The Reranking NIM comes with security features such as the use of safetensors, continuous patching of CVEs, and constant monitoring with our internal penetration tests.

Trade-Offs#

Reranking is essential in hybrid retrieval situations, as it helps to combine results from different sources of data when there is no easy way to merge them. In a hybrid pipeline with multiple sources of retrieved documents, this becomes evident as a dense nearest neighbor search uses a score like cosine similarity, whereas a sparse retriever like Elasticsearch might use BM25 scores. Given the disparity in scoring scales, a simple reordering based on them alone is not enough to ensure optimal relevance.

Pipeline

Avg recall&#64;5

Dense

0.5699

Dense + Reranking

0.7070

Dense + Sparse

0.5856

Dense + Sparse + Reranking

0.7137

The preceding table shows that reranking improves recall not only when combining data sources, but also when you use a single datastore. For those experiments, the datastores have a top_k of 100. Ave recall&#64;5 is an average of scores across FiQA, HotpotQA, BEIR, NQ, and TechQA.

In exchange for that improvement, the trade-off is increased cost and latency. For latency and throughput measurements on each supported GPU, refer to Performance and Memory for NVIDIA NeMo Retriever Reranking NIM.

Related Topics#

Get Started With NVIDIA NeMo Retriever Reranking NIM

Deploy NVIDIA NeMo Retriever Reranking NIM on Kubernetes

NeMo Retriever Embedding NIM

Object Detection NIM

Image OCR NIM (NeMo Retriever OCR)

Nemotron Parse NIM

 

 
 
 
 
 
 

 

 
 
 

 
previous

 
NIM for Reranking

 

 
 
 

 
next

 
Release Notes for NVIDIA NeMo Retriever Reranking NIM

 

 
 

 

 
 

 
 

 
 
 

 

 On this page
 

 

 

The Latest Release

NeMo Retriever Reranking NIM

Architecture

Custom Model Artifacts

Enterprise-Ready Features

Trade-Offs

Related Topics

 

 
 

 

 

 
 

 
 

 

 

 

 
 

 

 
 

 
 

 
 

 
 

 
 
 Privacy Policy
 | 
 
 
 
 Your Privacy Choices
 | 
 
 
 
 Terms of Service
 | 
 
 
 
 Accessibility
 | 
 
 
 
 Corporate Policies
 | 
 
 
 
 Product Security
 | 
 
 
 
 Contact
 
 
 

 
 

 

 
 Copyright © 2024-2026, NVIDIA Corporation.
 

 
 

 
 

 Last updated on Dec 10, 2026.
