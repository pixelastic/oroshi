# Defines zsh-lint-custom() for use by zsh-lint
# Sourced by the orchestrator — not standalone, no shebang
#
# Usage (called by the orchestrator):
# $ zsh-lint-custom file.zsh [file2.zsh ...]

# Capture directory at source time ($0 is the file path when sourced, not inside a function)
_zshLintRulesDirectory="${0:A:h}/../__rules"

function zsh-lint-custom() {
  # Source all rule files (comment a line to disable a rule)
  source "${_zshLintRulesDirectory}/rule-no-manual-arg-parsing.zsh"
  source "${_zshLintRulesDirectory}/rule-no-grouped-locals.zsh"
  source "${_zshLintRulesDirectory}/rule-local-or-return.zsh"
  source "${_zshLintRulesDirectory}/rule-no-external-basename.zsh"
  source "${_zshLintRulesDirectory}/rule-no-while-read.zsh"
  source "${_zshLintRulesDirectory}/rule-single-equals-in-test.zsh"
  source "${_zshLintRulesDirectory}/rule-no-split-local.zsh"
  source "${_zshLintRulesDirectory}/rule-no-dash-z.zsh"
  source "${_zshLintRulesDirectory}/rule-no-dash-n.zsh"
  source "${_zshLintRulesDirectory}/rule-no-or-guard.zsh"
  source "${_zshLintRulesDirectory}/rule-no-and-block.zsh"
  source "${_zshLintRulesDirectory}/rule-no-or-block.zsh"
  source "${_zshLintRulesDirectory}/rule-no-chained-and.zsh"
  source "${_zshLintRulesDirectory}/rule-no-double-negative.zsh"
  source "${_zshLintRulesDirectory}/rule-no-arith-flag-test.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-set-e.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-err-return.zsh"
  source "${_zshLintRulesDirectory}/rule-command-too-long.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-icons-load.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-colors-load.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-projects-load.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-filetypes-load.zsh"
  source "${_zshLintRulesDirectory}/rule-use-echoerr.zsh"
  source "${_zshLintRulesDirectory}/rule-no-local-subshell-guard.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-doc-comment.zsh"
  source "${_zshLintRulesDirectory}/rule-no-trailing-pipe.zsh"
  source "${_zshLintRulesDirectory}/rule-no-field-substring.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-bare-glob-qual.zsh"
  source "${_zshLintRulesDirectory}/rule-missing-help-handler.zsh"
  source "${_zshLintRulesDirectory}/rule-no-short-flags.zsh"
  source "${_zshLintRulesDirectory}/rule-no-abbreviated-names.zsh"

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
    zshLintRule_noShortFlags \
    zshLintRule_noAbbreviatedNames \
    -- "$@"
}
