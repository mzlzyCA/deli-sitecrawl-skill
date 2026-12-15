Build Tool&#x2d;Calling Parsers in Rust with AI Agents | NVIDIA Technical Blog

 
 

 
 
 
 
 
 
 
 
 
 
 

 
 
 

 

 

 
 
 
 

 

 
 
 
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

 
 

 
Build Tool-Calling Parsers in Rust with AI Agents

 
 
 

 

 Nov 19, 2026
 

 

 By Keiven Chang, Indrajit Maloji Bhosale, Krishnan Prashanth, Zhongdao Ren and Ryan McCormick 

 

 

 

 

	
 
 Like

 

 

 
 Discuss (0)
 
 

 

 

 

 

 

 

 

 
L

 
T

 
F

 
R

 
E

 
 

 
 
	
	
 

 
	
AI-Generated Summary

	
 

	
	

	

	

 

frontend-crates provides reusable Rust components that parse tool calls from large language model outputs into structured events for applications.

The parsers handle malformed, incomplete, and streaming inputs by following documented recovery rules rather than guessing model intent, preserving valid data without leaking model-specific markup.

A shared Conformance Corpus pairs model-specific inputs with expected GOLDEN outputs, enabling behavioral tests such as UNIFIED.* cases to be reused across model families including Beam, GPT-OSS, Muse Spark, and NVIDIA Nemotron 3.

Developers create new parsers by defining a GOLDEN test set adapted from UNIFIED.* cases, implementing the parser against the model's grammar, and validating results with the local conformance report.

Guided decoding support constrains generation to the model's markers and argument schema to reduce malformed calls, while parser recovery checks remain necessary for truncation and semantic errors.

An example demonstrates using the NVIDIA Nemotron parser from the dynamo-parsers-v2 crate to process streamed chunks and produce ordered reasoning and tool-call events.

Next Steps

Explore the frontend-crates repository to access parser source code, fixtures, and implementation instructions.

Review the Parser Conformance Table to compare parser behavior across model families.

Follow the latest repository instructions for adding a day-0 tool-calling parser.

	

	
 
Powered by NVIDIA Nemotron. AI-generated content may summarize information incompletely. Verify important information. Learn more

 

 

A tool call can arrive in pieces, an argument can be cut short, or model-specific markup can leak into the answer. A frontend parser turns that output, received as token IDs or decoded text, into visible text, reasoning, and tool calls an application can use.

In this post, you&#8217;ll learn how tool-call parsing works and use an AI agent to build a parser for a new model. You&#8217;ll start with a weather request and a human-reviewed test set, using frontend-crates, the reusable Rust components behind NVIDIA Dynamo tool-calling parsers.

Suppose you ask for the weather in Paris. The model may generate reasoning followed by a get_weather call with a city argument. The frontend prepares and tokenizes the prompt, then an inference engine runs the LLM to generate tokens. The parser consumes token IDs or decoded text and separates reasoning, visible text, and tool calls in order. A protocol adapter turns those events into an OpenAI-compatible response, using the same parsing path for batch JSON and streaming updates.

 
 

 
 
Figure 1. The LLM generates tokens; the parser accepts token IDs or decoded text before response shaping

The tricky part is recognizing where each piece starts and ends. A call can be malformed or incomplete, a marker can appear inside an argument, or ordinary text can surround the call. The parser has to handle these boundaries without losing data, duplicating calls, or leaking model-specific markup.

Returning to the weather request: the model might stop halfway through a city name or call a tool that wasn&#8217;t offered. Either can disrupt the agent&#8217;s next action. The following NVIDIA Nemotron examples show these two failures.

Syntax error. The argument and tool-call frame never close, so no complete call can be parsed.

</think><tool_call>
<function=get_weather><parameter=city>Par

Semantic error. The frame is valid, but the named tool is absent from the request.

</think><tool_call>
<function=unknown_tool><parameter=city>Paris</parameter></function>
</tool_call>

These failures require different handling. If the model names an unavailable tool, the parser reports the call it received, and the serving layer validates tool availability, authorization, schema, and call policy. Changing the tool name would hide what the model actually generated.

An incomplete call is harder to judge while the stream is open. The rest of the city name may arrive in the next chunk, and a marker can split across chunks, too. Emit too early and syntax leaks into the answer; wait too long and ordinary text gets delayed. The parser needs consistent rules for what to emit, what to buffer, and how to handle the end of the stream.

A parser can encounter an unbounded range of inputs. With invalid input, it must follow documented recovery rules rather than guess the model&#8217;s intent. Even a syntactically valid call that conforms to the schema can be the wrong choice for the user&#8217;s request. The parser needs a consistent grammar and recovery policy so it can preserve valid data without inventing calls or leaking model-specific markup.

To check those decisions, frontend-crates pairs model outputs with expected results in a shared Conformance Corpus.

Using the Conformance Corpus

Use the Conformance Corpus to check how applicable parsers handle behavior first observed in one model. Its language-neutral YAML fixtures pair fixed input with expected output, so Rust parsers and Python references can run the same cases. A regression test for leaked markup, duplicate calls, or lost arguments can cover other families when adapted to their grammars.

For a new parser, start with all UNIFIED.* cases across model families. They cover complete, malformed, truncated, multiple, and interleaved calls, plus streaming boundaries and end-of-input behavior. Adapt inputs to your model&#8217;s grammar and request settings, add model-specific edge cases, and explain exclusions. You can&#8217;t test every possible output, but you can reuse cases from other formats.

Table 1 shows the UNIFIED.1-tool_only case from the Parser Conformance Table. In this example, the GOLDEN test set pairs four model-specific inputs with the same expected result: get_weather with city set to Paris. The markers differ, but each case tests the same behavior. Adapting the input format makes the same behavioral test reusable across models.

Model

Native input

Beam

<|start|>assistant to=get_weather<|channel|>analysis <|constrain|>xml<|message|><rfl:parameter name="city">
Paris
</rfl:parameter><|call|>

GPT-OSS

<|start|>assistant<|channel|>commentary to=functions.get_weather <|constrain|>json<|message|>{"city": "Paris"}<|call|>

Muse Spark

<|start|>assistant to=get_weather<|message|><atem:function_calls>
<atem:invoke name="get_weather">
<atem:parameter name="city">Paris</atem:parameter>
</atem:invoke>
</atem:function_calls><|eom|>

NVIDIA Nemotron 3

</think><tool_call>
<function=get_weather>
<parameter=city>
Paris
</parameter>
</function>
</tool_call>

Table 1. Model-specific inputs with the same expected GOLDEN output: get_weather({&#8220;city&#8221;:&#8221;Paris&#8221;})

Tutorial: Create a new parser

Now you can create a parser for a model that frontend-crates doesn&#8217;t support yet. Ask your AI agent to read this post and work through the tutorial, starting with the prompt in step 1. Your model’s specification defines the grammar; the shared cases provide behaviors to test.

You&#8217;ll need a frontend-crates checkout, Rust and Cargo, and the conformance dependencies. The parser exercise runs on a CPU using fixed test fixtures, so you don&#8217;t need a GPU. End-to-end testing also requires a working Dynamo runtime, discovery services, and hardware for your model. When you’re ready to test end-to-end, launch the tests with Dynamo runtime on the actual model and GPU(s).

The workflow in Figure 2 starts with the model&#8217;s grammar, recovery rules, and reviewed GOLDEN expectations. The agent writes or fixes the parser, runs tests, and uses failures to guide the next change. If it proposes changing the expected behavior, review that decision before accepting it.

Test your parser end to end with real models before claiming deployment support. Plan time to allocate a machine, load the model, initialize the runtime, and run your own test cases. Turn failures into unit tests for the agent, then rerun the end-to-end test to check the fix.

 
 

 
 
Figure 2. Iterate with unit tests, then test with real models. Turn end-to-end failures into regression tests before continuing

1. Start with a prompt

Give the agent this prompt: In the frontend-crates checkout, follow .agents/skills/tool-parser-generator/SKILL.md to create a v2 Unified parser for [MODEL_NAME]. Research its grammar and prepare the GOLDEN test set, adapting applicable UNIFIED.* cases. Pause for human review. After approval, implement, validate, and provide the local conformance report URL for human inspection.

2. Define the GOLDEN test set

The GOLDEN test set defines the behavior your parser will be tested against. Use the prompt in step 1 to have the agent generate an initial test set in conformance/fixtures-unified-v2/families/<name>/inputs_and_golden.yaml, independently of parser results. Each case pairs an input with its expected output, called GOLDEN. If those expectations are wrong, the parser can pass the tests and still behave incorrectly.

The following example pairs an input with its expected GOLDEN output. It omits request definitions, tools, initialization, and chunk settings; the existing nemotron_v3/inputs_and_golden.yaml shows the full format.

family: nemotron_v3
cases:
 UNIFIED.tool_only.nemotron_v3:
 input: |-
 </think><tool_call>
 <function=get_weather>
 <parameter=city>Paris</parameter>
 </function></tool_call>
 golden:
 - kind: tool_call
 name: get_weather
 arguments: {city: Paris}

Ask the agent for an adversarial review, then go through the set manually, case by case. The initial test set may contain errors because expected behavior depends on context the agent may not have. Review it against the following sources and requirements:

The model format and API specification.

The reference implementation.

Other parsers, including vLLM and SGLang.

The grammar, tool schema, and request settings.

Relevant forum discussions and existing tickets.

Caller needs and recovery costs in latency and complexity.

Where sources disagree, you may need to make a judgment call. Write down the recovery rule and why you chose it, and document the reason for any GOLDEN change. Expectations should follow that decision, not the parser&#8217;s output.

3. Implement the parser and inspect the results

After reviewing the GOLDEN test set, ask the agent to continue: build the parser, run all applicable UNIFIED.* cases and shared regression tests, and fix the failures. Have it recapture results, generate conformance/CONFORMANCE_v2.html locally, and provide the local report URL so you can inspect its work.

Open that URL in your browser. The local report uses the published Parser Conformance Table&#8216;s interface with your local results. Inspect each case&#8217;s input, request settings, GOLDEN, and recorded output. Investigate regressions and missing captures. Green means the output matches GOLDEN, so the table depends on the expectations you reviewed. Figure 3 shows the report interface.

 
 

 
 
Figure 3. Screen capture of single and multiple tool-call cases in the Parser Conformance Table, filtered to Beam, GPT-OSS, Muse Spark, and NVIDIA Nemotron 3

Guided-decoding support

The agent&#8217;s implementation step also covers guided decoding, which can reduce malformed calls by constraining generation to the model&#8217;s markers and argument schema. Ask your agent to follow “Add and validate structural tags” in the parser README and “Implement and validate” in the agent skill. These instructions cover builder registration, grammar tests, and backend qualification. Guided decoding can&#8217;t ensure that the model chooses the right city or prevent truncation, so keep the parser&#8217;s recovery checks.

Common gotchas: speed, streaming, and memory

Passing correctness tests is only a starting point for an agent-generated parser. The implementation may still be slow or use too much memory. Try plain text, tool calls, long arguments, and malformed input with large and tiny chunks. Measure throughput, time to the first event, and memory use on the same build and hardware. Double the input length to spot code that keeps rescanning or copying what it already read.

With streaming, watch what the caller receives as each chunk arrives. A parser can return the right final result and still make the caller wait until the end. Replay short fixtures at every split point, then try one-character and mixed chunks, including splits inside markers, escaped quotes, and arguments. Check that events arrive in order and arguments stay intact. If events are queued, test a slow consumer and cancellation too.

Also try cutting the stream off halfway through a marker or argument. Check that recovery follows the documented rule without leaking markup, duplicating calls, or losing valid text. The parser should handle the input it received without guessing the missing pieces.

Test text containing examples of the model’s format as well as tool calls against the documented grammar and quote-handling policy. The current v2 default treats recognized markers as structural even inside quoted prose, so quotation marks alone do not keep a complete tool-call example in ordinary text. Record the configured policy and test its expected behavior.

Give the agent this prompt to check for common gotchas:

Check this parser for common gotchas. Benchmark speed and memory with short, long, and malformed inputs using different chunk sizes. Look for repeated scanning, copying, or growing buffers. Verify that output arrives incrementally and stays correct across chunk boundaries and truncation. Where queues exist, test a slow consumer, backpressure, and cancellation. Check literal format examples and real tool calls against the documented grammar and configured quote-handling policy. Report measurements, reproducible failures, and anything you could not verify.

How to use the parser crate in your own Rust project

Choose a parser whose grammar matches your model. This example uses the existing NVIDIA Nemotron parser and splits both a marker and the city name across chunks.

This example was tested with Rust 1.96.1 and dynamo-parsers-v2 0.10.3. Run cargo new parser-demo, then cd parser-demo. Add the following entries under [dependencies] in Cargo.toml:

anyhow = "1"
dynamo-parsers-v2 = "=0.10.3"
serde_json = "1"

Replace src/main.rs with:

use dynamo_parsers_v2::{
 Tool, UnifiedParserInit, UnifiedParserOutput, create_unified_parser_for_family,
};
use serde_json::json;

fn main() -> anyhow::Result<()> {
 let tools = &#91;Tool {
 name: "get_weather".into(),
 description: None,
 parameters: json!({"type":"object","properties":{"city":{"type":"string"}},"required":&#91;"city"]}),
 strict: None,
 }];
 let mut parser = create_unified_parser_for_family("nemotron_v3", &tools)?;
 parser.initialize_request(UnifiedParserInit::default())?;
 let mut output = UnifiedParserOutput::default();
 for chunk in &#91;
 "Check the forecast.</think><tool_",
 "call><function=get_weather><parameter=city>Par",
 "is</parameter></function></tool_call>",
 ] {
 let mut delta = UnifiedParserOutput::default();
 parser.parse_into(chunk, &mut delta)?;
 output.append(&mut delta);
 }
 output.append(&mut parser.finish()?);
 println!("{}", serde_json::to_string(&output.assembled())?);
 Ok(())
}

Run cargo generate-lockfile, then cargo run --locked. The result contains reasoning followed by a get_weather call with city set to Paris:

&#91;{"kind":"reasoning","text":"Check the forecast."},
 {"kind":"tool_call","name":"get_weather","arguments":{"city":"Paris"}}]

Keep one initialized parser for each request choice.

create_unified_parser_for_family selects the grammar.

initialize_request sets the starting state.

parse_into consumes each chunk.

Finalize once: use finish() for truncation, cancellation, or the end of the transport stream. Use finish_at_eos() only for a backend-confirmed grammar-ending end-of-sequence (EOS) signal.

Use assembled() for the ordered results.

In a streaming application, forward the events in delta.events after each parse_into call and the events returned by finish(). This example collects the events to print the final output. Before executing tools, validate completed calls for tool availability, authorization, schema, and call policy.

Get started

To build a parser for your model, start with the source, fixtures, and instructions in frontend-crates and adapt an existing test case. Give your agent the model&#8217;s format specification and the repository instructions, then use the Parser Conformance Table to check the parser’s recorded output against GOLDEN. When you open an issue or pull request, include the exact failing input, case identifier, and test results so reviewers can reproduce the behavior.

You can use these parsers in your own Rust project or as part of NVIDIA Dynamo, an inference framework that uses frontend-crates. Before you begin, check the latest repository instructions so you and your agent follow the current steps.

Acknowledgements

Jesse Gu, Alec Flowers, Dong Xu, Qi Wang, and the many partners and proofreaders who helped with this blog and frontend-crates.

 

 

 
 Discuss (0)
 
 

 
 

 

 

	
 
 Like

 

 

 

 

 
Tags

 

 

 Agentic AI / Generative AI | Developer Tools & Techniques | General | Dynamo | Nemotron | Intermediate Technical | Tutorial | Inference Performance 

 

 

 

 

 

 About the Authors
 

 

 

 

 
 

 

 
 About Keiven Chang
 
 

 
 Keiven Chang is a senior system software engineer on the NVIDIA Dynamo team, with a background in distributed systems and inference. He holds a master’s degree from UCLA and a bachelor’s degree from UC Berkeley, both in computer science.
 
 
 

 
 View all posts by Keiven Chang

 
 

 

 

 

 

 
 

 

 
 About Indrajit Maloji Bhosale
 
 

 
 Indrajit Maloji Bhosale is a senior system software engineer on the NVIDIA Dynamo team, working on the Dynamo runtime for LLM inference, with a focus on agentic workflows, multimodal inference, and new-model enablement across backends. He holds a master’s degree in computer systems and networking from Carnegie Mellon University.
 
 
 

 
 View all posts by Indrajit Maloji Bhosale

 
 

 

 

 

 

 
 

 

 
 About Krishnan Prashanth
 
 

 
 Krishnan Prashanth is a software engineer on NVIDIA Dynamo, where he works on high-performance distributed inference, with a focus on agentic and multimodal workflows across data center infrastructure. He holds a bachelor’s and a master’s degree in computer science from Texas A&M University.
 
 
 

 
 View all posts by Krishnan Prashanth

 
 

 

 

 

 

 
 

 

 
 About Zhongdao Ren
 
 

 
 Zhongdao Ren is a senior software engineer on the NVIDIA Dynamo team, specializing in high-performance distributed AI inference and agentic workflows. He has a background in high-performance computing, large-scale distributed systems, and data center infrastructure. He holds a master’s degree in computational science from the University of California, San Diego.
 
 
 

 
 View all posts by Zhongdao Ren

 
 

 

 

 

 

 
 

 

 
 About Ryan McCormick
 
 

 
 Ryan McCormick is an engineering manager on the NVIDIA Dynamo team, focused on high-performance distributed inference, self-hosted agents at scale, and optimizing multimodal workloads across datacenter infrastructure. He holds bachelor’s degrees in Computer Science and Mathematics from Binghamton University.
 
 
 

 
 View all posts by Ryan McCormick

 
 

 

 

 

 

 

 

 

 

 
Comments

 

 

 

 

 

 
 
Comments are closed.

	

 

 

 

 

 

 

 

 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 TensorRT Edge-LLM Completes the MLPerf Edge Agentic Benchmark 6.4x Faster on Jetson AGX Thor
 

 

 

 
 TensorRT Edge-LLM Completes the MLPerf Edge Agentic Benchmark 6.4x Faster on Jetson AGX Thor
 
 

 

 

 
 

 

 

 

 Co-Designing AI Models Using Speculative Decoding for Faster LLM Inference
 

 

 

 
 Co-Designing AI Models Using Speculative Decoding for Faster LLM Inference
 
 

 

 

 
 

 

 

 

 Streaming Tokens and Tools: Multi-Turn Agentic Harness Support in NVIDIA Dynamo 
 

 

 

 
 Streaming Tokens and Tools: Multi-Turn Agentic Harness Support in NVIDIA Dynamo 
 
 

 

 

 
 

 

 

 

 Building AI Agents with NVIDIA NIM Microservices and LangChain
 

 

 

 
 Building AI Agents with NVIDIA NIM Microservices and LangChain
 
 

 

 

 
 

 

 

 

 How to Get Better Outputs from Your Large Language Model
 

 

 

 
 How to Get Better Outputs from Your Large Language Model
 
 

 

 

 
Related posts

 

 

 

 
 

 

 

 

 Co-Designing Sparse Attention for Efficient Long-Context Inference
 

 

 

 
 Co-Designing Sparse Attention for Efficient Long-Context Inference
 
 

 

 

 
 

 

 

 

 When One GPU Isn’t Enough: Serving GLM-5.3 Across Two NVIDIA DGX Stations with vLLM
 

 

 

 
 When One GPU Isn’t Enough: Serving GLM-5.3 Across Two NVIDIA DGX Stations with vLLM
 
 

 

 

 
 

 

 

 

 3 Ways to Boost MoE Inference on NVIDIA DGX Spark
 

 

 

 
 3 Ways to Boost MoE Inference on NVIDIA DGX Spark
 
 

 

 

 
 

 

 

 

 ReplaySSM: Rethinking State Storage for Faster Hybrid-Model Decoding
 

 

 

 
 ReplaySSM: Rethinking State Storage for Faster Hybrid-Model Decoding
 
 

 

 

 
 

 

 

 

 Simplifying Model Serving Across Multiple GPUs with NVIDIA TensorRT Multi-Device Integration in NVIDIA Dynamo-Triton
 

 

 

 
 Simplifying Model Serving Across Multiple GPUs with NVIDIA TensorRT Multi-Device Integration in NVIDIA Dynamo-Triton
 
 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 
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
