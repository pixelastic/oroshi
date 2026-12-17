import { formatStats } from '../formatStats.js';
import { llmPrompt, llmPromptWithStats } from '../llmPrompt.js';

// Called by the llm-prompt wrapper, with the prompt on stdin
const [model, system, withStats] = process.argv.slice(2);

try {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
  }
  const prompt = Buffer.concat(chunks).toString('utf8');

  if (withStats === '1') {
    const { text, stats } = await llmPromptWithStats({ model, system, prompt });
    console.log(text);
    console.error(`\n${formatStats(stats)}`);
  } else {
    console.log(await llmPrompt({ model, system, prompt }));
  }
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
