# Custom completions
#
# We map in this file which completion functions to call with which commands
# Completion functions start with _ and are stored in ./compdef/
#
# To make dev and debug easier, those completion functions actually call real
# function (starting with complete- instead of the _) that are autoloaded and
# can be manually tested. Those functions are stored in
# ./functions/autoload/completion
#
# Sources:
# https://unix.stackexchange.com/questions/239528/dynamic-zsh-autocomplete-for-custom-commands
# https://unix.stackexchange.com/questions/27236/zsh-autocomplete-ls-command-with-directories-only
# https://github.com/zsh-users/zsh-completions/blob/master/zsh-completions-howto.org
#
# Note: Because of compdef cache, compdef association defined here can stay
# active even if deleted from this file. To be sure to remove them:
# - oroshi-reload-completion
# - reload the shell
source help-check || return 0

source ${0:A:h}/compdef-glob-from-group.zsh

# 📦️ Archives {{{
compdef "_files -g '$(compdef-glob-from-group archive)'" \
  extract
# }}}
# 🐋 Docker {{{
compdef _docker-images-remote \
  docker-image-pull
compdef _docker-images-local-ids \
  docker-image-name
compdef _docker-images-local-names \
  docker-image-list \
  docker-image-count
compdef _docker-images-local-with-tags \
  docker-container-count \
  docker-image-comment \
  docker-image-copy \
  docker-image-exists \
  docker-image-id \
  docker-image-push \
  docker-image-remove \
  docker-run \
  docker-run-interactive
compdef _docker-images-local-with-tags-without-github \
  docker-image-copy-github
compdef _docker-containers \
  docker-container-exists \
  docker-container-id \
  docker-container-image-id \
  docker-container-image-name \
  docker-container-is-running \
  docker-container-remove \
  docker-container-state
compdef _docker-containers-running \
  docker-container-stop
compdef _docker-containers-ids \
  docker-container-name
# }}}
# 📖 Ebooks {{{
compdef "_files -g '*.epub'" \
  better-ebook-viewer \
  epub2md \
  epub2mobi
compdef "_files -g '*.mobi'" \
  mobi2epub
compdef "_files -g '*.{epub,mobi}'" \
  ebook-cover-current \
  ebook-cover-remove \
  ebook-cover-update \
  ebook-meta \
  ebook-metadata-update
# }}}
# 🔄 Git {{{
compdef _git-branches-local \
  git-branch-copy \
  git-branch-merge \
  git-branch-rebase \
  git-branch-remove \
  git-branch-rename \
  git-branch-switch
compdef _git-branches-remote \
  git-branch-pull \
  git-branch-remove-remote
compdef _git-tags-local \
  git-tag-push \
  git-tag-remove \
  git-tag-status \
  git-tag-switch
compdef _git-tags-remote \
  git-tag-remove-remote
compdef _git-commits \
  git-commit-remove \
  git-commit-remove-all
compdef _git-files-dirty-stageable \
  git-file-add
compdef _git-files-dirty \
  git-file-forget \
  git-file-revert
compdef _git-files-staged \
  git-file-unstage
compdef _git-files-deleted \
  git-file-resurrect
compdef _git-stash \
  git-stash-apply
compdef _git-submodules \
  git-commit-submodule \
  git-submodule-remove
compdef _git-remotes \
  git-remote-switch \
  git-remote-remove
compdef _git-remote-rename \
  git-remote-rename
compdef _git-worktrees \
  git-worktree-switch \
  git-worktree-switch-kitty
compdef _git-worktrees-linked \
  git-worktree-delete \
  git-worktree-rename
# }}}
# 🔨 Build Tools {{{
compdef _make-targets \
  make
# }}}
# 🤖 AI {{{
compdef _plans \
  ralph
compdef _llm-prompt \
  llm-prompt
compdef _llm-model-benchmark \
  llm-model-benchmark
compdef _llm-models \
  llm-model-benchmark-commit
compdef _allowlist-add \
  allowlist-add
# }}}
# 🧰 Helpers {{{
compdef _helpers \
  helper-description \
  helper-documentation \
  helper-path
# }}}
# 🖼️ Images {{{
compdef _image-resize img-resize
compdef "_files -g '*.{avif,bmp,gif,jpg,jpeg,png,svg,tiff,webp}'" \
  img2json \
  img-color-count \
  img-convert \
  img-darken \
  img-dimensions \
  img-display \
  img-height \
  img-is-grayscale \
  img-is-landscape \
  img-is-portrait \
  img-lighten \
  img-luminosity \
  img-open \
  img-resize \
  img-width \
  img-orientation \
  img-min
compdef "_files -g '*.png'" \
  png2bmp \
  png2gif \
  png2ico \
  png2jpg \
  png2svg \
  png-min \
  png-alpha-add \
  png-alpha-remove \
  png-silhouette \
  png-mask-apply \
  png-mask-create \
  png-trim
compdef "_files -g '*.{jpg,jpeg}'" \
  jpg2bmp \
  jpg2gif \
  jpg2png \
  jpg-min
compdef "_files -g '*.gif'" \
  gif2bmp \
  gif2jpg \
  gif2png \
  gif-min \
  gif-is-animated \
  gif-is-looping
compdef "_files -g '*.svg'" \
  svg2gif \
  svg2jpg \
  svg2png
compdef "_files -g '*.{tif,tiff}'" \
  tif2jpg
compdef "_files -g '*.dds'" \
  dds2png
compdef "_files -g '*.avif'" \
  avif2png
compdef "_files -g '*.webp'" \
  webp2png
# }}}
# 📌 Jumps {{{
compdef _jumps mark-jump
compdef _marks mark-delete
# }}}
# 🟢 Node {{{
compdef _nvm-lazyload lazyloadNvm
compdef _node-versions-installed node-version-switch
compdef _node-modules \
  node-module-remove \
  node-module-update
# }}}
# 🐍 Python {{{
compdef _pyenv-lazyload lazyloadPyenv
compdef _pip-packages \
  pip-update
compdef "_files -g '*.py'" \
  python-fix \
  python-lint \
  python-test
# }}}
# 🔊 Audio {{{
compdef "_files -g '*.ogg'" \
  ogg2mp3
# }}}
# ▶️ Videos {{{
compdef _video-streams-audio \
  video-stream-audio-switch \
  video-stream-audio-remove
compdef "_files -g '*.{avi,mkv,mp4,mpg}'" \
  better-vlc \
  video-dimensions \
  video-has-sound \
  video-volume-increase \
  video-index-fix \
  video-info \
  video-split \
  video-stream-audio-current \
  video-stream-audio-list \
  video-stream-audio-list-raw \
  video-stream-list \
  video-stream-remove \
  video-upload-youtube
compdef "_files -g '*.wmv'" \
  wmv2mp4
compdef "_files -g '*.avi'" \
  avi2mp4
compdef "_files -g '*.mp4'" \
  mp42gif
compdef "_files -g '*.mkv'" \
  mkv2mp4
# }}}
# ⬇️ Downloads {{{
compdef _dl-downloads \
  dl-cancel
# }}}
# 🧑‍💻 SSH {{{
compdef _ssh-known-hosts ssh
# }}}
# 🧶 Yarn {{{
compdef _yarn-runnables \
  yarn-run
compdef _yarn-dependencies \
  yarn-dependency-remove \
  yarn-dependency-update
compdef _yarn-dependencies-recursive \
  yarn-dependency-why
compdef _yarn-lintable-files \
  yarn-run-lint \
  yarn-run-lint-fix
compdef _yarn-testable-files \
  yarn-run-test \
  yarn-run-test-watch
# Yarn links
# => For Yarn Classic (v1)
compdef _yarn-link-classic-all \
  yarn-link-classic-remove
compdef _yarn-link-classic-disabled \
  yarn-link-classic-enable
compdef _yarn-link-classic-enabled \
  yarn-link-classic-disable
# => For wrapper on top of both versions
compdef _yarn-link-universal \
  yarn-link
compdef _yarn-link-universal-enabled \
  yarn-link-remove
# }}}
# 📏 Images + Videos {{{
compdef "_files -g '*.{bmp,gif,jpg,jpeg,png,svg,tiff,webp,avi,mkv,mp4,mpg,webm}'" \
  dimensions
# }}}
# HTML {{{
compdef "_files -g '*.html'" \
  html-min
# }}}
# Markdown {{{
compdef "_files -g '*.md'" \
  markdown-fix \
  markdown-lint \
  md2html
# }}}

# PDF {{{
compdef "_files -g '*.pdf'" \
  algolia-paycheck \
  pdf2img \
  pdf2txt \
  pdf-open \
  pdf-page-count \
  pdf-split
# }}}
# Go {{{
compdef "_files -g '*.go'" \
  go-fix \
  go-lint \
  go-test
# }}}
# Lua {{{
compdef "_files -g '*.lua'" \
  lua-fix \
  lua-lint \
  lua-test
# }}}
# JS {{{
compdef "_files -g '*.{js,jsx,vue}'" \
  js-fix \
  js-lint \
  js-test
# }}}
# JSON {{{
compdef "_files -g '*.json'" \
  json2csv \
  json2yml \
  json-filter \
  json-fix \
  json-get \
  json-head \
  json-lint
compdef "_files -g '*.jsonl'" \
  jsonl2json
compdef "_files -g '*.jsonc'" \
  jsonc2json
# }}}
# SVG {{{
compdef "_files -g '*.svg'" \
  svg-fix \
  svg-lint
# }}}
# TOML {{{
compdef "_files -g '*.toml'" \
  toml-fix \
  toml-lint \
  toml2json
# }}}
# YML {{{
compdef "_files -g '*.yml'" \
  yml-fix \
  yml-lint
# }}}
# ZSH {{{
compdef _bats-test \
  bats-test
compdef "_files -g '*.zsh'" \
  zsh-fix \
  zsh-lint
compdef "_files -g '*.(zsh|bats)'" \
  zsh-test
# }}}
# Secrets {{{
compdef _secret-names \
  secret-read \
  secret-write
# }}}

unfunction compdef-glob-from-group
