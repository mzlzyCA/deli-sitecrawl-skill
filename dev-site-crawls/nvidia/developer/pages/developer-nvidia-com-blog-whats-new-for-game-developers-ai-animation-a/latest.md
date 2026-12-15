What’s New for Game Developers: AI Animation and RTX Tools | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 

 
 

 

 

 
 Content Creation / Rendering
 

 
 
 
 

English中文

 
 

 
What’s New for Game Developers: AI Animation and RTX Tools

 
 
 

 

 Nov 24, 2026
 

 

 By Phillip Singh 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

Gaijin Entertainment integrated NVIDIA DLSS 5 with 3D-Guided Neural Rendering into the Dagor Engine for War Thunder, adapting its color management pipeline to evaluate the technology in sRGB before post-processing and mapping results back to linear HDR.

NVIDIA Kimodo becomes the first AI motion-generation model integrated into Unreal Engine 5.9 Preview's guided animation framework, allowing animators to generate character motion inside Sequencer using text prompts, spline paths, and target poses.

The NVIDIA In-Game Inferencing SDK 1.8 adds hardened RTX Spark platform support, updated llama.cpp and whisper.cpp backends, Parakeet automatic speech recognition through whisper.cpp, and Vulkan priority API integration.

NVIDIA RTX Dynamic Illumination 3.2 introduces stratified low-discrepancy sampling for ReSTIR DI spatial resampling, a fallback sample feature, enhanced reservoir visualization, and RTX Spark support.

The new NVIDIA Real-Time BVH Viewer 1.0 displays live ray-tracing acceleration structures for D3D12 and Vulkan applications in a separate window with visualization modes for primitive IDs, trace time heatmaps, and geometry filters.

RTX Path Tracing 1.9 adds a nine-step introductory sample that progressively combines ReSTIR DI, SHaRC radiance caching, and DLSS Ray Reconstruction, plus performance optimizations including real-time subsampling and GPU-side acceleration-structure instance generation.

Next Steps

Read the War Thunder DLSS 5 developer interview for practical lessons on balancing lighting enhancements with art direction.

Explore the Unreal Engine 5.9 Preview release notes and Kimodo research project to understand the guided animation framework.

Download Nsight Graphics and Nsight Systems to analyze DLSS Frame Generation workloads and use agentic AI tooling for graphics development.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

This month’s NVIDIA game development updates help teams bring new graphics, animation, and local AI capabilities into their engines while balancing image quality, performance, and creative intent.

This post covers:

Developer lessons from the War Thunder NVIDIA DLSS 5 integration

NVIDIA Kimodo animation generation in Unreal Engine 5.9 Preview

NVIDIA In-Game Inferencing SDK 1.8 updates for RTX Spark, speech recognition, and Vulkan

NVIDIA RTX Dynamic Illumination 3.2 and RTX Path Tracing 1.9 improvements for lighting, integration, and debugging

Nsight developer tools updates for Fall of 2026

How Gaijin raised War Thunder’s realism using NVIDIA DLSS 5 with 3D-Guided Neural Rendering

In an interview, Gaijin Entertainment shares how it integrated DLSS 5 with 3D-Guided Neural Rendering into War Thunder’s Dagor Engine while preserving the game’s established visual identity. The team explains how it adapted its color management pipeline to evaluate DLSS 5 in sRGB before post-processing and UI, then map the results back to linear HDR, saying “DLSS 5 delivers improved highlights and shadows while introducing a new level of microcontrast that we simply haven’t been able to achieve before. The result is a more natural, lifelike image, with finer detail and a stronger sense of realism.”

The team also discusses tuning DLSS 5 against its reference look to preserve vehicle markings, surface wear, and material properties, as well as evaluating image quality and performance separately across air, ground, and naval combat. The interview offers developers practical lessons on balancing lighting and material enhancements with their game’s art direction, with ON/OFF comparisons highlighting rainy, overcast scenes.

Read the full War Thunder interview.

NVIDIA Kimodo is the first model in Unreal Engine 5.9’s guided animation framework

 
 

 
 
Figure 2. NVIDIA Kimodo generates character motion inside Unreal Engine 5.9 Preview’s Sequencer. Animation courtesy of Epic Games

Kimodo brings its animation research into Unreal Engine 5.9 Preview, which introduces a guided animation framework and a set of Sequencer tools that help animators work directly with AI motion-generation models. Kimodo is the first model integrated with it, enabling animators to generate character motion right inside Sequencer. The integration pairs GPU-accelerated motion generation with the familiar timeline editor workflow. 

Animators can describe a motion with a text prompt, draw a spline path for the character to follow, and set target poses at specific frames. The model generates motion that follows these constraints, so teams decide where characters move and how they pose at key moments, bringing creative control into the animation. 

Explore the Unreal Engine 5.9 Preview release notes and the Kimodo research project.

NVIDIA In-Game Inferencing SDK 1.8 expands platform and model support

The NVIDIA In-Game Inferencing SDK helps developers integrate NVIDIA ACE on-device. ACE is a suite of AI technologies designed to help middleware and game developers build knowledgeable, actionable, and conversational in-game characters. The SDK supports multiple inference backends across GPU and CPU hardware, giving teams a common interface for running AI alongside game graphics.

Version 1.8 focuses on platform support and the inference components used in language and speech workflows. Key updates include:

RTX Spark: Hardened platform support for developers building applications

Updated inference backends: Newer llama.cpp and whisper.cpp versions

Expanded speech recognition: Support for the Parakeet automatic speech recognition (ASR) model through whisper.cpp

Vulkan integration: Added support for the Vulkan priority API

Additional bug fixes across the SDK.

 
 

 
 
Figure 3. The NvIGI SDK brings core and helper plugins, unified APIs, and local execution together to run NVIDIA ACE AI models on a local PC

Explore the NVIDIA In-Game Inferencing SDK.

NVIDIA RTX Dynamic Illumination 3.2 adds sampling improvements and reservoir debugging tools

RTX Dynamic Illumination 3.2 is available on GitHub with updates for developers integrating ReSTIR lighting into their renderers. The release adds new sampling options for ReSTIR DI, adds RTX Spark support, and expands the tools used to inspect lighting reservoirs.

Release highlights include:

Stratified low-discrepancy sampling for ReSTIR DI spatial resampling

A fallback sample feature for ReSTIR DI

Enhanced reservoir visualization for direct illumination, global illumination, and path tracing, giving developers more ways to inspect the samples used by each technique

RTX Spark support

Updated Donut and NVRHI components, along with bug fixes

Explore the RTXDI SDK and samples on GitHub.

NVIDIA Real-Time BVH Viewer 1.0 brings live acceleration structure inspection to D3D12 and Vulkan

 
 

 
 
Figure 4. NVIDIA Real-Time BVH Viewer displays a running scene’s ray tracing geometry in a separate window, with controls for inspecting acceleration structures

NVIDIA Real-Time BVH Viewer 1.0 is now available on GitHub. The utility shows ray tracing acceleration structures while a game or renderer is running. It helps developers understand TLAS and BLAS contents, validate acceleration structure updates, and debug geometry-related ray tracing issues.

The viewer integrates at the graphics API level through Direct3D 12 and Vulkan libraries. Developers send acceleration structure builds, copies, queue submissions, and frame boundaries to the viewer, which displays the results in a separate window. Separate windows with its own camera allows it to inspect TLAS independently from the in-game camera.

To inspect an existing title without changing its code, developers can use the included sampler. It attaches the viewer to a running D3D12 or Vulkan process and serves as an integration sample.

Release highlights include:

Visualization modes for primitive, geometry, instance, and cluster IDs, BLAS addresses, instance masks and flags, and acceleration structure update state

Per-pixel trace time heatmaps that show which parts of a scene cost the most to trace

Support for various geometry filters: flags, types and ray culling

Support for Clustered geometry in D3D12

Vendor-agnostic integration with optional vendor-specific paths, plus builds for Windows x64 and RTX Spark

Access the BVH Viewer on github and download the v1.0.0 release.

RTX Path Tracing 1.9 adds an introductory sample and SHaRC integration

 
 

 
 
Figure 5. Step 8 of the RTX Path Tracing Intro Sample combines ReSTIR DI, SHaRC, and DLSS Ray Reconstruction in a nighttime café scene

NVIDIA RTX Path Tracing 1.9 gives developers a more accessible starting point for adding ray-traced lighting and studying a real-time path tracing pipeline.

The intro sample uses a hybrid deferred renderer to introduce lighting features one at a time across nine selectable steps. Developers can progress from image-based lighting and screen-space effects to ReSTIR DI, path-traced indirect lighting, and SHaRC radiance caching.

SHaRC is also integrated into the main real-time path tracer and enabled by default, providing additional indirect-lighting information to DLSS Ray Reconstruction. Other updates include:

RTX Spark support

Performance optimizations including real-time subsampling, overlapping DLSS Ray Reconstruction with the next frame’s path tracing, and GPU-side acceleration-structure instance generation

Expanded NEE-AT light sampling support for up to two million lights and clustering of emissive triangles into light levels of detail

A new design document describing the real-time path tracing pipeline, plus updated dependencies, fixes, and rendering improvements

Read the RTX Path Tracing 1.9 release notes and explore the Intro Sample.

RTX Global Illumination 2.9 adds improved diffuse GI sample and SER support

Release highlights for NVIDIA RTX Global Illumination 2.9 include:

A new IndirectDiffuse sample introducing a deferred renderer that uses NRC or SHaRC for indirect diffuse illumination, complete with shadow mapping, sky lighting, and visualization modes

Shader Execution Reordering (SER) support for Direct3D 12 (Shader Model 6.9) and Vulkan, toggleable directly from the UI

Additional bug fixes and performance enhancements

NVIDIA Nsight Graphics and Nsight Systems Introduce DLSS-FG Support, Agentic AI Tooling

Video 1. NVIDIA Nsight Graphics 2026.4 release spotlight, highlighting DLSS Frame Generation analysis and agentic AI tooling

NVIDIA Nsight Graphics 2026.4 and Nsight Systems 2026.6 introduce support for analyzing applications using DLSS Frame Generation (DLSS-FG). When integrating DLSS Frame Generation and Multi-Frame Generation into a title, it is important to understand both the work submitted by the application and the pacing of the frames presented to players. 

In Nsight Graphics, GPU Trace now displays application and presented frames on separate timeline rows, while Graphics Capture preserves the DLSS-FG workload for inspection during capture and replay. Nsight Systems distinguishes generated frames from application frames and correlates them with CPU frame ranges. DLSS-FG support in both tools requires Streamline SDK 2.12 or newer.

The new releases also introduce agentic AI tooling for graphics development. A new Nsight Graphics MCP server enables compatible AI agents to capture applications, inspect and debug captures, and analyze GPU traces. Nsight Systems includes skill files that guide AI agents in diagnosing CPU bottlenecks, frame stutter, and CPU-GPU synchronization overhead.

Download Nsight Graphics and Nsight Systems.

Resources for game developers

Check out the full list of game developer resources and stay up to date with the latest NVIDIA game development news:

Subscribe to our newsletter (select gaming as your industry)

Follow us on social: X, LinkedIn, Facebook, and YouTube

Join our Discord community

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Content Creation / Rendering | Gaming | RTX GPU | RTX Direct Illumination | RTX Global Illumination | RTX Kit | Intermediate Technical | News 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Phillip Singh
 
 

 
 Phillip Singh is a senior developer marketing manager at NVIDIA, specializing in games and consumer AI. He is dedicated to empowering the next generation of game developers through neural rendering and AI graphics technology. Phillip earned his master's in business administration from the Santa Clara University Leavey School of Business.
 
 
 

 
 View all posts by Phillip Singh

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 What's New for Game Developers: DLSS 5 with 3D-Guided Neural Rendering, NVIDIA ACE Updates, and New RTX Kit Capabilities
 

 

 

 
 What&#039;s New for Game Developers: DLSS 5 with 3D-Guided Neural Rendering, NVIDIA ACE Updates, and New RTX Kit Capabilities
 
 

 

 

 
 

 

 

 

 Build AI-Powered Games with NVIDIA DLSS 4.5, RTX, and Unreal Engine 5
 

 

 

 
 Build AI-Powered Games with NVIDIA DLSS 4.5, RTX, and Unreal Engine 5
 
 

 

 

 
 

 

 

 

 NVIDIA RTX Innovations Are Powering the Next Era of Game Development
 

 

 

 
 NVIDIA RTX Innovations Are Powering the Next Era of Game Development
 
 

 

 

 
 

 

 

 

 Generate Groundbreaking Ray-Traced Images with Next-Generation NVIDIA DLSS
 

 

 

 
 Generate Groundbreaking Ray-Traced Images with Next-Generation NVIDIA DLSS
 
 

 

 

 
 

 

 

 

 Accelerating Ultra-Realistic Game Development with NVIDIA DLSS 3 and NVIDIA RTX Path Tracing
 

 

 

 
 Accelerating Ultra-Realistic Game Development with NVIDIA DLSS 3 and NVIDIA RTX Path Tracing
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 How to Optimize NVFP4 Attention on NVIDIA RTX Blackwell Through Register Recycling
 

 

 

 
 How to Optimize NVFP4 Attention on NVIDIA RTX Blackwell Through Register Recycling
 
 

 

 

 
 

 

 

 

 Code, Test, and Deploy on One Machine with NVIDIA RTX Spark
 

 

 

 
 Code, Test, and Deploy on One Machine with NVIDIA RTX Spark
 
 

 

 

 
 

 

 

 

 Run DiffusionGemma on NVIDIA for Developer-Ready, High-Throughput Text Generation
 

 

 

 
 Run DiffusionGemma on NVIDIA for Developer-Ready, High-Throughput Text Generation
 
 

 

 

 
 

 

 

 

 How to Build, Run, and Scale High-Quality Creator Workflows in ComfyUI
 

 

 

 
 How to Build, Run, and Scale High-Quality Creator Workflows in ComfyUI
 
 

 

 

 
 

 

 

 

 Run Autonomous, Self-Evolving Agents More Safely with NVIDIA OpenShell
 

 

 

 
 Run Autonomous, Self-Evolving Agents More Safely with NVIDIA OpenShell
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
