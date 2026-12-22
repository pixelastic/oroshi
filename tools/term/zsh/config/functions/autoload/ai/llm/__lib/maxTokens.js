// Output cap of every call, whichever the provider. Claude Opus needs at most
// ~1,400 tokens on the benchmark problems, so 16,384 leaves room for a short
// reasoning. A call cut off at this limit is a failed run: it passes 0 tests,
// keeps its cost and duration, and is never retried. The Reliability of the
// Model counts it
/** Maximum number of tokens a Model may write in one reply */
export const MAX_TOKENS = 16384;
