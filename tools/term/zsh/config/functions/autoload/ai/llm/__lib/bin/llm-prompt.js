import { llmPrompt } from '../llmPrompt.js';

// Called by the llm-prompt wrapper, with the prompt on stdin
const [model, system] = process.argv.slice(2);

try {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
  }
  const prompt = Buffer.concat(chunks).toString('utf8');

  console.log(await llmPrompt({ model, system, prompt }));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
