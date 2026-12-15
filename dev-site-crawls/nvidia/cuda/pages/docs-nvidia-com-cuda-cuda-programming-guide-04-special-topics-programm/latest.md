4.5. Programmatic Dependent Launch and Synchronization &#8212; CUDA Programming Guide
 
 
 
 
 
 
 
 
 

 

 

 

 

 

 

 
 
 
 
 

 
 
 
 
 
 
 
 
 
 

 

 

 

 

 

 
 
 
 

 

 
 
 

 
 
 
Skip to main content

 
 

 
 
 Back to top

 
 
 

 
 
 Ctrl+K

 

 

 

 
 

 
 
 
 
 
 

 
 

 
 
 

 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
CUDA Programming Guide

 

 
 

 
 

 
 

 
 

 

 
 

 
 v13.5 |
 
 

 
 

 
 PDF
 
 

 
 

 
 |
 
 

 
 

 
 Archive
 
 

 
 

 
 

 
 
 

 
 

 

 
 Search
 Ctrl+K

 

 
 
 

 
 
 

 
 

 
 

 
 
 

 
 Search
 Ctrl+K

 

 

 
 
 
 
 

 

 

 

 

 
 
 
 
 

 

 
 
 

 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
CUDA Programming Guide

 

 
 

 
 
 

 
 
 
 

 

 
 

 
 v13.5 |
 
 

 
 

 
 PDF
 
 

 
 

 
 |
 
 

 
 

 
 Archive
 
 

 
 

 
 
 

 
 
 
 

 
 

 
 
 

 
 

 
 

 
 

 

 
Table of Contents

 

CUDA Programming Guide

1. Introduction to CUDA

1.1. Introduction

1.2. Programming Model

1.3. The CUDA platform

2. Programming GPUs in CUDA

2.1. Intro to CUDA C++

2.2. Intro to CUDA Python

2.3. Writing SIMT Kernels

2.4. Writing Tile Kernels

2.5. Asynchronous Execution

2.6. Unified and System Memory

2.7. NVCC: The NVIDIA CUDA Compiler

3. Advanced CUDA

3.1. Advanced CUDA APIs and Features

3.2. Advanced Kernel Programming

3.3. The CUDA Driver API

3.4. Programming Systems with Multiple GPUs

3.5. A Tour of CUDA Features

4. CUDA Features

4.1. Unified Memory

4.2. CUDA Graphs

4.3. Stream-Ordered Memory Allocator

4.4. Cooperative Groups

4.5. Programmatic Dependent Launch and Synchronization

4.6. Fine-Grained Synchronization

4.7. Green Contexts

4.8. Locality Domains

4.9. Lazy Loading

4.10. Error Log Management

4.11. Asynchronous Barriers

4.12. Pipelines

4.13. Asynchronous Data Copies

4.14. Work Stealing with Cluster Launch Control

4.15. L2 Cache Control

4.16. Memory Synchronization Domains

4.17. Interprocess Communication

4.18. Virtual Memory Management

4.19. Compute Fabric Transport

4.20. Extended GPU Memory

4.21. CUDA Dynamic Parallelism

4.22. CUDA Interoperability with APIs

4.23. Driver Entry Point Access

5. Technical Appendices

5.1. Compute Capabilities

5.2. CUDA Environment Variables

5.3. C++ Language Support

5.4. C/C++ Language Extensions

5.5. Improving CUDA Compilation Time

5.6. Floating-Point Computation

5.7. Device-Callable APIs and Intrinsics

5.8. CUDA C++ Memory Model

5.9. CUDA C++ Execution model

6. Notices

 

 
 
 

 

 

 
 

 
 
 

 

 
 

 
 

 
 

 

 
 

 
 
 
 

 
 
CUDA Programming Guide

 
 
 
4. CUDA Features

 
 
4.5. Programmatic Dependent Launch and Synchronization

 

 
 

 
 
 

 
 

 

 Is this page helpful?
 

 
 

 

 
 
 
 

 

 
 

4.5. Programmatic Dependent Launch and Synchronization#

The Programmatic Dependent Launch mechanism allows for a dependent secondary kernel
to launch before the primary kernel it depends on in the same CUDA stream has finished executing.
Available starting with devices of compute capability 9.0, this technique can provide performance
benefits when the secondary kernel can complete significant work that does not depend on the results of the primary kernel.

4.5.1. Background#

A CUDA application utilizes the GPU by launching and executing multiple kernels on it.
A typical GPU activity timeline is shown in Figure 42.

Figure 42 GPU activity timeline#

Here, secondary_kernel is launched after primary_kernel finishes its execution.
Serialized execution is usually necessary because secondary_kernel depends on result data
produced by primary_kernel. If secondary_kernel has no dependency on primary_kernel,
both of them can be launched concurrently by using CUDA Streams.
Even if secondary_kernel is dependent on primary_kernel, there is some potential for
concurrent execution. For example, almost all the kernels have
some sort of preamble section during which tasks such as zeroing buffers or loading
constant values are performed.

Figure 43 Preamble section of secondary_kernel#

Figure 43 demonstrates the portion of secondary_kernel that could
be executed concurrently without impacting the application.
Note that concurrent launch also allows us to hide the launch latency of secondary_kernel behind
the execution of primary_kernel.

Figure 44 Concurrent execution of primary_kernel and secondary_kernel#

The concurrent launch and execution of secondary_kernel shown in Figure 44 is
achievable using Programmatic Dependent Launch.

Programmatic Dependent Launch introduces changes to the CUDA kernel launch APIs as explained in following section.
These APIs require at least compute capability 9.0 to provide overlapping execution.

4.5.2. API Description#

In Programmatic Dependent Launch, a primary and a secondary kernel are launched in the same CUDA stream.
The primary kernel should execute cudaTriggerProgrammaticLaunchCompletion with all thread blocks when
it’s ready for the secondary kernel to launch. The secondary kernel must be launched using the extensible launch API as shown.

__global__ void primary_kernel() {
 // Initial work that should finish before starting secondary kernel

 // Trigger the secondary kernel
 cudaTriggerProgrammaticLaunchCompletion();

 // Work that can coincide with the secondary kernel
}

__global__ void secondary_kernel()
{
 // Independent work

 // Will block until all primary kernels the secondary kernel is dependent on have completed and flushed results to global memory
 cudaGridDependencySynchronize();

 // Dependent work
}

cudaLaunchAttribute attribute[1];
attribute[0].id = cudaLaunchAttributeProgrammaticStreamSerialization;
attribute[0].val.programmaticStreamSerializationAllowed = 1;
configSecondary.attrs = attribute;
configSecondary.numAttrs = 1;

primary_kernel<<<grid_dim, block_dim, 0, stream>>>();
cudaLaunchKernelEx(&configSecondary, secondary_kernel);

When the secondary kernel is launched using the cudaLaunchAttributeProgrammaticStreamSerialization attribute,
the CUDA driver is safe to launch the secondary kernel early and not wait on the
completion and memory flush of the primary before launching the secondary.

The CUDA driver can launch the secondary kernel when all primary thread blocks have launched and executed
cudaTriggerProgrammaticLaunchCompletion.
If the primary kernel doesn’t execute the trigger, it implicitly occurs after
all thread blocks in the primary kernel exit.

In either case, the secondary thread blocks might launch
before data written by the primary kernel is visible. As such, when the secondary kernel is configured with Programmatic Dependent Launch,
it must always use cudaGridDependencySynchronize
or other means to verify that the result data from the primary is available.
When fine-grained synchronization is used to do so, the secondary kernel is still launched
with Programmatic Dependent Launch and still calls cudaGridDependencySynchronize, but it checks the produced data
for a sentinel value before that call. It can therefore consume each part of the data as soon as that part is written, before it calls
cudaGridDependencySynchronize, instead of waiting for the entire primary grid.

Please note that these methods provide the opportunity for the primary and secondary kernels to execute concurrently, however
this behavior is opportunistic and not guaranteed to lead to concurrent kernel execution.
Reliance on concurrent execution in this manner is unsafe and can lead to deadlock.

4.5.3. Use in CUDA Graphs#

Programmatic Dependent Launch can be used in CUDA Graphs via stream capture or
directly via edge data. To program this feature in a CUDA Graph with edge data, use a cudaGraphDependencyType
value of cudaGraphDependencyTypeProgrammatic on an edge connecting two kernel nodes. This edge type makes the upstream kernel
visible to a cudaGridDependencySynchronize() in the downstream kernel. This type must be used with an outgoing port of
either cudaGraphKernelNodePortLaunchCompletion or cudaGraphKernelNodePortProgrammatic.

The resulting graph equivalents for stream capture are as follows:

Stream code (abbreviated)

Resulting graph edge

cudaLaunchAttribute attribute;
attribute.id = cudaLaunchAttributeProgrammaticStreamSerialization;
attribute.val.programmaticStreamSerializationAllowed = 1;

cudaGraphEdgeData edgeData;
edgeData.type = cudaGraphDependencyTypeProgrammatic;
edgeData.from_port = cudaGraphKernelNodePortProgrammatic;

cudaLaunchAttribute attribute;
attribute.id = cudaLaunchAttributeProgrammaticEvent;
attribute.val.programmaticEvent.triggerAtBlockStart = 0;

cudaGraphEdgeData edgeData;
edgeData.type = cudaGraphDependencyTypeProgrammatic;
edgeData.from_port = cudaGraphKernelNodePortProgrammatic;

cudaLaunchAttribute attribute;
attribute.id = cudaLaunchAttributeProgrammaticEvent;
attribute.val.programmaticEvent.triggerAtBlockStart = 1;

cudaGraphEdgeData edgeData;
edgeData.type = cudaGraphDependencyTypeProgrammatic;
edgeData.from_port = cudaGraphKernelNodePortLaunchCompletion;

 

 
 
 
 
 
 

 

 
 
 

 
previous

 
4.4. Cooperative Groups

 

 
 
 

 
next

 
4.6. Fine-Grained Synchronization

 

 
 

 

 
 

 
 

 
 
 

 

 On this page
 

 

 

4.5.1. Background

4.5.2. API Description

4.5.3. Use in CUDA Graphs

 

 
 

 

 

 
 

 
 

 

 

 

 
 

 

 
 

 
 

 
 

 
 

 
 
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
 
 
 

 
 

 

 
 Copyright © 2007-2026, NVIDIA Corporation & affiliates. All rights reserved.
 

 
 

 
 

 Last updated on Oct 31, 2026.
