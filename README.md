# dotfiles

macOS 開発環境の dotfiles 管理リポジトリ。

## セットアップ

```bash
# 1. リポジトリをクローン
git clone <repo-url> ~/garage/dotfiles
cd ~/garage/dotfiles

# 2. Homebrew パッケージをインストール
brew bundle install --file=Brewfile

# 3. .local ファイルを作成（秘匿情報を設定）
cp zshrc.local.example ~/.zshrc.local
cp gitconfig.local.example ~/.gitconfig.local
# → 各ファイルを編集して実際の値を入力

# 4. シンボリックリンクを作成
bash setup.sh

# 5. シェルを再読み込み
source ~/.zshrc
```

### サードパーティ tap の信頼（Homebrew 6.0 以降）

Homebrew 6.0 で tap trust 機構が導入され、**非公式 tap の formula / cask / 外部コマンドは
既定で untrusted** になった。信頼を宣言するまで Homebrew はそれらを読み込まない。

これはツールの安全性の判定結果ではなく、**全ての非公式 tap に一律で適用される既定値**。
信頼済みエントリは `~/.homebrew/trust.json`（`$XDG_CONFIG_HOME` 設定時は
`$XDG_CONFIG_HOME/homebrew/trust.json`）に記録される。

```bash
# 各 tap の信頼状態を確認する（2行目に Trusted / Untrusted が出る）
brew tap-info kayac/tap

# 必要な formula だけを信頼する
brew trust --formula kayac/tap/ecspresso
```

> **`--tap` ではなく `--formula` で宣言する**
>
> `brew trust --tap kayac/tap` は tap 配下の全 formula（`bqin` `gunfish` `katsubushi` 等）に加え、
> **将来 tap に追加される formula も自動的に信頼範囲に入れる**。
> 必要な1件だけを `--formula` で宣言し、信頼範囲を最小に保つ。

未信頼のまま放置すると `brew bundle check` が「最新かどうか判定できない」ことを理由に
そのパッケージを未充足として報告する（インストール自体は済んでいても失敗する）。

> **⚠ より重要な影響: 未信頼のパッケージは `brew outdated` からも静かに消える**
>
> 実測（2026-08-03）では、`kayac/tap/ecspresso` が未信頼の間、全パッケージを更新した後の
> `brew outdated` は**空**を返していた。信頼を宣言した直後に同じコマンドを実行すると
> `ecspresso (2.8.4) < 2.8.5` が現れた。
>
> つまり未信頼の間、このパッケージは鮮度チェックの網から外れており、
> **「全て最新」という表示自体が嘘になっていた**。更新漏れがセキュリティ修正だった場合、
> 気づく手段が無くなる。
>
> 新しい tap を追加したら、その場で必要な formula の信頼を宣言すること。
> 「警告が出ているが実害はなさそう」で放置すると、監視の穴になる。

## ファイル構成

| ファイル | 説明 | リンク先 |
|---|---|---|
| `zshrc` | Zsh 設定（共通部分） | `~/.zshrc` |
| `zshrc.local.example` | マシン固有設定のテンプレート | — |
| `gitconfig` | Git 設定（共通部分） | `~/.gitconfig` |
| `gitconfig.local.example` | マシン固有 Git 設定のテンプレート | — |
| `config/git/ignore` | グローバル gitignore（XDG準拠） | `~/.config/git/ignore` |
| `config/starship.toml` | Starship プロンプト設定 | `~/.config/starship.toml` |
| `config/karabiner/karabiner.json` | Karabiner キー設定 | `~/.config/karabiner/karabiner.json` |
| `config/gh/config.yml` | gh CLI 設定（非秘匿） | `~/.config/gh/config.yml` |
| `config/cmux/cmux.json` | cmux ターミナル設定（ショートカット等） | `~/.config/cmux/cmux.json` |
| `config/cmux/config.ghostty` | cmux 外観設定（フォント・透過等） | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` |
| `config/cmux/hooks/*.sh` | cmux codex 連携フックスクリプト | `~/.cmux/hooks/*.sh` |
| `config/rtk/config.toml` | rtk（トークン圧縮CLI）設定 | `~/Library/Application Support/rtk/config.toml` |
| `Brewfile` | Homebrew パッケージ一覧 | — |
| `setup.sh` | シンボリックリンク作成スクリプト | — |
| （brew の Docker プラグイン） | `docker compose` / `docker buildx`（[Docker](#dockercolima--brew) 参照） | `~/.docker/cli-plugins/docker-{compose,buildx}` |

> **cmux の設定ファイルについて**
>
> cmux は ghostty ベースのターミナルのため、外観設定（フォント・透過等）は上流 ghostty の設定パスを読む。
> ショートカット等の cmux 独自設定は `~/.config/cmux/cmux.json` 側で管理する。
>
> 設定ファイルの探索順位（cmux 0.64.20 で実測）:
>
> 1. `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` ← **優先。これを管理対象にしている**
> 2. `~/.config/ghostty/config.ghostty`（XDG）— 1 が存在しない場合のみ読まれる
>
> XDG 側は 1 が存在すると**警告なく無視される**（設定が効かない原因が見えない）ため、確実に効く 1 を採用した。
> なお `~/Library/Application Support/com.cmuxterm.app/config.ghostty` にも同名の空ファイルが生成されるが、現状は未使用。
>
> アプリID `com.mitchellh.ghostty` は上流 ghostty 由来のため、将来 cmux が自前IDへ移行すると 1 が無効化される可能性がある。
> 外観設定が効かなくなったら、まず実効値を確認する:
>
> ```bash
> /Applications/cmux.app/Contents/Resources/bin/ghostty +show-config | grep font-size
> ```

## 秘匿情報の管理

秘匿情報・マシン固有設定は `.local` ファイルに分離し、git 管理しない。

- `~/.zshrc.local` — API キー、トークン、SSH Agent パス
- `~/.gitconfig.local` — user.name/email、signingkey、署名用プログラムのパス、credential helper
- `~/.config/gh/hosts.yml` — gh CLI の OAuth トークン（**取り込み禁止・`.gitignore` で除外**）

## コミットの署名

`gitconfig` は、すべてのコミットに SSH 鍵で署名する（`commit.gpgSign = true`）。署名の準備ができていない端末では、コミットが失敗する。

新しい端末では次の3つを用意する。

1. 署名に使う鍵を Bitwarden に登録し、Bitwarden デスクトップアプリの SSH エージェントを有効にする
2. `~/.zshrc.local` で、`SSH_AUTH_SOCK` に Bitwarden の SSH エージェントのソケットのパスを設定する
3. `~/.gitconfig.local` に `signingkey` と `allowedSignersFile` を書き、`allowedSignersFile` が指すファイルに自分の公開鍵を登録する

署名には標準の `ssh-keygen` を使う。GUI から起動したアプリには `~/.zshrc.local` の `SSH_AUTH_SOCK` が渡らず、
コミットが `Couldn't get agent socket?` で失敗することがある。そのアプリからもコミットする端末では、
`SSH_AUTH_SOCK` を設定してから `ssh-keygen` を呼ぶスクリプトを用意し、`~/.gitconfig.local` の `[gpg "ssh"]` の `program` にそのスクリプトのパスを書く。
スクリプトはこのリポジトリに含まれない。

署名できることの確認には、使い捨てのリポジトリを使う。Bitwarden のロックを外しておき、承認の画面が出たら許可する。

```bash
d=$(mktemp -d) && git init -q "$d"
git -C "$d" commit --allow-empty -m test
git -C "$d" log --show-signature -1   # → Good "git" signature と出れば成功

# SSH_AUTH_SOCK が無い状態でも署名できるか（program を書いた端末だけ）
env -u SSH_AUTH_SOCK git -C "$d" commit --allow-empty -m test

# 署名に使うプログラム。何も出なければ標準の ssh-keygen
git config --show-origin --get gpg.ssh.program
```

## zshrc が依存するツール

以下のツールは `zshrc` 内で直接参照されており、Homebrew でインストールが必要。

| ツール | 用途 | zshrc での使用箇所 |
|---|---|---|
| `peco` | インクリメンタルサーチ | `select-history()`, `lb` エイリアス |
| `nvm` | Node.js バージョン管理 | `nvm.sh` の source |
| `direnv` | ディレクトリ別環境変数 | `direnv hook zsh` |
| `zsh-autosuggestions` | コマンド補完候補の表示 | `source` で読み込み |
| `zsh-syntax-highlighting` | コマンド構文ハイライト | `source` で読み込み |
| `starship` | プロンプトカスタマイズ | `starship init zsh` |
| `zoxide` | ディレクトリ移動の高速化 | `zoxide init zsh` |
| `git` | バージョン管理 | `gun()`, エイリアス群 |

## Brewfile の更新

新しいツールをインストールした後、Brewfile を**手動で**同期する（アルファベット順を維持）。

> **⚠ `brew bundle dump` で Brewfile を上書きしないこと**
>
> dump はサードパーティ tap の formula を**警告なく出力から落とす**。
> 実測（2026-08-03）では、インストール済みかつ PATH 上に存在する `kayac/tap/ecspresso` が
> dump 出力に1行も含まれなかった。そのまま上書きすると Brewfile からツールが消え、
> 新環境で再現できなくなる。
>
> 加えて dump は以下も混入させる:
>
> - 他マネージャ経由で入れたもの（`go "..."`、`uv "..."` エントリ）
> - 依存として入った formula（`pkgconf` 等。明示する必要がない）

dump は**差分の確認にだけ**使う（採用は1件ずつ人が判断する）:

```bash
brew bundle dump --force --file=/tmp/Brewfile.dump
diff ~/garage/dotfiles/Brewfile /tmp/Brewfile.dump
```

「明示インストールなのに Brewfile に無い formula」だけを列挙するならこちら:

```bash
comm -23 <(brew leaves --installed-on-request | sed 's|.*/||' | sort) \
         <(grep -oE '^brew "[^"]+"' ~/garage/dotfiles/Brewfile | sed 's/brew "//; s/"//; s|.*/||' | sort)
```

### 同期の検証

再現性と鮮度は**別の関心事**なので、コマンドを分けて実行する。

```bash
# 再現性チェック: Brewfile の中身がインストール済みか
brew bundle check --no-upgrade --file=~/garage/dotfiles/Brewfile

# 鮮度チェック: 更新可能なパッケージがあるか
brew outdated
```

`--no-upgrade` を外すと「インストール済みだが最新でない」だけで失敗する。
時間経過だけで赤くなる検証は無視されるようになり、本当にパッケージが欠けているとき
（新マシンのセットアップ時など）の失敗を見逃すため、再現性チェックには必ず付ける。

### cask と tap の対応

cask を追加したら、その提供元 tap も併せて記載する。
tap の記載漏れは `brew bundle check` では検出できず、新環境でのインストール時に初めて失敗する。

## Docker（colima + brew）

Docker Desktop は使わない。デーモンは colima、CLI とプラグインは brew で入れる。

| 部品 | 提供元 |
|---|---|
| `docker` 本体 | brew `docker` |
| `docker compose` / `docker buildx` | brew `docker-compose` / `docker-buildx`。`setup.sh` が `~/.docker/cli-plugins/` へリンクする |
| 認証ヘルパー（`docker-credential-osxkeychain`） | brew `docker-credential-helper` |
| デーモン | brew `colima`（`colima start` で起動し、docker context `colima` を作る） |

`~/.docker/config.json` と `~/.docker/` はリポジトリで管理しない。`auths` に認証情報が入りうるうえ、
`currentContext` などをツールが書き換えるため。brew の caveats が案内する `cliPluginsExtraDirs` を使わず、
`setup.sh` でリンクするのも同じ理由。

### Docker Desktop からの移行（一度だけ手で行う）

Docker Desktop は docker context を `desktop-linux` に切り替え、`~/.docker/cli-plugins/` と
`/usr/local/bin/docker-credential-*` を `Docker.app` へのリンクで埋める。アンインストールすると
これらが壊れ、`docker ps` が `dial unix ~/.docker/run/docker.sock: no such file or directory` で失敗する。

```bash
# 1. Docker Desktop をアンインストールする
/Applications/Docker.app/Contents/MacOS/uninstall

# 2. brew 版を入れ、プラグインをリンクし直す
brew bundle install --file=~/garage/dotfiles/Brewfile
bash ~/garage/dotfiles/setup.sh

# 3. リンク先が無くなったプラグインと認証ヘルパーのリンクを消す
find ~/.docker/cli-plugins -type l ! -exec test -e {} \; -print -delete
find /usr/local/bin -maxdepth 1 -name 'docker-credential-*' -type l ! -exec test -e {} \; -print   # 確認してから sudo rm

# 4. docker context を colima に戻し、Desktop の context を消す
docker context use colima
docker context rm desktop-linux
```

5. `~/.docker/config.json` をエディタで開き、次のように直す（`auths` は残す）
   - `"credsStore": "desktop"` を `"credsStore": "osxkeychain"` にする
   - Desktop 由来の `plugins`（`ai` `compose` `debug` `scout` などの `hooks`）と `features.hooks` を消す
6. 認証ヘルパーを変えると、Desktop が保存した認証情報は引き継がれないことがある。
   pull や push が認証エラーになったら、そのレジストリに `docker login` し直す

移行後の確認:

```bash
docker compose version && docker buildx version
docker context show   # → colima
docker ps
```

## VSCode 拡張

VSCode 拡張は Settings Sync（GitHub アカウント連携）で管理する。Brewfile には含めない。

## レガシーファイルのクリーンアップ

旧構成からの移行時は、`setup.sh` 実行後に以下を確認・削除する:

```bash
# 旧 ~/.gitignore_global symlink（XDG移行で不要）
[ -L ~/.gitignore_global ] && rm ~/.gitignore_global

# ignore ルールが効いているか検証
git check-ignore -v ~/.DS_Store
# → ~/.config/git/ignore:2:.DS_Store ... のように表示されればOK
```
