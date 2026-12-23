# Allow moving to a directory without typing cd
setopt AUTO_CD
# Do not display the name of the directory we moved to
setopt CD_SILENT

alias .....='../../../..'
alias ....='../../..'
alias ...='../..'
alias cdc='cd "$OROSHI_FOLDER_CLONE"'
alias cdd='cd "$OROSHI_FOLDER_DEV"'
alias cdl='cd ~/local/'
alias cdo='cd "$OROSHI_ROOT_MAIN"'
alias cds='cd "$OROSHI_FOLDER_STATE"'
alias cdt='cd "$OROSHI_FOLDER_TMP"'
alias cdw='cd "$OROSHI_FOLDER_DEV"'
alias cd-='cd -'
