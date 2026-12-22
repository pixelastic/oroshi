// Output cap of every call, whichever the provider. Claude Opus needs at most
// ~1,400 tokens on the benchmark problems, so 16,384 leaves room for a short
// reasoning. A Model that spends all of it is looping, not thinking: the call
// is a failed run of the Model, not a limit of ours
/** Maximum number of tokens a Model may write in one reply */
export const MAX_TOKENS = 16384;
