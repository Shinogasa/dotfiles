# PATH の重複を除く（最初に出たものを残す）。/etc/paths.d・~/.zprofile・ツールのインストーラも
# 同じディレクトリを足すため、行を削って合わせるのではなくここでまとめて除く
typeset -U path PATH

#  Homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"
# curl は keg-only なので明示的に PATH へ前置きする（brew --prefix は起動が遅いのでパス固定）
export PATH="/opt/homebrew/opt/curl/bin:$PATH"

# Git
export PATH=/usr/local/bin/git:$PATH

# peco インクリメンタルサーチ
# fc -l は改行を \n と表示するため、複数行のコマンドを再利用できない。
# 改行を ⏎ に置き換えて表示し、peco --null で履歴番号を返させて元の内容を取り出す
zmodload zsh/parameter
function select-history() {
    local num
    num=$(for k in ${(Onk)history}; do
        print -r -- "${history[$k]//$'\n'/⏎ }"$'\0'"$k"
    done | peco --null --query "$LBUFFER")
    [[ -n $num ]] && BUFFER=${history[$num]}
    CURSOR=$#BUFFER
    zle -R -c
}
zle -N select-history
bindkey '^r' select-history

#  nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# direnv
eval "$(direnv hook zsh)"

# zsh-autosuggestions
source $(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh
# zsh-syntax-highlighting
source  $(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# starship (must be after zsh-autosuggestions and zsh-syntax-highlighting)
eval "$(starship init zsh)"

# TUI がマウス報告などを有効にしたまま終わっても、次のプロンプトで端末を元に戻す。
# 戻さないと、マウスの動きやホイールが `35;1;17M` のような文字としてプロンプトに入る。
# マウス報告（1000/1002/1003）、その形式（1005/1006/1015/1016）、フォーカス報告（1004）を無効にする
_reset_terminal_reporting() {
    printf '\e[?1000l\e[?1002l\e[?1003l\e[?1004l\e[?1005l\e[?1006l\e[?1015l\e[?1016l'
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _reset_terminal_reporting

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"

if [[ -n $CLAUDECODE ]]; then
    # Claude Code の Bash ツールは、この zshrc のエイリアスとオプションを引き継ぐ。
    # 手で打つためのエイリアスは、エージェントのコマンドの結果を変えるので付けない（ls | wc -l が1多くなるなど）
    # 一致するファイルが無い * は、bash と同じく文字のまま渡す。既定の nomatch では、grep --include=*.py などが実行前に止まる
    unsetopt nomatch
    # rg（14.1.1）は、場所を2つ以上渡すと、リポジトリの .gitignore を適用しないことがある（実行のたびに変わる）。
    # そのとき、.gitignore で打ち消した docs/superpowers/ をグローバル gitignore が隠し、知らせなしに結果から抜ける
    alias rg='rg --no-ignore-global'
else
    # エイリアス
    alias g='git'
    alias -g lb='checkout `git branch --no-color | peco --prompt "GIT BRANCH>" | head -n 1 | sed -e "s/^\*\s*//g"`'

    alias ..='cd ..'
    alias ls='ls -lGFhA'

    alias tf='terraform'
fi

# git index.lockが残った時に安全に削除
gun() {
  local lock="$(git rev-parse --show-toplevel 2>/dev/null)/.git/index.lock"
  if [ -f "$lock" ]; then
    local git_pids
    git_pids=$(lsof -t "$lock" 2>/dev/null | xargs -I{} ps -p {} -o comm= 2>/dev/null | grep -c git)
    if [ "${git_pids:-0}" -eq 0 ]; then
      rm "$lock" && echo "🔓 Removed stale $lock"
    else
      echo "⚠️  Lock is held by an active git process. Not removing."
    fi
  else
    echo "No index.lock found."
  fi
}

[[ "$TERM_PROGRAM" == "kiro" ]] && . "$(kiro --locate-shell-integration-path zsh)"

# coreutils
export PATH=$PATH:/usr/local/opt.coreutils/libexec/gnubin

# https://github.com/ajeetdsouza/zoxide
eval "$(zoxide init zsh)"
export PATH="$HOME/.local/bin:$PATH"

# Claude Code 設定リポジトリの実行ファイル（my-claude-code-settings/bin へのsymlink）
export PATH="$HOME/.claude/bin:$PATH"

# Go（go install したバイナリの配置先。GOPATH/GOBIN はデフォルトのまま使う）
export PATH="$HOME/go/bin:$PATH"

# IntelliJ IDEAをコマンドラインから起動するための関数
idea() { open -a "IntelliJ IDEA" "$@"; }

# cmux の Claude Code 連携hookを切る（使っておらず、hookが5秒でタイムアウトする）
export CMUX_CLAUDE_HOOKS_DISABLED=1

# マシン固有設定（コミットしない）
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

