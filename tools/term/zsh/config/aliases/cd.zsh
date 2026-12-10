# Allow moving to a directory without typing cd
setopt AUTO_CD
# Do not display the name of the directory we moved to
setopt CD_SILENT

alias .....='../../../..'
alias ....='../../..'
alias ...='../..'
alias cdl='cd ~/local/'
alias cdo='cd ~/.oroshi/'
alias cdop='cd ~/local/opt/'
alias cdc='cd ~/local/clone/'
alias cdde='cd ~/local/dev/'
alias cds='cd "$OROSHI_FOLDER_STATE"'
alias cdw='cd "$OROSHI_FOLDER_WORKTREES"'
alias cdsc='cd ~/local/scratch/'
alias cdd="cd ~/Dropbox/tim/"
alias cdp="cd ~/Dropbox/tim/paperwork/"
alias cdi="cd ~/Dropbox/tim/ids/"
alias cdsov='cd ~/local/tmp/sov/'
alias cdt='cd ~/local/tmp/'
alias cd-='cd -'
