Enable Reasoning&#x2d;Based Robotic Navigation with NVIDIA Alpamayo | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 

 
 

 

 

 
 Robotics
 

 
 
 
 

English中文

 
 

 
Enable Reasoning-Based Robotic Navigation with NVIDIA Alpamayo

 
 
 

 

 Dec 03, 2026
 

 

 By Thomas Tian, Wenhao Ding, Rucha Apte, Itai Zadok and Yasaman Esfandiari 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Alpamayo 2 Edge for robotics is a 2-billion-parameter vision-language-action model that predicts waypoints from camera observations and natural-language instructions for embodied navigation across indoor and outdoor environments.

The model achieves the top success rate on room-to-room, room-across-room, and object-goal navigation benchmarks despite being the smallest model compared.

A supervised fine-tuning recipe adapts the robotics checkpoint for humanoid navigation using Unitree G1 demonstrations in Matterport3D scenes, with closed-loop evaluation showing improved goal completion after post-training.

For off-road driving, the Alpamayo 2 Edge checkpoint demonstrates zero-shot navigation in a simulated quarry and improves trajectory accuracy on mining terrain after supervised fine-tuning on 60 scenarios.

A mixture-of-experts training recipe combines an off-road expert fine-tuned on TartanDrive with the base driving checkpoint, reducing off-road minADE by 13.0% while recovering 5.6% of on-road accuracy.

Next Steps

Start the humanoid navigation post-training recipe to fine-tune the robotics checkpoint on humanoid demonstrations.

Explore the Alpamayo 2 Edge SFT recipe for adapting the driving checkpoint to off-road tasks.

Review the Alpamayo 2 Edge MoE training recipe to combine specialized driving experts through learned routers.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

As robots take on more varied tasks in complex environments, reasoning models become increasingly important for guiding their mobility using task intent and scene context.

This post introduces an extension of NVIDIA Alpamayo beyond passenger vehicles to additional embodiments and new navigation domains. These embodiments include humanoids, industrial vehicles, autonomous mobile robots (AMRs), and quadrupeds. 

Navigation is the first step toward a larger goal: a generalized reasoning-based autonomy stack for every robot. The initial release comprises two key components:

NVIDIA Alpamayo 2 Edge for robotics is a 2-billion-parameter reasoning vision-language-action (VLA) model for embodied reasoning and navigation across indoor and outdoor environments. This new variant builds on the architecture of the original Alpamayo 2 Edge driving model and is trained on real-world and synthetic navigation data to extend its capabilities beyond passenger vehicles. The model predicts waypoints (represented by x, y, yaw) from camera observations and natural-language instructions for execution by a compatible motion controller.

Applying these models to new embodiments requires accounting for differences in camera viewpoints, motion constraints, tasks, and operating environments. To support this adaptation, NVIDIA is releasing a supervised fine-tuning (SFT) recipe for the new Alpamayo 2 Edge for robotics and a mixture-of-experts (MoE) training recipe for Alpamayo 2 Edge. The robotics SFT recipe adapts waypoint prediction using task demonstrations, while the MoE recipe combines specialized driving experts through learned routers to balance performance across driving domains. 

In this post, you’ll learn how to apply these models and recipes for humanoid navigation and off-road driving:

Non-vehicle navigation:

Run the Alpamayo 2 Edge for robotics checkpoint and establish a humanoid navigation baseline.

Fine-tune waypoint prediction using humanoid navigation demonstrations.

Compare goal completion before and after fine-tuning in closed-loop simulation to determine whether adaptation improves navigation.

Off-road driving:

Explore the Alpamayo 2 Edge driving checkpoint for off-road vehicle navigation in NVIDIA Isaac Sim, with and without post-training.

Explore how a learned MoE router integrates an off-road expert fine-tuned on TartanDrive, and compare trajectory prediction results.

Collectively, the workflows presented in this article provide general recipes for leveraging the Alpamayo Open Platform across new embodiments and domains.

Non-vehicle navigation with Alpamayo 2 Edge for robotics

Model architecture and navigation performance

Alpamayo 2 Edge for robotics builds on the vision-language backbone and action-expert architecture of Alpamayo 2 Edge. Training on synthetic and real-world navigation data extends its capabilities to embodied reasoning and navigation across indoor and outdoor environments, including homes, offices, parks and streets. 

The model interprets scene layouts and spatial relationships to follow navigation instructions. Embodiment-specific fine-tuning adapts waypoint prediction to the robot’s camera configuration, dynamics and navigation tasks.

The robotics variant of the Alpamayo 2 Edge model supports up to four cameras covering front, rear, left, and right views. The camera configuration and observation history can be adapted to the target embodiment’s sensor setup and navigation requirements. By doing so, along with the optimization techniques already provided with Alpamayo 2 Edge, the model supports real-time inference on NVIDIA Jetson Thor.

 
 

 
 
Figure 1. The Alpamayo 2 Edge for robotics architecture, combining a Cosmos 3 Edge backbone with an action expert that predicts robotic trajectories

The benchmarks in Figures 2 and 3 compare the robotics variant with other navigation models on room-to-room, room-across-room, and object-goal navigation tasks. Success rate reports the percentage of navigation episodes completed successfully.

 
 

 
 
Figure 2. The Alpamayo 2 Edge for robotics leads in room-to-room and room-across-room navigation benchmarks

Figure 3 compares performance on navigation to seen and unseen object categories. Despite being the smallest model among those compared, the 2-billion-parameter Alpamayo 2 Edge for robotics achieves the top success rate across all four evaluations. 

 
 

 
 
Figure 3. The Alpamayo 2 Edge for robotics leads in object goal navigation benchmarks

Post-train for humanoid navigation

For humanoid navigation, the model takes a history of head-mounted camera frames and a natural-language instruction. Its reasoning capabilities support interpreting the observed scene in relation to the requested goal and predicting a suitable navigation path. The model outputs eight future waypoints. A separate whole-body controller translates these waypoints into coordinated humanoid movement. As the robot moves, updated camera observations inform subsequent predictions, closing the loop between navigation and execution. 

Follow the steps below to fine-tune the robotics checkpoint on humanoid navigation demonstrations and evaluate goal completion in closed-loop simulation. 

Step 1: Select task and robotics checkpoint

Define the humanoid navigation task

This tutorial leverages humanoid demonstrations to adapt the Alpamayo 2 Edge for robotics checkpoint for indoor navigation on a humanoid robot. Success means reaching the goal specified by the navigation instruction.

Set up the environment and download the checkpoint as described in the repository README. The steps below assume EDGE_ROBOTICS_MODEL points to the downloaded model directory.

Inspect the checkpoint configuration

import os

from alpamayo2_edge_robotics.config import Alpamayo2EdgeRoboticsConfig

config = Alpamayo2EdgeRoboticsConfig.from_pretrained(os.environ&#x5B;"EDGE_ROBOTICS_MODEL"])
print("model type: ", config.model_type)
print("embodiments: ", config.embodiment_names)
print("waypoints: ", config.action_horizon, "per prediction, each &#x5B;forward_m, left_m, yaw_rad]")

The model predicts eight future waypoints, each containing an x-position, y-position, and yaw angle, resulting in an output shape of 8 × 3. The prediction horizon is determined by the temporal spacing between waypoints. The x and y positions are expressed in the robot’s body frame in meters, and yaw is measured in radians.

Step 2: Establish robotics checkpoint’s baseline

Before post-training, evaluate the robotics checkpoint on VLN-CE (Vision-and-Language Navigation in Continuous Environments), a benchmark for following natural-language instructions to reach a goal in simulated indoor environments. Unlike navigation on a predefined graph, VLN-CE requires the agent to move through continuous space.

This evaluation uses the SONIC whole-body controller to execute the model’s predicted waypoints, with MuJoCo simulating the humanoid’s physics. Evaluation runs in a closed loop: as the humanoid moves, the model receives updated head-camera observations and predicts the next sequence of waypoints.

Set up the evaluation as described in the evaluation README: the simulator environment, the VLN-CE data, and the SONIC controller.

Run the evaluation script to establish baseline performance from the root of the inference repository:

bash data/g1/setup.sh
bash evaluation/VLN-CE/scripts/eval_g1.sh "$EDGE_ROBOTICS_MODEL"

Step 3: Prepare demonstrations for humanoid navigation

Prepare data

The sample data ships with the repository in data/g1/dataset: 1,992 episodes of a Unitree G1 walking routes in Matterport3D scenes, as a LeRobot dataset. Each episode has a natural-language instruction and, for every step, the pose of the robot and of its head camera and eight future waypoints, in the output format defined in Step 1. The dataset holds no images. Render the head-camera frames from your own copy of the Matterport3D scenes:

export DATASET_DIR=/path/to/rendered_dataset
"$HABITAT_PYTHON" -m a2e_robotics_rendering render-lerobot \
 --dataset data/g1/dataset --scenes "$VLNCE_DATA_ROOT/scene_datasets" --out "$DATASET_DIR" \
 --gpus 0,1,2,3,4,5,6,7

The command writes the dataset again, now with the frame of every step. It takes about six minutes on eight GPUs and about 15 GB of disk space.

Inspect a training episode

Use the visualization script to sample a training episode and export an MP4 showing the head-camera frames, navigation instruction, and a third-person view of the robot walking the route. Review the video to understand how the visual observations and instruction relate to the demonstrated motion.

"$HABITAT_PYTHON" data/g1/episode_video.py --episode-index 501 --out sample.mp4

Video 1. A humanoid navigation training episode

Step 4: Post-train on humanoid navigation demonstrations

The humanoid navigation recipe builds on the Alpamayo 2 Edge SFT infrastructure. It initializes the model from the robotics checkpoint and fine-tunes it on the provided humanoid demonstrations, using natural-language navigation instructions and head-camera history as inputs and demonstrated future waypoints as supervision.

Post-training runs from the Alpamayo 2 Edge for robotics SFT recipe. Set up its environment as its README describes, then follow three steps there: prepare the rendered dataset for training, train, and export the result as a checkpoint the inference package loads. The training itself is one command:

# After the recipe README&#039;s Installation section, before its prepare command:
export MODEL_DIR="$EDGE_ROBOTICS_MODEL" # the checkpoint of Step 1
export DATASET_DIR=/path/to/rendered_dataset # the dataset rendered in Step 3

# After the prepare step, train:
torchrun --standalone --nproc_per_node 8 -m alpamayo2edge_robotics_sft.train \
 --config-name sft_indoor \
 model.pretrained_model_name_or_path="$EDGE_ROBOTICS_MODEL" \
 data.prepared_dir="$PREPARED_DIR" \
 paths.output_dir="$OUTPUT_DIR/run"

The script loads the humanoid navigation training configuration and starts the SFT run. Monitor the training loss and use the fine-tuned humanoid checkpoint for closed-loop evaluation in Step 5. Refer to the recipe documentation for environment setup, hardware requirements, and options for customizing the training configuration.

Step 5: Evaluate fine-tuned humanoid checkpoint’s performance

Compare task performance

Run the same closed-loop VLN-CE evaluation with the fine-tuned humanoid checkpoint, keeping the evaluation episodes, initial conditions, SONIC controller, and MuJoCo physics settings unchanged from Step 2. From the root of the inference repository, with the variables of Steps 1 to 4 still set:

bash evaluation/VLN-CE/scripts/eval_g1.sh "$EXPORT_DIR" --out outputs/g1-eval-finetuned

Compare task success rates to assess whether the humanoid reaches the goal safely more often after post-training.

Review matched rollouts

Compare rollout videos from the robotics and fine-tuned humanoid checkpoints using the same scene, starting position, and navigation instruction. To identify behaviors that still need improvement, review how the humanoid follows the instructed route, responds to turns, and approaches the goal.

Video 2. Humanoid navigation performance before and after fine-tuning

Step 6: Prepare fine-tuned humanoid checkpoint for deployment on NVIDIA Jetson Thor

The fine-tuned humanoid checkpoint builds on Alpamayo 2 Edge and can use its acceleration workflow as a starting point for deployment. Refer to the Alpamayo 2 Edge acceleration recipe for model export, quantization, and optimized inference, adapting the configuration to your checkpoint and target platform.

Video 3. A humanoid robot follows navigation instructions indoors using Alpamayo 2 Edge for robotics

Off-road driving tasks with Alpamayo 2 Edge

Alpamayo 2 Edge can be adapted for off-road vehicle navigation, from approach-and-stop maneuvers to navigating slopes and varied terrain. This section demonstrates two simulated examples using the Alpamayo 2 Edge checkpoint: zero-shot evaluation in a quarry and post-training for a mining site. These environments were created in NVIDIA Isaac Sim and populated with vehicles commonly used in these settings, with vehicle dynamics simulated using NVIDIA Newton. The section also shows how the MoE training recipe incorporates an off-road expert fine-tuned on TartanDrive through learned routing. 

Construction: Evaluate approach-and-stop behavior in a quarry

Ground-truth trajectories were generated for an approach-and-stop task and used to evaluate Alpamayo 2 Edge without task-specific post-training. The model was evaluated in closed-loop simulation, where predicted trajectories guided the vehicle’s motion and shaped subsequent observations. 

Despite not being trained on off-road datasets, Alpamayo 2 Edge demonstrated zero-shot navigation capabilities in a simulated construction task across variations in lighting, approach angle, starting distance, and direction. Video 4 illustrates the approach-and-stop task. Across low-angle sun, bright sun, and overcast conditions, the mean minimum average displacement error (minADE@6) was 0.335 m, with a minimum final displacement error (minFDE@6) of 0.828 m. For each metric, “@6” denotes the lowest error among six predicted trajectories.

Video 4. Zero-shot closed-loop navigation with Alpamayo 2 Edge in Isaac Sim across variations in lighting, approach angle, and distance (2X speedup)

Developers can further improve task-specific performance by post-training on their own data using the released SFT recipe. Caterpillar, for example, used a combination of simulated and real-world demonstrations to post-train Alpamayo 2 Edge for one of its renowned construction machines.

Mining: Adapt to challenging terrain through post-training

In the mining environment, slopes and terrain variations introduced challenges that benefited from task-specific adaptation. Approximately 60 scenarios with ground-truth trajectories were generated in Isaac Sim, varying starting positions, approach angles, lighting, and other conditions, and the Alpamayo 2 Edge supervised fine-tuning (SFT) recipe was used to post-train the driving checkpoint. Closed-loop evaluation showed that post-training helped the vehicle reach its goal.

Video 5. Closed-loop navigation after post-training Alpamayo 2 Edge, showing predicted trajectories and reasoning as the vehicle approaches a stationary truck

As shown in Video 5, the model successfully navigates this scenario. After only 3 epochs on 60 training scenarios, the model’s mean validation minADE decreased by 67%, from 1.61 m to 0.53 m. These results demonstrate that Alpamayo 2 Edge can be effectively adapted to off-road tasks with reasonable data and compute. Combined with the released SFT recipe, developers can apply this workflow to their own embodiments and environments.

Integrate an off-road expert with a learned router

The above post-training examples show how developers can use the released SFT recipe to adapt Alpamayo 2 Edge to their own off-road tasks, embodiments, and environments with modest data and compute. In the separate TartanDrive experiment below, a checkpoint specialized for off-road driving loses accuracy on the on-road driving it was originally trained for. When a single model must handle multiple environments or domains, developers can use the post-hoc Mixture of Experts (MoE) training recipe to combine the additional skills of separately fine-tuned experts through learned routers. 

The following experiment evaluates whether the Alpamayo 2 Edge post-hoc MoE training recipe can retain most of an SFT expert’s off-road gains while recovering a significant portion of the on-road accuracy. The off-road expert in this MoE example is fine-tuned on TartanDrive from the original Alpamayo 2 Edge driving checkpoint. 

In this experiment, the predicted trajectories are compared with the ground truth trajectories by measuring the minimum average displacement error (minADE@6) over the first 5 seconds. 

For each observation, “@6” means taking the lowest average XY distance error among six predicted trajectories. Lower values, measured in meters, are better. Figures 4 and 5 show that across 3,144 TartanDrive 2.0 validation observations, MoE reduces TartanDrive minADE by 13.0% relative to the base checkpoint. On the NVIDIA Physical AI Open Datasets for autonomous vehicles, MoE reduces minADE by 5.6% relative to the off-road expert across 1,055 validation observations. These results show recovery of on-road accuracy while retaining off-road gains.

 
 

 
 
Figure 4. Alpamayo 2 Edge validation minADE@6 on TartanDrive. Comparison of the unmodified driving checkpoint, the off-road SFT expert, and the MoE

The on-road evaluation examines whether MoE recovers some of the trajectory accuracy lost after off-road SFT.

 
 

 
 
Figure 5. Alpamayo 2 Edge validation minADE@6 on the NVIDIA Physical AI Open Datasets for autonomous vehicles. Comparison of the unmodified driving checkpoint, the off-road SFT expert, and the MoE

The recipe evaluates the base checkpoint, off-road SFT expert, and top-1 MoE on identical observations with matching sampling settings within each dataset. TartanDrive uses two physical stereo cameras with five causal frames per camera, while the on-road dataset uses its native six-camera input with 22 images. Both use 20 history poses and trajectory-only training and evaluation, without navigation or Chain of Causation (CoC) supervision. Evaluation generates six trajectory candidates using the native 10-step Euler flow-matching sampler.

Videos 6 and 7 illustrate MoE’s ability to balance on-road and off-road trajectory prediction. On the on-road dataset, MoE follows the recorded trajectory more accurately than the off-road SFT expert; on TartanDrive, it improves on the base Alpamayo 2 Edge model.

Video 6. Off-road trajectory prediction on TartanDrive sample data. The MoE follows the recorded trajectory more accurately than the base Alpamayo 2 Edge model in this selected example

Video 7. On-road trajectory prediction on the NVIDIA Physical AI Open Datasets for autonomous vehicles. The MoE follows the recorded trajectory more accurately than the off-road SFT expert in this selected example

For the complete workflow, including expert training, router fitting, calibration, and evaluation, see the Alpamayo 2 Edge MoE training recipe.

Get started

For non-vehicle navigation, start with the humanoid navigation post-training recipe and the Alpamayo 2 Edge for robotics checkpoint. Compare the robotics and fine-tuned humanoid checkpoints using the same closed-loop evaluation setup.

For off-road driving tasks, see the Alpamayo 2 Edge SFT recipe and MoE recipe. 

For deployment, use the Alpamayo 2 Edge acceleration recipe as a starting point for your checkpoint and target platform. 

Explore Jetson AI Lab for additional optimization and deployment resources.

Explore the NVIDIA Alpamayo Developer Hub for recipes and developer examples.

Learn more about the model family on the NVIDIA Alpamayo overview, and join the Alpamayo developer forum to discuss your implementation.

Acknowledgments

Yu Wang, Shuhan Tan, Yuxin Chen, Yuxiao Chen, Wenyan Cong, Zheng Lian, Yulong Cao, Wenjie Luo, Yan Wang, Boris Ivanovic, Marco Pavone and Wonsik Han contributed to this post.

Learn about this news and more by watching the NVIDIA GTC Washington, D.C., spotlight sessions livestream.

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Developer Tools & Techniques | Edge Computing | Robotics | Automotive / Transportation | Cosmos | Isaac Sim | Jetson | Intermediate Technical | Announcement | Tutorial | autonomous vehicles | GTC DC | Robotics Simulation 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Thomas Tian
 
 

 
 Thomas Tian is a research scientist in the autonomous systems and physical AI research group at NVIDIA, working on embodied reasoning and agentic robotics. He received his Ph.D. from UC Berkeley in 2025. His work has received several awards, including the World AI Conference Rising Star (2024), Qualcomm Innovation Fellowship (2024), Baidu AI Fellowship (2024), ICRA Best Paper Award (2024), Robotics: Science and Systems Pioneer (2024), and Microsoft Future Leaders in Robotics & AI (2025).
 
 
 

 
 View all posts by Thomas Tian

 
 

 

 

 

 

 
 

 

 
 About Wenhao Ding
 
 

 
 Wenhao Ding is a senior research scientist in the autonomous systems and physical AI research group at NVIDIA. He works on agentic reasoning and self-improvement capabilities for the Alpamayo Open Platform. He received his Ph.D. from Carnegie Mellon University in 2024. His work has been recognized with the Qualcomm Innovation Fellowship in 2024 and the Computex 2026 Best Choice Award.
 
 
 

 
 View all posts by Wenhao Ding

 
 

 

 

 

 

 
 

 

 
 About Rucha Apte
 
 

 
 Rucha Apte is a robotics architect at NVIDIA, focusing on physical AI and off-road autonomy. She collaborates with product, research and engineering teams to adapt foundation models for real-world industrial applications. She previously worked in the field of machine learning at Ansys, Velodyne Lidar, and Altair. She holds an MS in ECE from the University of Michigan, Ann Arbor.
 
 
 

 
 View all posts by Rucha Apte

 
 

 

 

 

 

 
 

 

 
 About Itai Zadok
 
 

 
 Itai Zadok is a senior product manager at NVIDIA, where he leads the expansion of NVIDIA’s physical AI tools and models into industrial robotics applications beyond automotive. He works across research and engineering teams to help developers leverage NVIDIA Alpamayo, NuRec, and Cosmos for industrial autonomy. He holds a bachelor’s degree in mechanical engineering from Tel Aviv University and a joint MBA in artificial intelligence from Northwestern University’s Kellogg School of Management and McCormick School of Engineering.
 
 
 

 
 View all posts by Itai Zadok

 
 

 

 

 

 

 
 

 

 
 About Yasaman Esfandiari
 
 

 
 Yasaman Esfandiari works on NVIDIA's Alpamayo efforts in automotive, focusing on post-training, benchmarking, and model robustness for AV applications. Her work spans Alpamayo post-training, Mixture-of-Experts and federated learning, and improving developer access to Alpamayo recipes and assets. She also supports customer engagements and AV AI factory demos, bridging research, tooling, and deployment across the Alpamayo ecosystem.
 
 
 

 
 View all posts by Yasaman Esfandiari

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Running AV Reasoning Models Within Onboard Compute and Latency Limits
 

 

 

 
 Running AV Reasoning Models Within Onboard Compute and Latency Limits
 
 

 

 

 
 

 

 

 

 Generate Trajectories, Reasoning Traces, and Auto-Labels with NVIDIA Alpamayo 2 Super
 

 

 

 
 Generate Trajectories, Reasoning Traces, and Auto-Labels with NVIDIA Alpamayo 2 Super
 
 

 

 

 
 

 

 

 

 How to Post-Train Autonomous Vehicle Models in Closed-Loop with NVIDIA Alpamayo
 

 

 

 
 How to Post-Train Autonomous Vehicle Models in Closed-Loop with NVIDIA Alpamayo
 
 

 

 

 
 

 

 

 

 Building Generalist Humanoid Capabilities with NVIDIA Isaac GR00T N1.6 Using a Sim-to-Real Workflow 
 

 

 

 
 Building Generalist Humanoid Capabilities with NVIDIA Isaac GR00T N1.6 Using a Sim-to-Real Workflow 
 
 

 

 

 
 

 

 

 

 Building Autonomous Vehicles That Reason with NVIDIA Alpamayo
 

 

 

 
 Building Autonomous Vehicles That Reason with NVIDIA Alpamayo
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Adapt Human Motion for Robots with NVIDIA SOMA Retargeter
 

 

 

 
 Adapt Human Motion for Robots with NVIDIA SOMA Retargeter
 
 

 

 

 
 

 

 

 

 Build World Models for Interactive Simulation with NVIDIA Cosmos
 

 

 

 
 Build World Models for Interactive Simulation with NVIDIA Cosmos
 
 

 

 

 
 

 

 

 

 5 Steps to Create SimReady Assets for Robotics with Frontier AI Models
 

 

 

 
 5 Steps to Create SimReady Assets for Robotics with Frontier AI Models
 
 

 

 

 
 

 

 

 

 Post-Train NVIDIA Cosmos 3 Edge for On-Device Robot Control
 

 

 

 
 Post-Train NVIDIA Cosmos 3 Edge for On-Device Robot Control
 
 

 

 

 
 

 

 

 

 Develop Humanoid Robot Policies End-to-End with NVIDIA Isaac GR00T
 

 

 

 
 Develop Humanoid Robot Policies End-to-End with NVIDIA Isaac GR00T
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
