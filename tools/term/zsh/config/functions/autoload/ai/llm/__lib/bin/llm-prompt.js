import { formatJson } from '../formatJson.js';
import { formatStats } from '../formatStats.js';
import { llmPrompt, llmPromptWithStats } from '../llmPrompt.js';

// Called by the llm-prompt wrapper, with the prompt on stdin
const [model, system, withStats, asJson] = process.argv.slice(2);

try {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
  }
  const prompt = Buffer.concat(chunks).toString('utf8');

  if (asJson === '1') {
    const { text, stats } = await llmPromptWithStats({ model, system, prompt });
    console.log(formatJson({ text, stats, withStats: withStats === '1' }));
  } else if (withStats === '1') {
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
