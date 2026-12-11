#!/bin/bash
# dotfiles シンボリックリンクセットアップ
# 冪等：何度実行しても安全

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_DIR="$HOME/dotfiles-backups/$(date +%Y%m%d_%H%M%S)"

# シンボリックリンク対象の定義
# 形式: "リポジトリ内パス:リンク先パス"
TARGETS=(
  "zshrc:$HOME/.zshrc"
  "gitconfig:$HOME/.gitconfig"
  "config/git/ignore:$HOME/.config/git/ignore"
  "config/starship.toml:$HOME/.config/starship.toml"
  "config/karabiner/karabiner.json:$HOME/.config/karabiner/karabiner.json"
  "config/gh/config.yml:$HOME/.config/gh/config.yml"
  "config/cmux/cmux.json:$HOME/.config/cmux/cmux.json"
  # cmux は ghostty ベースのため、外観設定は ghostty 側の設定パスを参照する
  "config/cmux/config.ghostty:$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
  # rtk は macOS では ~/.config ではなく Application Support の下を読む
  "config/rtk/config.toml:$HOME/Library/Application Support/rtk/config.toml"
  "config/cmux/hooks/cmux-codex-hook-notification.sh:$HOME/.cmux/hooks/cmux-codex-hook-notification.sh"
  "config/cmux/hooks/cmux-codex-hook-post-tool-use.sh:$HOME/.cmux/hooks/cmux-codex-hook-post-tool-use.sh"
  "config/cmux/hooks/cmux-codex-hook-pre-tool-use.sh:$HOME/.cmux/hooks/cmux-codex-hook-pre-tool-use.sh"
  "config/cmux/hooks/cmux-codex-hook-prompt-submit.sh:$HOME/.cmux/hooks/cmux-codex-hook-prompt-submit.sh"
  "config/cmux/hooks/cmux-codex-hook-session-start.sh:$HOME/.cmux/hooks/cmux-codex-hook-session-start.sh"
  "config/cmux/hooks/cmux-codex-hook-stop.sh:$HOME/.cmux/hooks/cmux-codex-hook-stop.sh"
)

# 色付き出力
green() { printf "\033[32m%s\033[0m\n" "$1"; }
yellow() { printf "\033[33m%s\033[0m\n" "$1"; }
red() { printf "\033[31m%s\033[0m\n" "$1"; }

echo "=== dotfiles セットアップ ==="
echo "リポジトリ: $SCRIPT_DIR"
echo ""

backup_created=false

for target in "${TARGETS[@]}"; do
  src_rel="${target%%:*}"
  dest="${target##*:}"
  src="$SCRIPT_DIR/$src_rel"

  if [ ! -e "$src" ]; then
    red "スキップ: $src_rel （リポジトリ内に存在しません）"
    continue
  fi

  if [ -L "$dest" ]; then
    current_target="$(readlink "$dest")"
    if [ "$current_target" = "$src" ]; then
      green "✓ $src_rel → $dest （リンク済み）"
      continue
    else
      yellow "  更新: $dest （旧リンク先: $current_target）"
      rm "$dest"
    fi
  elif [ -e "$dest" ]; then
    if [ "$backup_created" = false ]; then
      mkdir -p "$BACKUP_DIR"
      backup_created=true
    fi
    backup_path="$BACKUP_DIR/$(basename "$src_rel")"
    yellow "  バックアップ: $dest → $backup_path"
    mv "$dest" "$backup_path"
  fi

  # ネストパス対応：リンク先の親ディレクトリを作成
  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  green "✓ $src_rel → $dest （新規作成）"
done

# === Docker CLI プラグイン（brew 版） ===
# Docker Desktop を使わず colima + brew で動かすため、brew 版の compose / buildx を
# ~/.docker/cli-plugins/ へリンクする。リンク元は brew の caveats が案内するディレクトリで、
# brew upgrade のたびに新しい Cellar を指し直されるのでバージョンが変わっても壊れない。
# ~/.docker/config.json の cliPluginsExtraDirs は使わない（ツールが書き換えるファイルを dotfiles で持たないため）
echo ""
echo "=== Docker CLI プラグイン ==="

DOCKER_PLUGINS=(docker-compose docker-buildx)
DOCKER_PLUGIN_DIR="$HOME/.docker/cli-plugins"

if command -v brew > /dev/null 2>&1; then
  brew_plugin_dir="$(brew --prefix)/lib/docker/cli-plugins"
  for plugin in "${DOCKER_PLUGINS[@]}"; do
    src="$brew_plugin_dir/$plugin"
    dest="$DOCKER_PLUGIN_DIR/$plugin"

    if [ ! -e "$src" ]; then
      red "スキップ: $plugin （$src がありません。brew bundle install を先に実行してください）"
      continue
    fi

    if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
      green "✓ $plugin → $dest （リンク済み）"
      continue
    fi

    if [ -L "$dest" ]; then
      yellow "  更新: $dest （旧リンク先: $(readlink "$dest")）"
      rm "$dest"
    elif [ -e "$dest" ]; then
      if [ "$backup_created" = false ]; then
        mkdir -p "$BACKUP_DIR"
        backup_created=true
      fi
      yellow "  バックアップ: $dest → $BACKUP_DIR/$plugin"
      mv "$dest" "$BACKUP_DIR/$plugin"
    fi

    mkdir -p "$DOCKER_PLUGIN_DIR"
    ln -s "$src" "$dest"
    green "✓ $plugin → $dest （新規作成）"
  done
else
  yellow "Homebrew が見つからないため、Docker CLI プラグインのリンクをスキップしました"
fi

# === .local ファイルの確認 ===
echo ""
echo "=== .local ファイルの確認 ==="

if [ ! -f "$HOME/.zshrc.local" ]; then
  yellow "未作成: ~/.zshrc.local"
  yellow "  → cp $SCRIPT_DIR/zshrc.local.example ~/.zshrc.local して値を設定してください"
else
  green "✓ ~/.zshrc.local が存在します"
fi

if [ ! -f "$HOME/.gitconfig.local" ]; then
  yellow "未作成: ~/.gitconfig.local"
  yellow "  → cp $SCRIPT_DIR/gitconfig.local.example ~/.gitconfig.local して値を設定してください"
else
  green "✓ ~/.gitconfig.local が存在します"
fi

# === Homebrew パッケージ ===
echo ""
echo "=== Homebrew パッケージ ==="

if [ -f "$SCRIPT_DIR/Brewfile" ]; then
  if command -v brew > /dev/null 2>&1; then
    yellow "Brewfile が見つかりました。パッケージをインストールするには:"
    yellow "  → brew bundle install --file=$SCRIPT_DIR/Brewfile"
    yellow "再現性を検証するには（--no-upgrade を外すと未更新なだけで失敗する）:"
    yellow "  → brew bundle check --no-upgrade --file=$SCRIPT_DIR/Brewfile"
    yellow "実環境との差分を確認するには（Brewfile の上書きはしないこと。詳細は README 参照）:"
    yellow "  → brew bundle dump --force --file=/tmp/Brewfile.dump && diff $SCRIPT_DIR/Brewfile /tmp/Brewfile.dump"
  else
    yellow "Homebrew が見つかりません。先にインストールしてください: https://brew.sh"
  fi
else
  yellow "Brewfile が見つかりません"
fi

echo ""
echo "=== 完了 ==="

if [ "$backup_created" = true ]; then
  yellow "バックアップ先: $BACKUP_DIR"
fi

echo ""
echo "現在のシンボリックリンク状態:"
for target in "${TARGETS[@]}"; do
  dest="${target##*:}"
  if [ -L "$dest" ]; then
    echo "  $dest -> $(readlink "$dest")"
  elif [ -e "$dest" ]; then
    echo "  $dest （通常ファイル/ディレクトリ）"
  else
    echo "  $dest （存在しません）"
  fi
done
