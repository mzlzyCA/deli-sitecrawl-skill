Evaluating GPU Node Health in AI Factories with NVIDIA Health Validation | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 
 
 
 
 
 

 
Evaluating GPU Node Health in AI Factories with NVIDIA Health Validation

 
 
 

 

 Dec 08, 2026
 

 

 By Kushal Shankar and Wesley Graybill 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Health Validation provides a shared catalog of NVIDIA-authored health checks that evaluate GPU node measurements against defined thresholds.

The reference toolkit CLI collects sensor data and evaluates a node's GPU and CPU state, NVLink status, and journal-recorded Xid errors and mlx5 RDMA link outages.

A node evaluation produces a NodeVerdict with overall severity, per-check results, skipped checks, and a recommended remediation action sequence such as reset_gpu followed by service_required.

Operational workflows use the verdict to decide admission, execute remediation, and verify recovery before returning a node to service.

Organizations with existing telemetry can map their measurements to the catalog's typed measurement contract for direct evaluation without the reference toolkit.

Next Steps

Build the reference toolkit from source and evaluate one node.

Explore the NVIDIA Health Validation documentation for on-demand node assessment guidance.

Review the extension guide to add private checks to the catalog.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Before assigning a workload to a GPU node or returning a repaired node to service, it’s essential to evaluate the node’s health. A single unhealthy node can slow or interrupt an entire distributed training job, wasting GPU time and delaying results. When health checks are maintained separately in provisioning scripts, scheduler hooks, and monitoring systems, their thresholds and fault classifications can diverge as hardware generations and failure modes change.

NVIDIA Health Validation supports the health and resilience capabilities of NVIDIA DSX OS, the operating layer within the broader NVIDIA DSX AI factory platform portfolio. Its shared catalog defines NVIDIA-authored health checks and evaluates node measurements against them.

AI labs and cluster operators can use the reference toolkit command-line interface (CLI) to collect measurements through sensors and evaluate a node. Developers at cloud providers and infrastructure software companies can map data from their existing collectors to the catalog’s measurement types and use the catalog library directly.

Your workflow requirements can help guide when to evaluate a node and how to act on the results. For example, scheduler hooks can run node evaluations before or after workloads, and a repair workflow can re-evaluate a node before returning it to service.The toolkit passively evaluates one node’s reported GPU and CPU state, NVIDIA NVLink status, and journal-recorded Xid errors and mlx5 remote direct memory access (RDMA) link outages.

This post walks through how to run a node evaluation, inspect severity and check coverage, and interpret a remediation recommendation. It builds source commit 0ed4778, an unreleased main snapshot of the dsx-ai-factory/health-validation GitHub repo.

Step 1: Prepare a node for evaluation

Use a Linux GPU node with NVIDIA Grace Blackwell Superchips, such as a compute node in an NVIDIA GB200 NVL72 system. For this walkthrough, an idle node is recommended. The NVIDIA Health Validation README identifies GB200 support as validated and GB300 support as experimental. Ensure your environment meets the following system and tooling prerequisites:

Drivers and telemetry: The NVIDIA driver and NVIDIA Management Library (NVML), with Linux sysfs available for CPU collection. The default GPU power, power-limit, pstate, and throttle checks also require NVIDIA Data Center GPU Manager (DCGM) 4 (libdcgm.so.4) and a running DCGM hostengine (nv-hostengine).

Container runtime: Docker configured with the NVIDIA Container Toolkit to expose all node GPUs.

System logging: A readable systemd journal, journalctl from systemd 236 or later, and its shared-library dependencies. The host and container need compatible GNU C Library (glibc) binary interfaces.

Build and CLI tools: Git, Bash 4 or later, Bazelisk installed as bazel on PATH, and jq 1.6 or later for the JSON examples below. Bazelisk uses the checkout’s pinned Bazel 9.2.0; the build downloads its toolchains and dependencies.

Before running the toolkit, review the host-access and coverage guidance. Full-node GPU checks need visibility of all GPUs they assess; exposing only a subset can produce a misleading comparison.

Step 2: Evaluate one node

On the GB200 node, run the following commands in Bash from a fresh working directory. They check out the exact snapshot and build a Linux arm64 container image locally. Each step runs only if the preceding step succeeds. For a native binary instead, refer to the native Linux build instructions.

git clone https://github.com/dsx-ai-factory/health-validation.git &&
cd health-validation &&
git checkout --detach 0ed47789eada04f6592afcf4b8380f0ad64773dc &&
bazel build --config=release-ci \
 --platforms=//build/platforms:linux_arm64 \
 --remote_download_outputs=toplevel \
 //toolkit/cmd/health-validation:health-validation.image.tar &&
hv_image_dir=bazel-bin/toolkit/cmd/health-validation &&
docker load -i \
 "$hv_image_dir/health-validation.image.local_load/tarball.tar" &&
docker run --rm health-validation:latest version --output json

The image is loaded locally as health-validation:latest. Confirm that commit matches the checkout above and that version and catalogVersion agree. This snapshot build reports a development version. Run the matching repository wrapper from the health-validation checkout and save stdout and stderr separately. It supplies the journal and DCGM library mounts and host network/PID access needed by the checks. Set the node identifier to the host name so you can match the verdict to your inventory.

hv_exit_code=0
hv_output_ready=false
{
 hv_output_ready=true
 bash scripts/health-validation-run.sh \
 health-validation:latest \
 --node-id "$(hostname)"
} > verdict.json 2> health-validation.log || hv_exit_code=$?
printf &#039;Exit code: %s\n&#039; "$hv_exit_code"

A nonzero status can indicate a health finding or a failure before evaluation. Confirm that the current run produced a verdict before interpreting the status:

if &#x5B; "${hv_output_ready:-false}" = true ] &&
 &#x5B; "${hv_exit_code:-2}" -le 1 ] &&
 jq -e -s &#039;length == 1 and (.&#x5B;0] |
 .schema_version == "0.4" and
 (.overall_severity |
 IN("PASS", "INFO", "WARNING", "CRITICAL", "UNKNOWN")))&#039; \
 verdict.json >/dev/null; then
 printf &#039;Verdict recognized. Inspect severity and check coverage next.\n&#039;
else
 printf &#039;No recognized verdict. Check shell errors and the log.\n&#039; >&2
fi

If the run or output check fails, review the terminal errors and health-validation.log before continuing. An older verdict file is not evidence that this evaluation completed. A wrapper failure, such as missing journalctl, can exit with status 1 without producing a verdict.

For a run that produced a verdict, the CLI returns 0 for PASS, INFO, or WARNING, and 1 for CRITICAL or UNKNOWN. Exit 2 indicates that the CLI could not produce a verdict. Read the JSON for the precise severity; exit 0 alone is insufficient for an admission decision.

A valid verdict can report a collection failure. Use per-check messages and the host-access guidance to distinguish missing inputs or access from an unhealthy observation.

Step 3: Inspect severity and check coverage

Start with a summary of the NodeVerdict. The node_id should match the identifier passed to the wrapper. The counts include separate results when a check evaluates multiple GPUs. When present, the node-level recommended_action selects one complete drain sequence from the findings:

jq &#039;{
 node_id, overall_severity, recommended_action,
 executed_results: ((.check_results // &#x5B;]) | length),
 skipped_checks: ((.skipped_checks // &#x5B;]) | length)
}&#039; verdict.json

Counts and findings depend on the node, architecture, execution context, and available inputs. A skipped check is different from one that ran and found no unhealthy condition. Skipped checks do not contribute to overall_severity, so an evaluation with every check skipped can still report PASS. Confirm that the checks required by your policy ran before admitting work.

To confirm which required checks ran, list all executed check IDs and their severities:

jq &#039;.check_results&#x5B;]? |
 {check_id, severity}&#039; verdict.json

Inspect results other than PASS, including their messages, observed values, and recommendations. A missing recommendation does not mean that no intervention is needed.

jq &#039;.check_results&#x5B;]? | select(.severity != "PASS") |
 {check_id, severity, messages, observed_values,
 recommended_action}&#039; verdict.json

Then inspect skipped checks, including the reason code and human-readable detail:

jq &#039;.skipped_checks&#x5B;]? |
 {check_id, skip_reason, skip_detail}&#039; verdict.json

Treat skipped required checks as incomplete validation. The verdict schema describes the complete output contract, including optional evidence and recommendations.

Step 4: Interpret an Xid finding

NVIDIA driver Xid events illustrate why the error number alone can be insufficient. Fatal and nonfatal annotations can affect the catalog’s classification and recommendations.

The following mock-backed library replay uses one existing parser-test input, GB200 applicability, and the same pinned source snapshot as the walkthrough. It illustrates classification with the default occurrence thresholds and is separate from the previous node evaluation procedure.

{
 &#8220;schema_version&#8221;: &#8220;0.4&#8221;,
 &#8220;check_results&#8221;: [
 {
 &#8220;check_id&#8221;: &#8220;gpu_xid_149&#8221;,
 &#8220;observed_values&#8221;: {&#8220;fatal_xid_counts&#8221;: {&#8220;149&#8221;: 1}},
 &#8220;severity&#8221;: &#8220;CRITICAL&#8221;
 },
 {
 &#8220;check_id&#8221;: &#8220;gpu_xid_149_4&#8221;,
 &#8220;observed_values&#8221;: {&#8220;sub_xid_code_counts&#8221;: {&#8220;149.4&#8221;: 1}},
 &#8220;severity&#8221;: &#8220;CRITICAL&#8221;
 }
 ],
 &#8220;recommended_action&#8221;: {
 &#8220;remediation_actions&#8221;: [&#8220;reset_gpu&#8221;, &#8220;service_required&#8221;],
 &#8220;operational_state&#8221;: &#8220;drain&#8221;
 },
 &#8220;overall_severity&#8221;: &#8220;CRITICAL&#8221;
}

Note that selected fields are from a mock-backed replay. Other results, per-check recommendations, and metadata are omitted; this is not an expected live-node result.

The same fatal Xid 149 event matches both the code-level gpu_xid_149 check and the subtype check gpu_xid_149_4. Both report CRITICAL. The node-level recommendation is to drain the node and follow the ordered remediation_actions list: reset_gpu, then service_required if the reset does not clear the fault. A human operator or automated remediation system decides whether to execute the recommended actions and how to verify recovery. Health Validation does not execute them.

Step 5: Use the verdict in your operational workflow

Before admitting work, review findings, required-check coverage, and recommendations together. Inspect severity and recommended_action separately: some WARNING results carry a drain recommendation. Your operational workflow decides which actions to take, executes them, and verifies recovery. Rerun the evaluation after an authorized remediation step and review the whole verdict.

By default, the reference Xid sensor reads the journal of the current boot, so an evaluation after a GPU reset can still include an earlier event. Use the Xid time-range options to select a node-wide or per-GPU start time with --xid-from and an optional end time with --xid-to. Both bounds are exclusive Unix timestamps within the current boot. Filtering the history does not establish recovery. Verify the node’s current condition before returning it to service.

Figure 1 shows how toolkit sensors or an existing collector supply measurements to the same check catalog, with the verdict passed to your operational workflow.

 
 

 
 
Figure 1. Reference toolkit sensors or an existing collector supply typed measurements to the NVIDIA Health Validation versioned check catalog. The resulting NodeVerdict informs your operational workflow, which applies policy, executes actions, and verifies recovery

Step 6: Reuse the catalog with existing telemetry

If you already collect node telemetry, map it to the catalog typed measurement contract using the direct-evaluation example. Each check definition specifies required signals, applicability, thresholds, and evaluation rules. The toolkit collects inputs; the catalog interprets them. Catalog and toolkit share one Go module and version in this snapshot. Pin and test the revision used by your integration.

Get started evaluating GPU node health

NVIDIA Health Validation provides an on-demand assessment of one node’s reported state and recorded events. Use NVIDIA Cluster Readiness Engine for distributed, workload-driven readiness validation. For ongoing Kubernetes cluster monitoring and configured remediation, reference the NVIDIA NVSentinel overview.

To explore additional components for AI factory operations, visit dsx-ai-factory on GitHub. For private checks, follow the extension guide. When proposing a shared catalog change, include the failure signal, platform and driver, catalog version, and expected versus observed classification, and follow the repository’s contribution guidance.

Build the reference toolkit from source and evaluate one node. Save its verdict, investigate findings, and confirm that the checks required by your policy ran before integrating the evaluation into workload admission or recovery.

Acknowledgments

Thanks to Elias Kerkemezos, Ben Gueret, Johnny Mensel, and Brian Parkison for their contributions to this work.

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Data Center / Cloud | Developer Tools & Techniques | Cloud Services | Blackwell | GB200 | Intermediate Technical | Tutorial | AI Factory | DSX | DSX AI Factory Platform 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Kushal Shankar
 
 

 
 Kushal Shankar is a product manager at NVIDIA responsible for NVIDIA Health Validation. He works with engineering and infrastructure teams on the product roadmap, GPU node health criteria, and deployment guidance. He previously worked as a software engineer on NVIDIA DGX Cloud.
 
 
 

 
 View all posts by Kushal Shankar

 
 

 

 

 

 

 
 

 

 
 About Wesley Graybill
 
 

 
 Wesley Graybill is the technical lead for NVIDIA Health Validation. He builds tools to ensure GPU nodes are healthy and ready to take workloads. Prior to his work on Health Validation, he worked on the NVIDIA break/fix remediation orchestration system, building automation to ensure unhealthy nodes are repaired and returned to production capacity.
 
 
 

 
 View all posts by Wesley Graybill

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Configure, Certify, and Operate Kubernetes GPU Clusters with NVIDIA DSX OS
 

 

 

 
 Configure, Certify, and Operate Kubernetes GPU Clusters with NVIDIA DSX OS
 
 

 

 

 
 

 

 

 

 Diagnose Distributed AI Workload Failures with NVIDIA Attribution
 

 

 

 
 Diagnose Distributed AI Workload Failures with NVIDIA Attribution
 
 

 

 

 
 

 

 

 

 Keep Distributed Training Running with Automated Workload Recovery
 

 

 

 
 Keep Distributed Training Running with Automated Workload Recovery
 
 

 

 

 
 

 

 

 

 Validate GPU Cluster Readiness Before AI Workloads Land
 

 

 

 
 Validate GPU Cluster Readiness Before AI Workloads Land
 
 

 

 

 
 

 

 

 

 Automate Kubernetes AI Cluster Health with NVSentinel
 

 

 

 
 Automate Kubernetes AI Cluster Health with NVSentinel
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Measure GPU Compute Efficiency at Scale with NVIDIA Tensor Flop Utilization
 

 

 

 
 Measure GPU Compute Efficiency at Scale with NVIDIA Tensor Flop Utilization
 
 

 

 

 
 

 

 

 

 How to Validate an AI Factory Software Stack Ahead of Hardware Delivery
 

 

 

 
 How to Validate an AI Factory Software Stack Ahead of Hardware Delivery
 
 

 

 

 
 

 

 

 

 Validating GPU Platforms with Runtime AI Inventory via the NVIDIA DSX AI Factory
 

 

 

 
 Validating GPU Platforms with Runtime AI Inventory via the NVIDIA DSX AI Factory
 
 

 

 

 
 

 

 

 

 Manage Kubernetes Clusters for GPU Infrastructure with NVIDIA Kubernetes Engine
 

 

 

 
 Manage Kubernetes Clusters for GPU Infrastructure with NVIDIA Kubernetes Engine
 
 

 

 

 
 

 

 

 

 Keep Distributed Training Running with Automated Workload Recovery
 

 

 

 
 Keep Distributed Training Running with Automated Workload Recovery
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
