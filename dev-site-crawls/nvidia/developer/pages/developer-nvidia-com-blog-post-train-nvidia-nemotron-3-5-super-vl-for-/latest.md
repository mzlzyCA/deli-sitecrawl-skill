Post&#x2d;Train NVIDIA Nemotron 3.5 Super VL for Specialized Computer&#x2d;Use Agents | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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
 

 
 
 
 
 
 

 
Post-Train NVIDIA Nemotron 3.5 Super VL for Specialized Computer-Use Agents

 
 
 

 

 Nov 30, 2026
 

 

 By Chris Alexiuk 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

NVIDIA Nemotron 3.5 Super VL serves as the multimodal model that reads task instructions and visual observations to generate actions for a browser-based support workflow.

NeMo Gym connects the agent harness, application state, tools, and verifier so attempts can be executed and scored, while NeMo RL coordinates rollout collection and model updates using group relative policy optimization.

Training on the support-workflow-v1 dataset increases task success from 50% to 85% across 20 held-out test tasks, with the customized model succeeding on 7 previously failed tasks and regressing on none.

Rollout comparison shows the original model finds the correct customer and enters accurate details but saves with Normal priority instead of Urgent, while the customized model sets Urgent priority before saving and passes the verifier.

Next Steps

Reproduce the tutorial using the companion repository to establish a baseline, inspect rollouts, train, and compare the resulting model on held-out tasks.

Try the Agent Customization learning path for a hands-on learning experience.

Explore the NeMo Gym repository for environment components and the NeMo RL repository for training tools and recipes.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

Train Nemotron 3.5 Super VL on a browser workflow with NeMo Gym and NeMo RL, then measure where its behavior changes

Computer-use agents must understand what is on a screen and act on that understanding. For example, in a complete business workflow, they need to find the right customer, enter data in the correct field, and check if a request was saved.

Customization gives developers a way to adapt a model to these tasks. The challenge is deciding what to train on, defining what successful completion looks like, and checking whether training made the agent better.

In this tutorial, you’ll use NVIDIA Nemotron 3.5 Super VL, NeMo Gym, and NeMo RL to:

Turn a workflow into an environment with a measurable outcome.

Collect task attempts and train from verifiable rewards.

Compare the original and customized models on held-out tasks, including the actions behind the results.

What you’ll build

We’re going to build an agent that completes a support-request workflow in a browser-based test application. Given an instruction, the agent must find the correct customer record, retrieve the requested information, and submit a form with the right values.

Here is one task from the workflow:

Find the customer record for Example Company and create a support request for its open billing issue. Use the contact listed on the account, set the priority to Normal, and confirm that the request was saved.

The workflow runs in Support Desk Lab, with the environment code available in the companion repository and task data in the support-workflow-v1 dataset.

 
 

 
 

Figure 1. An example of the website and form that the computer use agent will fill

The output of the tutorial is a customized model artifact, a reusable environment and training configuration, and a comparison against the original model.

Video 1. Customize a computer-use agent with NVIDIA Nemotron, NeMo Gym, and NeMo RL.

What customization means for a computer-use agent

Post-training changes a model’s trainable parameters to adapt its behavior. For a computer-use agent, that could mean becoming more likely to select the correct interface element, fill a form accurately, or recover after an action fails.

This tutorial focuses on reinforcement learning (RL) with verifiable rewards. The model attempts a task, the environment checks the outcome, and the training system uses the resulting reward to update the model. For a guide on RL techniques, read Mastering Agentic Techniques: AI Agent RL.

Where NeMo Gym and NeMo RL fit

The model, environment, and trainer have different jobs:

Component

Role in this tutorial 

NVIDIA Nemotron 3.5 Super VL

Reads the task and visual observations and generates the next response or action.

NeMo Gym

Connects the task, agent harness, application state, tools, and verifier so an attempt can be executed and scored.

NeMo RL

Coordinates rollout collection and model updates using the rewards returned by the environment.

Table 1. Responsibilities of the model, environment, and training framework.

NeMo Gym provides the environment components used for evaluation and training. NeMo RL integrates with Gym for multi-step rollout collection, including GRPO workflows. See the NeMo Gym environment concepts and NeMo RL integration guide.

 
 

 
 

Figure 2. NeMo Gym connects the agent to a task and its verifier; NeMo RL uses the resulting rollouts to update the model.

Prerequisites

You’ll need access to the starting model checkpoint, GPU infrastructure for training and inference, and a test application that can be reset between attempts.

For more details, you can refer to the companion repository.

Customize Nemotron in three steps

The commands and task data below are abbreviated examples that illustrate the workflow. Use the companion repository for the complete, runnable commands and task files. 

Step 1: Get a baseline

First, prepare the workspace and launch the model and environment services.

# Build and start the tutorial container on the VM 
bash scripts/build_brev.sh 
bash scripts/start_brev.sh 
docker exec -it -w /workspace/tutorial support-workflow-tutorial bash 

# Define the stage helper and run preflight + environment checks 
export RUN_ID="support-$(date -u +%Y%m%dT%H%M%SZ)" 
flow() { python full_flow.py --run-id "$RUN_ID" --stage "$1" ...; } 
flow prepare

Before running a batch of tasks, execute one known successful sequence of actions and one known failure. Check that the application resets correctly and that the verifier returns the expected scores.

For a visual task, also inspect the screenshot the model receives. If the harness resizes images, its action coordinates must map back to the browser correctly. A mismatch here can look like a model failure.

Split tasks into training, validation, and test sets before training. Use the validation set to make development decisions and reserve the test set for the final comparison. Group related customer records or task variants when splitting so near-duplicates do not appear on both sides.

{
 "task_id": "support-040-0",
 "split": "validation",
 "instruction": "Find Example 040 Cedar Company, copy the contact and open billing issue, set Normal priority, and save the subject \"Billing follow-up 040.\"",
 "initial_state": {
 "customers": &#091;
 {"customer_id": "C040-1", "name": "Example 040 Cedar Company", "...": "..."},
 "... (4 additional distractor customer records)"
 ],
 "requests": &#091;]
 },
 "expected": {
 "customer_id": "C040-1",
 "contact": "contact.040.1@customer.example",
 "issue": "Invoice INV-0401 includes a duplicate service charge.",
 "priority": "Normal",
 "subject": "Billing follow-up 040"
 }
}

Now evaluate the original model on the validation tasks and save both the aggregate metrics and individual rollouts. Use these attempts to understand failures and refine the training setup; keep the test tasks reserved for the final comparison.

# Run baseline evaluation on the validation split
flow baseline-validation
cat "artifacts/full-flow/$RUN_ID/baseline-validation-summary.json"

The baseline completes 10 of 20 validation tasks. On support-040-1, it finds Example 040 Cedar Company, enters the correct access issue, contact, and subject, and finishes after 11 actions, leaving the saved request for C040-1 at Normal priority instead of the required Urgent priority. This rollout highlights the behavior we target during training.

Step 2: Train Nemotron on the workflow

With the baseline saved, we can train on the training split.

Our recipe uses group relative policy optimization, or GRPO. At a high level, it samples multiple attempts for a task and uses their relative rewards to guide the update. Attempts that complete the task provide a different learning signal from attempts that fail. NeMo RL provides GRPO implementations and configuration guidance.

Now, launch the tutorial’s training run.

# Verify the pipeline with a 2-update smoke test, then launch the 50-step training run
flow smoke
flow train

# In a second container shell, monitor progress, checkpoints, and saved rollouts
FLOW="artifacts/full-flow/$RUN_ID"
tail -f "$FLOW/orchestrator.log"
jq '.jobs.train' "$FLOW/state.json"
ls "$FLOW/train/logs/exp_001" "$FLOW/train/checkpoints"
find "$FLOW/train/rollouts" -name result.json | head

Monitor task success alongside training reward. Also inspect invalid actions, action counts, timeouts, and truncated conversations. A reward curve can rise even when the agent exploits an incomplete verifier or a subset of unusually easy tasks.

Step 3: Check what Nemotron learned

Now evaluate both the original and customized models on the test tasks reserved in Step 1. Keep these tasks out of training and checkpoint selection.

# Evaluate both the original and customized models on the locked test manifest
flow baseline-test
flow tuned-test

# Generate paired outcomes and the side-by-side comparison table
flow report
cat "artifacts/full-flow/$RUN_ID/report/comparison.csv"
cat "artifacts/full-flow/$RUN_ID/report/paired-results.csv"

Post-training increases task success from 50% to 85%, a gain of 35 percentage points across 20 held-out tasks. The customized model succeeds on 7 tasks that the original model failed and regresses on 0 tasks.

The rollout comparison shows how the improvement translates into actions. On support-050-1, the original model finds the right customer and enters the correct contact, issue, and subject, but saves the request with Normal priority instead of Urgent. The customized model sets the priority to Urgent before saving, producing the exact expected access request (Access follow-up 050 with Urgent priority) and passing the verifier.

 
 

 
 
Figure 3. Held-out task success after training

Adapt the workflow to your application

You can apply the same baseline, training, and evaluation process to another workflow. Start with a task that has a clear instruction, a repeatable initial state, and an outcome you can check.

For example, a request-entry task could become a scheduling or record-update task. The important changes are the task data, available actions, and verification rules. Reestablish the baseline whenever you change the environment or harness.

If performance is poor, inspect a few attempts before increasing the training budget. Broken coordinate mapping, an incomplete tool description, an overly short action limit, or an incorrect verifier can all prevent the model from receiving useful feedback.

Start customizing your computer-use agent

This workflow turns a verifiable computer-use task into a training signal that improves Nemotron 3.5 Super VL. NeMo Gym runs and scores the task attempts, and NeMo RL uses those attempts to update the model. The held-out evaluation shows how those updates improve task completion.

Start with the companion repository to reproduce the tutorial. Establish your baseline, inspect the rollouts, train, and compare the resulting model on held-out tasks.

For a hands-on learning experience, try the learning path Agent Customization. 

Explore the NeMo Gym repository for environment components and the NeMo RL repository for training tools and recipes.

Stay up to date on NVIDIA Nemotron by subscribing to NVIDIA news and following NVIDIA AI on LinkedIn, X, YouTube, and the Nemotron channel on Discord.

Access open Nemotron Models on Hugging Face and a collection of NIM microservices and Developer Examples on build.nvidia.com. 

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Agentic AI / Generative AI | General | NeMo | Nemotron | Intermediate Technical | Tutorial 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Chris Alexiuk
 
 

 
 Chris Alexiuk is a deep learning developer advocate at NVIDIA, working on creating technical assets that help developers use the incredible suite of AI tools available at NVIDIA. Chris comes from a machine learning and data science background, and he is obsessed with everything and anything about large language models.
 
 
 

 
 View all posts by Chris Alexiuk

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Use NVIDIA NeMo to Turn Agent Failures into Tests and Harness Fixes
 

 

 

 
 Use NVIDIA NeMo to Turn Agent Failures into Tests and Harness Fixes
 
 

 

 

 
 

 

 

 

 NVIDIA Nemotron 3.5 Super VL Powers Specialized Agents with Multimodal Reasoning
 

 

 

 
 NVIDIA Nemotron 3.5 Super VL Powers Specialized Agents with Multimodal Reasoning
 
 

 

 

 
 

 

 

 

 Route AI Agent Workloads Across Models with NVIDIA NeMo Switchyard
 

 

 

 
 Route AI Agent Workloads Across Models with NVIDIA NeMo Switchyard
 
 

 

 

 
 

 

 

 

 How to Run an Autoresearch Workflow with RL Agent Skills and NVIDIA NeMo
 

 

 

 
 How to Run an Autoresearch Workflow with RL Agent Skills and NVIDIA NeMo
 
 

 

 

 
 

 

 

 

 How to Build Custom AI Agents with NVIDIA NeMo Agent Toolkit Open Source Library
 

 

 

 
 How to Build Custom AI Agents with NVIDIA NeMo Agent Toolkit Open Source Library
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 How NVIDIA Uses AI Agents to Streamline AI Factory Operations
 

 

 

 
 How NVIDIA Uses AI Agents to Streamline AI Factory Operations
 
 

 

 

 
 

 

 

 

 Run AI Models for Edge Application Development with Just a Few Commands
 

 

 

 
 Run AI Models for Edge Application Development with Just a Few Commands
 
 

 

 

 
 

 

 

 

 Build Specialized Agents on a Stack You Control with NVIDIA NemoClaw
 

 

 

 
 Build Specialized Agents on a Stack You Control with NVIDIA NemoClaw
 
 

 

 

 
 

 

 

 

 Fine-Tuning NVIDIA Nemotron to Know Local Rules, Not Just Local Languages
 

 

 

 
 Fine-Tuning NVIDIA Nemotron to Know Local Rules, Not Just Local Languages
 
 

 

 

 
 

 

 

 

 ReplaySSM: Rethinking State Storage for Faster Hybrid-Model Decoding
 

 

 

 
 ReplaySSM: Rethinking State Storage for Faster Hybrid-Model Decoding
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
