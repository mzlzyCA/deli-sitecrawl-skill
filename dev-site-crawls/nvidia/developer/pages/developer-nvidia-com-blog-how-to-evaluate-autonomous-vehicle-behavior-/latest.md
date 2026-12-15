How to Evaluate Autonomous Vehicle Behavior and Safety Performance with NVIDIA Halos SAFE | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 

 
 

 

 

 
 Simulation / Modeling / Design
 

 
 
 
 

English中文

 
 

 
How to Evaluate Autonomous Vehicle Behavior and Safety Performance with NVIDIA Halos SAFE

 
 
 

 

 Dec 10, 2026
 

 

 By Sushant Veer, Apoorva Sharma, Rachel Luo, Boris Ivanovic and Marco Pavone 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Halos SAFE accelerates autonomous vehicle validation through simulation-based NCAP, DCAS, and SOTIF test suites.

Halos Scenario Transfer uses a video diffusion model built on Cosmos 3 and an agentic workflow to embed hazardous interactions from real dashcam footage into reconstructed driving scenes for stress testing.

Halos Safety Reasoner analyzes simulation videos and logs with a vision-language model to explain unsafe behavior, identify near misses, and prioritize events for human review.

Halos Data Science applies control-variate techniques such as Sim2Val and X4Val to combine limited target-policy tests with auxiliary data, reducing uncertainty in population-level performance estimates.

The components are demonstrated using the NVIDIA Alpamayo Open Platform, with Alpamayo 2 Edge as the example driving policy evaluated in AlpaSim closed-loop simulation.

Next Steps

Clone the Halos SAFE repository to install dependencies and download example data.

Explore pregenerated Halos Scenario Transfer scenes for stress-testing driving policies.

Review driving behavior with Halos Safety Reasoner to prioritize safety events for human inspection.

Estimate policy performance with Halos Data Science using auxiliary measurements and historical validation data.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Safety validation of autonomous vehicles (AVs) requires coverage of a wide range of driving scenarios, including rare, high-risk interactions. The volume of testing needed to obtain precise risk estimates for a vehicle’s intended operating conditions can become a bottleneck for validation. Simulation offers a means to test policies in synthesized high-risk scenarios and evaluate them at scale in nominal scenarios.

Using simulation for safety validation requires realistic high-risk scenarios, tools to identify risky behavior and prioritize events for review across many simulations, and a rigorous statistical basis for using simulation results to estimate risk. NVIDIA Halos SAFE, a safety evaluation framework that leverages simulation-based NCAP, DCAS, and SOTIF test suites to accelerate AV validation, helps to address these challenges through three components:

Halos Scenario Transfer: A simulation workflow that transfers hazardous interactions captured in real-world dashcam footage from sources including Empiric Earth into neural reconstructions of routine driving logs. With pregenerated scenes, you can compare policy behavior with and without the added hazard, helping uncover failures in high-risk situations. To create these scenarios, Halos Scenario Transfer combines a video diffusion model built on Cosmos 3 with an agentic workflow that edits simulation assets. The Scenario Transfer pipeline will be released soon.

Halos Safety Reasoner: A vision-language model (VLM) that analyzes simulation videos and logs to explain potentially unsafe behavior. Its explanations help developers identify near misses, investigate potential false alarms and prioritize events for human review.

Halos Data Science: A statistical workflow that combines limited measurements from the policy under test with existing results from other policies or regions and lower-cost simulation measurements. By accounting for differences between these sources, it can produce more precise performance estimates within the same testing budget.

These components will also be integrated into future safety-certified Halos SAFE products for L2++, L3, and L4. The examples use models, datasets, and simulation tools from the NVIDIA Alpamayo Open Platform.

In this post, you’ll learn how to use the three Halos SAFE components to evaluate a driving policy, using NVIDIA Alpamayo 2 Edge as the example driving policy:

Stress-test driving policies with Halos Scenario Transfer: Compare policy behavior in an original scene and a pregenerated cut-in variant in NVIDIA AlpaSim to uncover failures that nominal testing may miss.

Triage driving behavior with Halos Safety Reasoner: Analyze the resulting rollouts to identify risky behavior that collision metrics can miss and use reasoning traces to prioritize events for human review.

Estimate policy performance with Halos Data Science: Combine limited policy tests with lower-cost simulation and validation data from earlier policies or other regions to obtain tighter confidence bounds on performance estimates.

Prerequisites and setup

To follow along with the tutorial, first clone the NVIDIA/halos-safe GitHub repo. Then run the setup scripts to install the required dependencies and download the USDZ assets used in the tutorial.

The examples use the following models, datasets, and tools, including resources from the Alpamayo Open Platform. 

Driving policies: NVIDIA Alpamayo 2 Edge is the primary end-to-end driving policy under test. Qwen-Drive-1.0 is the comparison policy. Start with Alpamayo 2 Edge, then run the same nominal/stress pair with Qwen-Drive using the same evaluation definitions.

Driving data: NVIDIA Physical AI Open Datasets for autonomous vehicles provide recorded driving data. The NVIDIA Physical AI NuRec Dataset provides reconstructed scenes packaged as USDZ assets for closed-loop simulation. This walkthrough uses one original NVIDIA Omniverse NuRec scene and a supplied stress-test variant containing the hazardous interaction. 

Simulation: NVIDIA AlpaSim runs the driving policy in closed-loop: the policy receives observations, chooses actions, and influences the subsequent simulated timesteps. It produces the rollout logs, videos, and metric results used in the following steps.

For instructions on integrating another driving policy with AlpaSim, refer to NVIDIA/halos-safe on GitHub. 

# From the Halos SAFE GitHub root:
cp -n configs/paths/example.yaml configs/paths/local.yaml

# Edit local.yaml to specify the paths you&#039;d like to use.
# For convenience in the later tutorial commands, define the HALOS_OUTPUTS
# to match local.yaml:

export POLICY=a2e
export HALOS_OUTPUTS="${XDG_DATA_HOME:-$HOME/.local/share}/halos-safe/outputs"

# Set up the environment:
./scripts/setup_env.py paths=local

# Download the data required for the tutorial:
# Make sure you are logged into huggingface and have access to 
# the datasets before running.
uv run --script scripts/download_tutorial.py paths=local

Stress-test driving policies with Halos Scenario Transfer

How does Alpamayo 2 Edge respond when another vehicle cuts into its lane? For this example, Halos Scenario Transfer uses the video model and agentic workflow to transfer a hazardous cut-in captured in dashcam footage into the original reconstructed scene. The resulting variant is provided as simulation assets for closed-loop testing in AlpaSim.

Run the policy in AlpaSim on the original scene and the supplied cut-in variant. Then use the metrics, video, and Halos Safety Reasoner explanation to decide which events warrant review.

Step 1: Run Alpamayo 2 Edge on the nominal scene

To run a closed-loop simulation, call the Halos closed-loop runner with the policy and the list of scenarios to test:

uv run --no-sync halos-closed-loop \
 paths=local execution=host_python "policy=$POLICY" suite=tutorial_nurec simulation=stress_test \
 "run_name=${POLICY}_tutorial_nurec_1gpu"

cat "$HALOS_OUTPUTS/closed_loop/${POLICY}_tutorial_nurec_1gpu/alpasim/aggregate/results-summary.json"
find "$HALOS_OUTPUTS/closed_loop/${POLICY}_tutorial_nurec_1gpu/alpasim" -type f -name &#039;*.mp4&#039;

Check that the rollout completed and open its video. The AlpaSim documented output includes rollout.asl, per-rollout metrics.parquet, and a _complete marker; aggregate/metrics_results.txt summarizes driving metrics.

Step 2: Inspect the cut-in variant

Load the supplied cut-in variant generated with Halos Scenario Transfer and preview its replay. Compare it with the original scene to understand which actor behavior changed and when the hazardous interaction occurs.

# Replay the original:

uv run --no-sync halos-closed-loop \
 paths=local execution=host_python suite=tutorial_nurec simulation=replay run_name=replay_nominal

# Replay the transferred scene:

uv run --no-sync halos-closed-loop \
 paths=local execution=host_python suite=tutorial_transfer simulation=replay run_name=replay_transfer

# Find the replay videos:
find "$HALOS_OUTPUTS/closed_loop/replay_nominal/alpasim" -type f -name &#039;*.mp4&#039;
find "$HALOS_OUTPUTS/closed_loop/replay_transfer/alpasim" -type f -name &#039;*.mp4&#039;

Figure 1 illustrates real fleet footage alongside a safety-critical closed-loop scenario generated with Halos Scenario Transfer in AlpaSim.

 
 

 
 
Figure 1. Real fleet data (left) and a safety-critical closed-loop scenario in AlpaSim (right), where a white van cuts into the ego vehicle’s lane

Step 3: Rerun the policy and compare the outcomes

Replace only the nominal scene with the supplied stress-test scene inspected in Step 2 and rerun Alpamayo 2 Edge. Compare the videos and metrics at the same interaction window. Check whether the hazardous interaction changes the policy’s response or introduces a failure that was absent from the nominal run.

uv run --no-sync halos-closed-loop \
 paths=local execution=host_python "policy=$POLICY" \
 suite=tutorial_transfer simulation=stress_test \
 "run_name=${POLICY}_tutorial_transfer_1gpu"

 
 

 
 
Figure 2. Alpamayo 2 Edge rollouts in the original scene (left) and the cut-in variant (right), with top-down views, simulation metrics, and front-camera views

For the second policy comparison, repeat the nominal/stress pair with Qwen-Drive-1.0 while keeping the scene assets and evaluation definitions fixed. To do so, run export POLICY=qwen_drive and then rerun Steps 1 and 3.

Triage driving behavior with Halos Safety Reasoner

Simulation can expose a driving policy to a wide range of scenarios and reveal different aspects of its behavior. Turning these tests into insights about policy safety requires triaging events, identifying risky behavior for expert review, and finding patterns across scenarios.

Rule-based metrics, such as the AlpaSim geometric collision checks, provide a useful starting point. However, some simulated collisions can result from simulator limitations, such as unrealistic, non-reactive behavior from other road users. Rule-based metrics can also miss dangerous behavior that an expert would recognize in a video.

Halos Safety Reasoner is a safety critic powered by a vision-language model. It analyzes videos and logs of driving behavior, produces reasoning traces, and flags potentially unsafe events for review. The example below analyzes the AlpaSim runs from the preceding stress test.

Analyze and review driving events

When both AlpaSim rollouts are complete, set POLICY to the policy you want to review. Use Halos Safety Reasoner to evaluate the rollout videos and simulation logs, and collect predictions for each log. 

uv run --no-sync python scripts/evaluators/run_closed_loop_reasoner.py \
 paths=local "run_name=${POLICY}_local_pair" \
 "source_run_dirs=&#x5B;$HALOS_OUTPUTS/closed_loop/${POLICY}_tutorial_nurec_1gpu,$HALOS_OUTPUTS/closed_loop/${POLICY}_tutorial_transfer_1gpu]"

uv run --no-sync python dashboards/reasoner/launch.py \
 "$HALOS_OUTPUTS/reasoner/${POLICY}_local_pair"

When the dashboard is running, open http://127.0.0.1:8765 to inspect flagged behaviors and review the reasoning traces for potential causes of failure.

Like any VLM, Halos Safety Reasoner can hallucinate incorrect responses. However, its judgments can help triage which safety events to prioritize for human review, and its reasoning traces can help identify patterns of failure.

Halos Safety Reasoner can provide explanations of what is unfolding in the scene (Figure 3) as well as identify scenarios with erratic and dangerous driving where no actual collisions occurred (Figure 4).

 
 

 
 
Figure 3. Halos Safety Reasoner applied to the tutorial example with the Alpamayo 2 Edge policy in the loop

 
 

 
 
Figure 4. An additional Safety Reasoner review example on Qwen-Drive-1.0. The explanation flags erratic behavior where the ego vehicle enters oncoming traffic even though the collision metrics report zero collisions

Estimate policy performance with Halos Data Science

Stress tests can expose a weakness in particular scenes. Another key aspect of safety evaluation is estimating safety metrics across the population of scenes that a driving policy might encounter. This requires validation at scale.

Halos Data Science enables developers to use simulation at scale to augment real-world testing in a manner that can reduce uncertainty in population-level metric estimates, without introducing bias from any real-to-sim gaps.

The following examples show how Halos Data Science combines a limited set of target-policy tests with auxiliary data, including lower-cost evaluations and, in some cases, validation results from other policies or regions. 

Auxiliary data is used to compute a control variate that reduces uncertainty without adding bias. The amount of uncertainty reduction depends on the correlation between the real-world metrics and the auxiliary metrics (Figure 5).

 
 

 
 
Figure 5. Halos Data Science combines gold-standard real-world data with lower-cost auxiliary signals to reduce uncertainty in policy performance estimates

Step 1: Estimate a metric with evaluation data at scale

This tutorial uses released evaluation data for Alpamayo 2 Edge. Evaluation in closed-loop in AlpaSim on the Physical AI NuRec Dataset stands in for costly real-world testing. Additional evaluation in open-loop at a larger scale stands in for lower-cost auxiliary measurements, which can be used to reduce uncertainty in performance estimates. All scenarios come from the Physical AI Open Datasets. For details on how to collect this data yourself by launching evaluation at scale on a Slurm cluster, refer to docs/data-science.md.

With this auxiliary data, apply Sim2Val, a control-variates style technique that uses unpaired, open-loop-only data to estimate the open-loop performance, and limited paired data to estimate how open-loop and closed-loop measurements differ. Combining these two gives a lower uncertainty estimate of performance (that is, tighter confidence bounds). The Halos Data Science code offers tools to run this comparison with the auxiliary data.

uv run --no-sync python scripts/data_science/estimate.py \
 paths=local method=control_variates \
 &#039;dataset_dir=${paths.tutorial_data_root}/a2e/nominal&#039; \
 &#039;output_dir=${paths.outputs_root}/analysis/a2e-ttc&#039;

The command writes the estimate and its confidence interval to results.json. To generate the evaluation tables from your own runs, refer to docs/data-science.md.

Step 2: Reduce uncertainty with historical validation data

This step explores how X4Val can use existing validation results to further reduce uncertainty in policy-performance estimates. The two use cases featured draw on tests of earlier policy versions and tests from another geographic region.

Use case: Reducing uncertainty with historical testing data

Developers often test several versions of a policy during development. Results from previously-tested policies provide auxiliary validation data that can help reduce uncertainty in estimates of the current policy’s performance. 

Apply the techniques from X4Val: The auxiliary data helps learn a neural surrogate model which maps scenario features to a prediction of the target measurement (here, closed-loop simulation performance). This neural surrogate serves as a stronger control variate, leading to tighter confidence intervals.

uv run --no-sync python scripts/data_science/estimate.py \
 paths=local \
 &#039;dataset_dir=${paths.tutorial_data_root}/a2e/nominal&#039; \
 &#039;auxiliary_dataset_dirs=&#x5B;${paths.tutorial_data_root}/older-policy-b, ${paths.tutorial_data_root}/older-policy-c]&#039; \
 &#039;output_dir=${paths.outputs_root}/analysis/a2e-historical&#039;

Use case: Reducing uncertainty when deploying in a new geographic region

Halos Data Science can use validation data from one region to accelerate statistical validation in a new region. In this example, extensive tests of the policy on scenes from the United States serve as auxiliary data to reduce uncertainty in estimates of performance in Germany.

The example uses a limited number of closed-loop tests on German scenarios, paired with a larger number of samples of German driving scenes collected through, for example, human-driven data-collection campaigns, on which developers can compute scenario features and run open-loop tests. Halos Data Science can combine all these signals to yield tighter estimates of closed-loop performance in Germany.

uv run --no-sync python scripts/data_science/estimate.py \
 paths=local \
 &#039;dataset_dir=${paths.tutorial_data_root}/a2e/germany&#039; \
 &#039;auxiliary_dataset_dirs=&#x5B;${paths.tutorial_data_root}/a2e/us]&#039; \
 &#039;output_dir=${paths.outputs_root}/analysis/a2e-germany-with-us&#039;

In this example, foundation-model scenario embeddings serve as the scenario features used by the neural surrogate. These embeddings enable learning a neural surrogate on United States data that is able to generalize to predict performance on German driving scenes, serving as a useful control variate.

Get started with NVIDIA Halos SAFE

Comparing nominal and stress-test runs helps reveal policy weaknesses that routine scenarios may miss. Halos Safety Reasoner helps interpret the resulting behavior and prioritize events for human review. Halos Data Science complements these scenario-level findings by using auxiliary measurements and historical validation data to improve the precision of population-level performance estimates.

Start with the Halos SAFE repository. Follow its setup instructions to install the required dependencies and download the example data. Then explore the examples for stress-testing policies with pregenerated Halos Scenario Transfer scenes, reviewing driving behavior with Halos Safety Reasoner, and estimating policy performance with Halos Data Science. Halos Scenario Transfer, including its video diffusion model and agentic simulation asset editor, is scheduled to be released soon.

Browse AlpaSim on GitHub for simulation code and documentation, and visit Physical AI Open Datasets for autonomous vehicles and Physical AI NuRec Dataset on Hugging Face for recorded driving data and reconstructed scenes. For driving-model resources, explore the Alpamayo 2 Edge repository.

To learn more about the evaluation framework, read the Halos SAFE Technical Brief. For the statistical validation method, refer to X4Val: Learning Neural Surrogates for Variance-Reduced Policy Evaluation.

Acknowledgments

The authors thank Kensuke Nakamura, Han Qi, Vishal Vaingankar, Sever Topan, Kaustav Chakraborty, Sriram Ashokkumar, Alex Naumann, Wenhao Ding, Thomas Tian, Michael Watson, Heng Yang, Riccardo Mariani, Martijn Tideman, and Wonsik Han for their contributions to the research and to the preparation and review of this post.

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Developer Tools & Techniques | Simulation / Modeling / Design | Trustworthy AI / Cybersecurity | Automotive / Transportation | Omniverse | Intermediate Technical | Tutorial | autonomous vehicles | NeurIPS 2026 | Physical AI | Slurm | VLMs 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Sushant Veer
 
 

 
 Sushant Veer is a senior research scientist at the Autonomous Systems and Physical AI Research (ASPIRE) Group at NVIDIA, where he co-leads Halos Research. His current research focuses on using generative models to develop safe physical AI systems. Before joining NVIDIA, he was a postdoctoral research associate at Princeton University. He earned a PhD from the University of Delaware and a B.Tech. from the Indian Institute of Technology Madras, both in mechanical engineering.
 
 
 

 
 View all posts by Sushant Veer

 
 

 

 

 

 

 
 

 

 
 About Apoorva Sharma
 
 

 
 Apoorva Sharma is a senior research scientist at the Autonomous Systems and Physical AI Research Group at NVIDIA, where he co-leads the Halos Research group. His research interests focus on how AI-enabled systems acting in the physical world can be designed and validated to be safe and reliable. He received his PhD and master’s degree from the Aeronautics and Astronautics department at Stanford University in 2022, and holds a bachelor’s degree from Harvey Mudd College.
 
 
 

 
 View all posts by Apoorva Sharma

 
 

 

 

 

 

 
 

 

 
 About Rachel Luo
 
 

 
 Rachel Luo is a research scientist in the Autonomous Systems and Physical AI Research (ASPIRE) group at NVIDIA. Her research focuses on evaluating and improving the safety and reliability of autonomous systems, with interests in statistical validation, uncertainty quantification, and safety monitoring. She received her PhD and master’s degree in Electrical Engineering from Stanford University and her bachelor’s degree in Electrical Engineering and Computer Science from MIT.
 
 
 

 
 View all posts by Rachel Luo

 
 

 

 

 

 

 
 

 

 
 About Boris Ivanovic
 
 

 
 Boris Ivanovic is a senior research scientist and manager of autonomous systems and physical AI research at NVIDIA. His research interests include physical AI foundation models, world simulation, and AI safety. Prior to joining NVIDIA, he received his Ph.D. in Aeronautics and Astronautics in 2021 and an M.S. in Computer Science in 2018, both from Stanford University. His work has been recognized with a number of awards, including a Best Paper Award Finalist at CVPR 2025 and a Computex 2026 Best Choice Award.
 
 
 

 
 View all posts by Boris Ivanovic

 
 

 

 

 

 

 
 

 

 
 About Marco Pavone
 
 

 
 Dr. Marco Pavone is vice president of autonomous systems and physical AI research at NVIDIA and a Professor of Aeronautics and Astronautics at Stanford University, where he directs the Autonomous Systems Laboratory. He earned his Ph.D. in Aeronautics and Astronautics from the Massachusetts Institute of Technology in 2010. His research focuses on physical AI, the development of AI systems grounded in physics, perception, and control that can operate robustly in the real world. His work spans a range of applications, including autonomous vehicles, aerospace systems, and general-purpose robotics. He has received numerous honors, including the Presidential Early Career Award for Scientists and Engineers from the White House.
 
 
 

 
 View all posts by Marco Pavone

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Running AV Reasoning Models Within Onboard Compute and Latency Limits
 

 

 

 
 Running AV Reasoning Models Within Onboard Compute and Latency Limits
 
 

 

 

 
 

 

 

 

 Generate Trajectories, Reasoning Traces, and Auto-Labels with NVIDIA Alpamayo 2 Super
 

 

 

 
 Generate Trajectories, Reasoning Traces, and Auto-Labels with NVIDIA Alpamayo 2 Super
 
 

 

 

 
 

 

 

 

 How to Post-Train Autonomous Vehicle Models in Closed-Loop with NVIDIA Alpamayo
 

 

 

 
 How to Post-Train Autonomous Vehicle Models in Closed-Loop with NVIDIA Alpamayo
 
 

 

 

 
 

 

 

 

 Building Autonomous Vehicles That Reason with NVIDIA Alpamayo
 

 

 

 
 Building Autonomous Vehicles That Reason with NVIDIA Alpamayo
 
 

 

 

 
 

 

 

 

 Generating AI-Based Potential Accident Scenarios for Autonomous Vehicles
 

 

 

 
 Generating AI-Based Potential Accident Scenarios for Autonomous Vehicles
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Build Training-Ready Physical AI Datasets with Two Prompts in NVIDIA Cosmos
 

 

 

 
 Build Training-Ready Physical AI Datasets with Two Prompts in NVIDIA Cosmos
 
 

 

 

 
 

 

 

 

 Build World Models for Interactive Simulation with NVIDIA Cosmos
 

 

 

 
 Build World Models for Interactive Simulation with NVIDIA Cosmos
 
 

 

 

 
 

 

 

 

 Lower the Cost of Building and Running Visual AI Agents with NVIDIA VSS Blueprint 3.3
 

 

 

 
 Lower the Cost of Building and Running Visual AI Agents with NVIDIA VSS Blueprint 3.3
 
 

 

 

 
 

 

 

 

 Introducing NV-Reason-CT Open 3D CT VLM for Radiologist Chain-of-Thought Reasoning
 

 

 

 
 Introducing NV-Reason-CT Open 3D CT VLM for Radiologist Chain-of-Thought Reasoning
 
 

 

 

 
 

 

 

 

 Building Federated Multimodal AI Workflows with NVIDIA FLARE
 

 

 

 
 Building Federated Multimodal AI Workflows with NVIDIA FLARE
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
