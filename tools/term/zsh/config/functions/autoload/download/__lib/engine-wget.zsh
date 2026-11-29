# Engine for any direct file URL, fetched with wget
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-wget.zsh
# $ dl-engine-wget-run "https://example.com/file.bin"        # Download in the current folder
# $ dl-engine-wget-command "https://example.com/file.bin"    # wget --continue --output-document 'file.bin' 'https://example.com/file.bin'
# $ dl-engine-wget-can-run-remote                            # Succeeds: plain wget runs on the NAS
# $ dl-engine-wget-probe "https://example.com/file.bin"      # file.bin▮1024
# $ dl-engine-wget-progress /path/to/folder file.bin         # 512
# --continue resumes a partial file, so the same URL can run again after a cancel

source "${${(%):-%x}:A:h}/url.zsh"

# Print the sh command line that downloads the URL in the current folder
function dl-engine-wget-command() {
  setopt local_options err_return

  # wget would name the file after the query string, token included
  local filename="$(dl-url-filename "$1")"
  local outputOption=""
  [[ "$filename" != "" ]] && outputOption="--output-document ${(qq)filename} "

  echo "wget --continue ${outputOption}${(qq)1}"
}

# Download the URL in the current folder
function dl-engine-wget-run() {
  setopt local_options err_return

  local command="$(dl-engine-wget-command "$1")"
  # Split the command line like the shell does, then remove its quotes
  "${(@Q)${(@z)command}}"
}

# Print the title and the total size in bytes, the size is empty when unknown
function dl-engine-wget-probe() {
  setopt local_options err_return

  local url="$1"
  local headers=""
  headers="$(wget \
    --spider \
    --server-response \
    "$url" 2>&1)" || true

  # Keep the last Content-Length, because redirects print one per response
  local sizes=(${(f)"$(grep --ignore-case --only-matching '^ *content-length: *[0-9]*' <<<"$headers")"})
  local size="${sizes[-1]//[^0-9]/}"

  echo "$(dl-url-filename "$url")▮${size}"
}

# Print the bytes already in the destination, 0 when there is no file yet
function dl-engine-wget-progress() {
  setopt local_options err_return

  local file="$1/$2"

  # Nothing was written yet
  if [[ ! -f "$file" ]]; then
    echo 0
    return 0
  fi

  stat --format '%s' "$file"
}

# Succeed: wget exists on the NAS, so the engine can run on a remote host
function dl-engine-wget-can-run-remote() {
  return 0
}
