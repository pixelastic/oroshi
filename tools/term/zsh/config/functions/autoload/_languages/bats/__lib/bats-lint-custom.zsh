# Defines bats-lint-custom() for use by bats-lint
# Sourced by the orchestrator — not standalone, no shebang
#
# Usage (called by the orchestrator):
# $ bats-lint-custom file.bats [file2.bats ...]

# Capture directory at source time ($0 is the file path when sourced, not inside a function)
_batsLintRulesDirectory="${0:A:h}/../__rules"

function bats-lint-custom() {
  # Source all rule files
  source "${_batsLintRulesDirectory}/rule-no-run-zsh.zsh"
  source "${_batsLintRulesDirectory}/rule-no-inline-function.zsh"
  source "${_batsLintRulesDirectory}/rule-no-top-level-var.zsh"
  source "${_batsLintRulesDirectory}/rule-prefer-batch-mock.zsh"
  source "${_batsLintRulesDirectory}/rule-no-shebang.zsh"
  source "${_batsLintRulesDirectory}/rule-no-boilerplate-teardown.zsh"
  source "${_batsLintRulesDirectory}/rule-no-single-bracket.zsh"
  source "${_batsLintRulesDirectory}/rule-no-inline-jq-assertion.zsh"

  lint-custom-run \
    --disable-prefix 'bats-lint' \
    batsLintRule_noRunZsh \
    batsLintRule_noInlineFunction \
    batsLintRule_noTopLevelVar \
    batsLintRule_preferBatchMock \
    batsLintRule_noShebang \
    batsLintRule_noBoilerplateTeardown \
    batsLintRule_noSingleBracket \
    batsLintRule_noInlineJqAssertion \
    -- "$@"
}
