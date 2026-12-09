# Make the executables of the given folders non-writable by the group
# In sandbox mode, nono refuses to execute files and folders that the group can write
# Usage:
# $ removeGroupWriteFromExecutables ~/.local/bin ~/.oroshi/scripts/bin

# Strip the group and other write bits from the files of the folders, from the symlink targets and from the folders of those targets
function removeGroupWriteFromExecutables() {
  local binaryFolder
  for binaryFolder in "$@"; do
    # Nothing to strip in a missing folder
    [[ ! -d "$binaryFolder" ]] && continue

    find "$binaryFolder" -not -path '*/node_modules/*' -perm /g+w,o+w -exec chmod g-w,o-w {} +

    # nono follows the symlinks: the target and its folder must not be group-writable either
    local symlinkTargets=(${(f)"$(find "$binaryFolder" -maxdepth 1 -type l -exec realpath {} +)"})
    # No symlink in this folder
    [[ ${#symlinkTargets} -eq 0 ]] && continue

    chmod g-w,o-w $symlinkTargets ${symlinkTargets:h}
  done
  return 0
}
