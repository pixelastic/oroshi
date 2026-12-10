# Allow moving to a directory without typing cd
setopt AUTO_CD
# Do not display the name of the directory we moved to
setopt CD_SILENT

alias .....='../../../..'
alias ....='../../..'
alias ...='../..'
alias cdl='cd ~/local/'
alias cdo='cd ~/.oroshi/'
alias cds='cd "$OROSHI_FOLDER_STATE"'
alias cdw='cd "$OROSHI_FOLDER_WORKTREES"'
alias cdp='cd "$OROSHI_FOLDER_PLANS"'
alias cdd="cd ~/Dropbox/tim/"
alias cdt='cd ~/local/tmp/'
alias cd-='cd -'
