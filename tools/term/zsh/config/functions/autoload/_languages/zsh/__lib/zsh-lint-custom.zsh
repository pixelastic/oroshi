# Defines zsh-lint-custom() for use by zsh-lint
# Sourced by the orchestrator — not standalone, no shebang
#
# Usage (called by the orchestrator):
# $ zsh-lint-custom file.zsh [file2.zsh ...]

# Capture directory at source time ($0 is the file path when sourced, not inside a function)
_zshLintRulesDir="${0:A:h}/../__rules"

function zsh-lint-custom() {
  # Source all rule files (comment a line to disable a rule)
  source "${_zshLintRulesDir}/rule-no-manual-arg-parsing.zsh"
  source "${_zshLintRulesDir}/rule-no-grouped-locals.zsh"
  source "${_zshLintRulesDir}/rule-local-or-return.zsh"
  source "${_zshLintRulesDir}/rule-no-external-basename.zsh"
  source "${_zshLintRulesDir}/rule-no-while-read.zsh"
  source "${_zshLintRulesDir}/rule-single-equals-in-test.zsh"
  source "${_zshLintRulesDir}/rule-no-split-local.zsh"
  source "${_zshLintRulesDir}/rule-no-dash-z.zsh"
  source "${_zshLintRulesDir}/rule-no-dash-n.zsh"
  source "${_zshLintRulesDir}/rule-no-or-guard.zsh"
  source "${_zshLintRulesDir}/rule-no-and-block.zsh"
  source "${_zshLintRulesDir}/rule-no-or-block.zsh"
  source "${_zshLintRulesDir}/rule-no-chained-and.zsh"
  source "${_zshLintRulesDir}/rule-no-double-negative.zsh"
  source "${_zshLintRulesDir}/rule-no-arith-flag-test.zsh"
  source "${_zshLintRulesDir}/rule-missing-set-e.zsh"
  source "${_zshLintRulesDir}/rule-missing-err-return.zsh"
  source "${_zshLintRulesDir}/rule-command-too-long.zsh"
  source "${_zshLintRulesDir}/rule-missing-icons-load.zsh"
  source "${_zshLintRulesDir}/rule-missing-colors-load.zsh"
  source "${_zshLintRulesDir}/rule-missing-projects-load.zsh"
  source "${_zshLintRulesDir}/rule-missing-filetypes-load.zsh"
  source "${_zshLintRulesDir}/rule-use-echoerr.zsh"
  source "${_zshLintRulesDir}/rule-no-local-subshell-guard.zsh"
  source "${_zshLintRulesDir}/rule-missing-doc-comment.zsh"
  source "${_zshLintRulesDir}/rule-no-trailing-pipe.zsh"
  source "${_zshLintRulesDir}/rule-no-field-substring.zsh"
  source "${_zshLintRulesDir}/rule-missing-bare-glob-qual.zsh"
  source "${_zshLintRulesDir}/rule-missing-help-handler.zsh"

  lint-custom-run \
    --disable-prefix 'zsh-lint' \
    zshLintRule_noManualArgParsing \
    zshLintRule_noGroupedLocals \
    zshLintRule_localOrReturn \
    zshLintRule_noExternalBasename \
    zshLintRule_noWhileRead \
    zshLintRule_singleEqualsInTest \
    zshLintRule_noSplitLocal \
    zshLintRule_noDashZ \
    zshLintRule_noDashN \
    zshLintRule_noOrGuard \
    zshLintRule_noAndBlock \
    zshLintRule_noOrBlock \
    zshLintRule_noChainedAnd \
    zshLintRule_noDoubleNegative \
    zshLintRule_noArithFlagTest \
    zshLintRule_missingSetE \
    zshLintRule_missingErrReturn \
    zshLintRule_commandTooLong \
    zshLintRule_missingIconsLoad \
    zshLintRule_missingColorsLoad \
    zshLintRule_missingProjectsLoad \
    zshLintRule_missingFiletypesLoad \
    zshLintRule_useEchoerr \
    zshLintRule_noLocalSubshellGuard \
    zshLintRule_missingDocComment \
    zshLintRule_noTrailingPipe \
    zshLintRule_noFieldSubstring \
    zshLintRule_missingBareGlobQual \
    zshLintRule_missingHelpHandler \
    -- "$@"
}
