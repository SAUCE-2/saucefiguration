#!/usr/bin/env bash
# Self-check for install.sh helpers. Sources the function half only.
set -euo pipefail

script_dir=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
# shellcheck source=install.sh
SAUCE_LIB_ONLY=1 . "$script_dir/install.sh"

# Octal permission bits, e.g. 600. GNU stat takes -c, BSD (macOS) stat -f.
file_mode() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }

[ "$(pkg_name pacman openssh-client)" = openssh ] || {
  echo 'pkg_name pacman openssh-client' >&2
  exit 1
}
for pm in apt-get zypper; do
  [ "$(pkg_name "$pm" libatomic)" = libatomic1 ] || {
    echo "pkg_name $pm libatomic" >&2
    exit 1
  }
done
[ "$(pkg_name apt-get fd)" = fd-find ] || {
  echo 'pkg_name apt-get fd' >&2
  exit 1
}
[ "$(pkg_name apt-get go)" = golang-go ] || {
  echo 'pkg_name apt-get go' >&2
  exit 1
}
[ "$(pkg_name dnf go)" = golang ] || {
  echo 'pkg_name dnf go' >&2
  exit 1
}
[ "$(pkg_name zypper micro)" = micro-editor ] || {
  echo 'pkg_name zypper micro' >&2
  exit 1
}
for pm in pacman apk; do
  [ "$(pkg_name "$pm" gh)" = github-cli ] || {
    echo "pkg_name $pm gh" >&2
    exit 1
  }
done
for pm in brew apt-get dnf zypper; do
  [ "$(pkg_name "$pm" gh)" = gh ] || {
    echo "pkg_name $pm gh" >&2
    exit 1
  }
done
for v in v26.15.1 v26.15.10 v26.16.0; do
  node_version_ok "$v" || { echo "node_version_ok $v should pass" >&2; exit 1; }
done
for v in v26.14.99 v26.15.0 v26.15.1-rc.1 v27.0.0 N/A; do
  if node_version_ok "$v"; then
    echo "node_version_ok $v should fail" >&2
    exit 1
  fi
done
for v in go1.26.12 go1.26.13 go1.27.5 go1.27.10 go1.28.0 go1.28 go2.0; do
  go_version_ok "$v" || {
    echo "go_version_ok $v should pass" >&2
    exit 1
  }
done
for v in go1.19.8 go1.25.3 go1.26 go1.26.2 go1.26.11 go1.27 go1.27.4 go1.9 devel garbage; do
  go_version_ok "$v" && {
    echo "go_version_ok $v should fail" >&2
    exit 1
  }
done
[ "$(pkg_name apk git-delta)" = delta ] || {
  echo 'pkg_name apk git-delta' >&2
  exit 1
}
[ "$(pkg_name apt-get git-delta)" = git-delta ] || {
  echo 'pkg_name apt-get git-delta' >&2
  exit 1
}
[ -z "$(pkg_name apt-get yq)" ] || {
  echo 'pkg_name apt-get yq should be empty (Debian yq is the Python one)' >&2
  exit 1
}
[ "$(pkg_name pacman yq)" = go-yq ] || {
  echo 'pkg_name pacman yq' >&2
  exit 1
}
[ "$(pkg_name apk yq)" = yq-go ] || {
  echo 'pkg_name apk yq' >&2
  exit 1
}
DRY_RUN=1 PM=apt-get install_pkg yq && {
  echo 'install_pkg yq should refuse on apt-get' >&2
  exit 1
}
[ "$(pkg_name pacman eza)" = eza ] || {
  echo 'pkg_name passthrough' >&2
  exit 1
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# is_wsl: a fake uname answers -s with $FAKE_S and -r with $FAKE_R.
mkdir -p "$work/wsl"
cat >"$work/wsl/uname" <<'EOF'
#!/bin/sh
case "$1" in -r) echo "$FAKE_R" ;; *) echo "$FAKE_S" ;; esac
EOF
chmod +x "$work/wsl/uname"
wsl_case() { # expect(0|1) uname-s uname-r WSL_DISTRO_NAME interop-file
  local got=0
  PATH="$work/wsl:$PATH" FAKE_S=$2 FAKE_R=$3 WSL_DISTRO_NAME=$4 SAUCE_WSL_INTEROP=$5 is_wsl || got=1
  [ "$got" = "$1" ] || {
    echo "is_wsl -s '$2' -r '$3' distro '$4' interop '$5': want $1, got $got" >&2
    exit 1
  }
}
touch "$work/wsl/WSLInterop"
wsl_case 1 Linux 6.8.0-45-generic '' "$work/wsl/none"
wsl_case 1 Darwin 23.6.0 Ubuntu "$work/wsl/WSLInterop"
wsl_case 0 Linux 6.6.87.2-microsoft-standard-WSL2 '' "$work/wsl/none"
wsl_case 0 Linux 4.4.0-19041-Microsoft '' "$work/wsl/none"
wsl_case 0 Linux 6.8.0-45-generic Ubuntu "$work/wsl/none"
wsl_case 0 Linux 6.8.0-45-generic '' "$work/wsl/WSLInterop"
# Only the WSL list carries wslu.
case "$packages" in *wslu*)
  echo 'wslu belongs in wsl_packages, not packages' >&2
  exit 1
  ;;
esac
case "$wsl_packages" in *wslu:wslview*) ;; *)
  echo 'wsl_packages lost wslu:wslview' >&2
  exit 1
  ;;
esac

printf '%s\n' '#!/bin/sh' 'echo ro,relatime' >"$work/findmnt"
chmod +x "$work/findmnt"
PATH="$work:$PATH" fs_readonly /var/lib/pacman || {
  echo 'expected read-only mount' >&2
  exit 1
}
PATH="$work:$PATH" pm_can_write pacman && {
  echo 'pacman should not write on a read-only db' >&2
  exit 1
}

printf '%s\n' '#!/bin/sh' 'echo rw,relatime' >"$work/findmnt"
PATH="$work:$PATH" fs_readonly /var/lib/pacman && {
  echo 'expected writable mount' >&2
  exit 1
}
PATH="$work:$PATH" pm_can_write pacman || {
  echo 'pacman should write on a writable db' >&2
  exit 1
}

# SteamOS: the mount says rw, but steamos-readonly flips the btrfs subvolume.
printf '%s\n' '#!/bin/sh' 'case "$*" in *TARGET*) echo / ;; *) echo rw,relatime ;; esac' >"$work/findmnt"
printf '%s\n' '#!/bin/sh' '[ "$*" = "property get -ts / ro" ] && echo ro=true' >"$work/btrfs"
chmod +x "$work/btrfs"
PATH="$work:$PATH" fs_readonly /var/lib/pacman || {
  echo 'expected read-only btrfs subvolume' >&2
  exit 1
}
printf '%s\n' '#!/bin/sh' 'echo ro=false' >"$work/btrfs"
PATH="$work:$PATH" fs_readonly /var/lib/pacman && {
  echo 'expected writable btrfs subvolume' >&2
  exit 1
}
rm "$work/btrfs"

pm_can_write brew || {
  echo 'brew should always look writable' >&2
  exit 1
}

mkdir -p "$work/home/.local/share/zsh-autosuggestions"
touch "$work/home/.local/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
# find_plugin looks in $HOMEBREW_PREFIX first, and the darwin .zshrc exports
# it. Clear it so a brew-installed copy on this machine can't answer.
got=$(HOMEBREW_PREFIX='' HOME="$work/home" find_plugin zsh-autosuggestions) || {
  echo 'find_plugin missed ~/.local/share' >&2
  exit 1
}
[ "$got" = "$work/home/.local/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ] || {
  echo "find_plugin path: $got" >&2
  exit 1
}
mkdir -p "$work/brew/share/zsh-autosuggestions"
touch "$work/brew/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
got=$(HOMEBREW_PREFIX="$work/brew" HOME="$work/home" find_plugin zsh-autosuggestions)
[ "$got" = "$work/brew/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ] || {
  echo "find_plugin should prefer Homebrew's copy: $got" >&2
  exit 1
}

# fzf-tab's clone and Homebrew's pkgshare both put fzf-tab.zsh at the top.
mkdir -p "$work/home/.local/share/fzf-tab"
touch "$work/home/.local/share/fzf-tab/fzf-tab.zsh"
got=$(HOMEBREW_PREFIX='' HOME="$work/home" find_plugin fzf-tab)
[ "$got" = "$work/home/.local/share/fzf-tab/fzf-tab.zsh" ] || {
  echo "find_plugin fzf-tab path: $got" >&2
  exit 1
}
# Distro managers don't carry fzf-tab: skip them so install_user clones it.
PM=pacman install_pkg fzf-tab && {
  echo 'install_pkg fzf-tab should defer to install_user off Homebrew' >&2
  exit 1
}

for want in brew:openjdk@25 apt-get:openjdk-25-jdk dnf:java-25-openjdk-devel \
  zypper:java-25-openjdk-devel pacman:jdk25-openjdk apk:openjdk25-jdk; do
  [ "$(pkg_name "${want%%:*}" jdk)" = "${want#*:}" ] || {
    echo "pkg_name ${want%%:*} jdk" >&2
    exit 1
  }
done

# find_jdk: a JDK needs java and javac. Fake one up under each root.
fake_jdk() {
  mkdir -p "$1/bin"
  printf '#!/bin/sh\n' >"$1/bin/java"
  chmod +x "$1/bin/java"
  [ "${2:-}" = jre ] && return
  printf '#!/bin/sh\n' >"$1/bin/javac"
  chmod +x "$1/bin/javac"
}
jdk_env() { HOMEBREW_PREFIX="$work/jbrew" HOME="$work/jhome" SAUCE_JVM_DIRS="$work/jvm $work/jvm64" find_jdk; }
jdk_env >/dev/null && {
  echo 'find_jdk should fail with no JDK' >&2
  exit 1
}
fake_jdk "$work/jvm/java-25-openjdk-amd64" jre
fake_jdk "$work/jvm/java-21-openjdk-amd64"
jdk_env >/dev/null && {
  echo 'find_jdk should skip a JRE and other versions' >&2
  exit 1
}
fake_jdk "$work/jhome/.local/jdk-25"
[ "$(jdk_env)" = "$work/jhome/.local/jdk-25" ] || {
  echo "find_jdk ~/.local: $(jdk_env)" >&2
  exit 1
}
fake_jdk "$work/jvm64/java-25-openjdk"
[ "$(jdk_env)" = "$work/jvm64/java-25-openjdk" ] || {
  echo "find_jdk should prefer the distro JDK: $(jdk_env)" >&2
  exit 1
}
fake_jdk "$work/jbrew/opt/openjdk@25/libexec/openjdk.jdk/Contents/Home"
[ "$(jdk_env)" = "$work/jbrew/opt/openjdk@25/libexec/openjdk.jdk/Contents/Home" ] || {
  echo "find_jdk should prefer Homebrew's keg: $(jdk_env)" >&2
  exit 1
}

mkdir -p "$work/yqpy" "$work/yqgo"
printf '#!/bin/sh\necho yq 3.4.3\n' >"$work/yqpy/yq"
printf '#!/bin/sh\necho "yq (https://github.com/mikefarah/yq/) version v4.45.1"\n' >"$work/yqgo/yq"
chmod +x "$work/yqpy/yq" "$work/yqgo/yq"
PATH="$work/yqpy:/usr/bin:/bin" have_tool yq && {
  echo 'have_tool should reject the Python yq' >&2
  exit 1
}
PATH="$work/yqgo:/usr/bin:/bin" have_tool yq || {
  echo "have_tool should accept mikefarah's yq" >&2
  exit 1
}

out=$(DRY_RUN=1 install_user eza)
printf '%s\n' "$out" | grep -q 'would install eza into ~/.local' || {
  printf 'missing dry-run line\n%s\n' "$out" >&2
  exit 1
}

out=$(PATH=/usr/bin:/bin DRY_RUN=1 install_webi dotenv-linter)
printf '%s\n' "$out" | grep -q 'https://webi.sh/dotenv-linter@stable' || {
  printf 'install_webi dry-run missed the webinstall URL\n%s\n' "$out" >&2
  exit 1
}
mkdir -p "$work/bin"
printf '#!/bin/sh\necho dotenv-linter 1\n' >"$work/bin/dotenv-linter"
chmod +x "$work/bin/dotenv-linter"
out=$(PATH="$work/bin:/usr/bin:/bin" DRY_RUN=1 install_webi dotenv-linter)
printf '%s\n' "$out" | grep -q 'dotenv-linter already installed' || {
  printf 'install_webi should skip an existing binary\n%s\n' "$out" >&2
  exit 1
}

# Every agent CLI goes through its vendor script; a second name counts too.
out=$(PATH=/usr/bin:/bin DRY_RUN=1 install_agent_clis)
for url in https://claude.ai/install.sh https://antigravity.google/cli/install.sh https://cursor.com/install https://chatgpt.com/codex/install.sh; do
  printf '%s\n' "$out" | grep -q "curl -fsSL $url | bash" || {
    printf 'install_agent_clis dry-run missed %s\n%s\n' "$url" "$out" >&2
    exit 1
  }
done
printf '#!/bin/sh\n' >"$work/bin/agent"
chmod +x "$work/bin/agent"
out=$(PATH="$work/bin:/usr/bin:/bin" DRY_RUN=1 install_agent_clis)
printf '%s\n' "$out" | grep -q 'Cursor CLI already installed' || {
  printf 'install_agent_clis should accept agent for Cursor CLI\n%s\n' "$out" >&2
  exit 1
}

# OpenCode must not edit rc files, and a copy that is off PATH only needs the
# link.
mkdir -p "$work/ochome"
out=$(HOME="$work/ochome" PATH=/usr/bin:/bin DRY_RUN=1 install_opencode)
printf '%s\n' "$out" | grep -q 'https://opencode.ai/install | bash -s -- --no-modify-path' || {
  printf 'install_opencode dry-run missed the install\n%s\n' "$out" >&2
  exit 1
}
mkdir -p "$work/ochome/.opencode/bin"
printf '#!/bin/sh\necho opencode v2\n' >"$work/ochome/.opencode/bin/opencode"
chmod +x "$work/ochome/.opencode/bin/opencode"
out=$(HOME="$work/ochome" PATH="$work/ochome/.opencode/bin:/usr/bin:/bin" install_opencode)
[ "$("$work/ochome/.local/bin/opencode")" = 'opencode v2' ] || {
  printf 'install_opencode did not link the existing binary\n%s\n' "$out" >&2
  exit 1
}

# A failed download must warn, not pass an empty script to bash.
mkdir -p "$work/nocurl"
printf '#!/bin/sh\nexit 22\n' >"$work/nocurl/curl"
chmod +x "$work/nocurl/curl"
out=$(PATH="$work/nocurl:/usr/bin:/bin" install_agent_cli 'Test CLI' https://example.invalid/x no-such-cli 2>&1)
printf '%s\n' "$out" | grep -q 'could not install Test CLI' || {
  printf 'install_agent_cli should warn when curl fails\n%s\n' "$out" >&2
  exit 1
}

weh="$work/weh"
mkdir -p "$weh"
printf 'keep\n' >"$weh/.bashrc"
HOME="$weh" webi_rc_snapshot
printf '\nenvman\n' >>"$weh/.bashrc"
printf 'created\n' >"$weh/.zshrc"
HOME="$weh" webi_rc_restore
[ "$(cat "$weh/.bashrc")" = 'keep' ] || {
  echo 'webi_rc_restore did not put .bashrc back' >&2
  exit 1
}
[ ! -e "$weh/.zshrc" ] || {
  echo 'webi_rc_restore left a .zshrc webi created' >&2
  exit 1
}

src="$work/src.txt"
dest="$work/dest.txt"
printf 'new\n' >"$src"

copy_file "$src" "$dest"
[ "$(cat "$dest")" = new ] || {
  echo 'copy_file did not create dest' >&2
  exit 1
}

# Identical dest: no warning, leave it.
err=$(copy_file "$src" "$dest" 2>&1 >/dev/null) || true
[ -z "$err" ] || {
  printf 'identical dest should be silent\n%s\n' "$err" >&2
  exit 1
}
ls "$dest".bak.* >/dev/null 2>&1 && {
  echo 'identical dest should not leave a backup' >&2
  exit 1
}

printf 'old\n' >"$dest"
err=$(copy_file "$src" "$dest" 2>&1 >/dev/null) || true
printf '%s\n' "$err" | grep -q "replacing $dest" || {
  printf 'missing replacement warning\n%s\n' "$err" >&2
  exit 1
}
[ "$(cat "$dest")" = new ] || {
  echo 'copy_file did not replace dest' >&2
  exit 1
}
# The old dest is kept next to it, and the warning says where.
backup=$(printf '%s\n' "$err" | sed -n 's/.*(backup: \(.*\))$/\1/p')
case "$backup" in
  "$dest".bak.[0-9]*) ;;
  *)
    printf 'warning should name a %s.bak.<time> backup\n%s\n' "$dest" "$err" >&2
    exit 1
    ;;
esac
[ "$(cat "$backup")" = old ] || {
  echo 'backup does not hold the old dest' >&2
  exit 1
}

# A shell sourcing ~/.zshrc runs the update, which copies a new .zshrc while
# zsh is still reading the old one. Replace the file, don't rewrite it in place.
printf 'old\n' >"$dest"
exec 3<"$dest"
copy_file "$src" "$dest" 2>/dev/null
[ "$(cat <&3)" = old ] || {
  echo 'copy_file rewrote dest in place under an open reader' >&2
  exit 1
}
exec 3<&-

printf 'old\n' >"$dest"
rm -f "$dest".bak.*
err=$(DRY_RUN=1 copy_file "$src" "$dest" 2>&1) || true
printf '%s\n' "$err" | grep -q "replacing $dest" || {
  printf 'dry-run missing replacement warning\n%s\n' "$err" >&2
  exit 1
}
printf '%s\n' "$err" | grep -q "would copy $src -> $dest" || {
  printf 'dry-run missing would-copy\n%s\n' "$err" >&2
  exit 1
}
[ "$(cat "$dest")" = old ] || {
  echo 'dry-run replaced dest' >&2
  exit 1
}
ls "$dest".bak.* >/dev/null 2>&1 && {
  echo 'dry-run left a backup' >&2
  exit 1
}

other="$work/other.txt"
printf 'other\n' >"$other"
ln -s "$other" "$work/link.txt"
copy_file "$src" "$work/link.txt" 2>/dev/null
[ ! -L "$work/link.txt" ] || {
  echo 'copy_file left dest as a symlink' >&2
  exit 1
}
[ "$(cat "$work/link.txt")" = new ] || {
  echo 'copy_file did not replace symlink' >&2
  exit 1
}
[ "$(cat "$other")" = other ] || {
  echo 'copy_file wrote through the symlink' >&2
  exit 1
}

mode_dest="$work/mode.txt"
copy_file "$src" "$mode_dest" 600
[ "$(file_mode "$mode_dest")" = 600 ] || {
  echo "copy_file mode: $(file_mode "$mode_dest")" >&2
  exit 1
}

# tmux plugins: clone tpm once, then install the declared plugins.
th="$work/tmuxhome"
mkdir -p "$th" "$work/tmuxbin" "$work/notmux"
printf '#!/bin/sh\n' >"$work/tmuxbin/tmux"
chmod +x "$work/tmuxbin/tmux"
out=$(HOME="$th" PATH="$work/tmuxbin" DRY_RUN=1 install_tmux_plugins 2>&1)
printf '%s\n' "$out" | grep -q "would run: git clone --depth 1 https://github.com/tmux-plugins/tpm $th/.tmux/plugins/tpm" || {
  printf 'tmux plugins dry-run missed the tpm clone\n%s\n' "$out" >&2
  exit 1
}
printf '%s\n' "$out" | grep -q "would run: $th/.tmux/plugins/tpm/bin/install_plugins" || {
  printf 'tmux plugins dry-run missed install_plugins\n%s\n' "$out" >&2
  exit 1
}
mkdir -p "$th/.tmux/plugins/tpm"
printf '#!/bin/sh\n' >"$th/.tmux/plugins/tpm/tpm"
chmod +x "$th/.tmux/plugins/tpm/tpm"
out=$(HOME="$th" PATH="$work/tmuxbin" DRY_RUN=1 install_tmux_plugins 2>&1)
printf '%s\n' "$out" | grep -q 'git clone' && {
  printf 'tmux plugins should not re-clone tpm\n%s\n' "$out" >&2
  exit 1
}
printf '%s\n' "$out" | grep -q 'install_plugins' || {
  printf 'tmux plugins should still install plugins with tpm present\n%s\n' "$out" >&2
  exit 1
}
out=$(HOME="$th" PATH="$work/notmux" DRY_RUN=1 install_tmux_plugins 2>&1)
printf '%s\n' "$out" | grep -q 'install_plugins' && {
  printf 'tmux plugins should skip without tmux\n%s\n' "$out" >&2
  exit 1
}

# A real run with a tmux server already up, as when install.sh runs from a
# shell inside tmux. That server never ran tpm, so it has no
# TMUX_PLUGIN_MANAGER_PATH; tpm's install_plugins asks for it and aborts.
# The stub tpm does what the real one does with that variable. Needs real
# tmux (CI installs it); the dry runs above cannot catch this.
if command -v tmux >/dev/null 2>&1; then
  rh="$work/tmuxreal"
  tpm_dir="$rh/.tmux/plugins/tpm"
  mkdir -p "$tpm_dir/bin"
  cp "$script_dir/../tmux/.tmux.conf" "$rh/.tmux.conf"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\ntmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins/"\n' >"$tpm_dir/tpm"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\ntmux start-server \\; show-environment -g TMUX_PLUGIN_MANAGER_PATH || exit 1\ntouch "$HOME/plugins-installed"\n' >"$tpm_dir/bin/install_plugins"
  chmod +x "$tpm_dir/tpm" "$tpm_dir/bin/install_plugins"
  # Short path: tmux socket paths are capped near 104 bytes.
  usock=$(mktemp -d /tmp/sauce-test-tmux.XXXXXX)
  HOME="$rh" TMUX_TMPDIR="$usock" tmux -f /dev/null new-session -d -s user
  user_tmux="$usock/tmux-$(id -u)/default"
  out=$(HOME="$rh" TMUX="$user_tmux,1,0" TMUX_TMPDIR="$usock" failed='' DRY_RUN=0 \
    bash -c 'SAUCE_LIB_ONLY=1 . "$1"; install_tmux_plugins; [ -z "$failed" ]' _ "$script_dir/install.sh" 2>&1) || {
    tmux -S "$user_tmux" kill-server 2>/dev/null || true
    rm -rf "$usock"
    printf 'tmux plugins failed with a tmux server already running\n%s\n' "$out" >&2
    exit 1
  }
  user_alive=0
  tmux -S "$user_tmux" has-session -t user 2>/dev/null && user_alive=1
  tmux -S "$user_tmux" kill-server 2>/dev/null || true
  rm -rf "$usock"
  [ -e "$rh/plugins-installed" ] || {
    printf 'tmux plugins: install_plugins did not run\n%s\n' "$out" >&2
    exit 1
  }
  [ "$user_alive" = 1 ] || {
    echo "tmux plugins killed the user's tmux server" >&2
    exit 1
  }
fi

# Full set of repo configs into a fake $HOME.
tree="$work/repo"
home="$work/home"
mkdir -p "$tree/zsh/linux" "$tree/zsh/darwin" "$tree/tmux" "$tree/git" "$tree/ohmyposh" "$tree/direnv" "$tree/ssh" "$tree/agents"
printf 'agent rules\n' >"$tree/agents/AGENTS.md"
# Fails like an offline clone, for the failed-run test below.
printf '%s\n' '#!/bin/sh' 'echo "tstack: offline" >&2' 'exit 1' >"$tree/agents/update-tstack.sh"
cp "$script_dir/../agents/tidy-claude.sh" "$tree/agents/tidy-claude.sh"
printf 'zshrc\n' >"$tree/zsh/linux/.zshrc"
printf 'zshrc\n' >"$tree/zsh/darwin/.zshrc"
printf 'tmux\n' >"$tree/tmux/.tmux.conf"
printf 'gitconfig\n' >"$tree/git/.gitconfig"
printf 'ignore\n' >"$tree/git/.gitignore_global"
printf 'omp\n' >"$tree/ohmyposh/theme.omp.json"
printf 'direnv\n' >"$tree/direnv/direnv.toml"
printf 'sshconfig\n' >"$tree/ssh/config"
printf 'keys\n' >"$tree/ssh/authorized_keys"
printf 'signers\n' >"$tree/ssh/allowed_signers"
mkdir -p "$home/.claude"
printf 'old-zshrc\n' >"$home/.zshrc"
# Another tool's block, with no newline at the end, must survive. The old
# saucefiguration.md import and file must go.
printf '@~/.claude/saucefiguration.md\n<!-- other:start -->\n@/elsewhere.md\n<!-- other:end -->' >"$home/.claude/CLAUDE.md"
printf 'old agent rules\n' >"$home/.claude/saucefiguration.md"

err=$(HOME="$home" SAUCE_ROOT="$tree" install_dotfiles 2>&1 >/dev/null) || true
printf '%s\n' "$err" | grep -q "replacing $home/.zshrc" || {
  printf 'install_dotfiles missing zshrc replacement warning\n%s\n' "$err" >&2
  exit 1
}
[ "$(cat "$home/.zshrc")" = zshrc ] || {
  echo 'install_dotfiles missed .zshrc' >&2
  exit 1
}
[ "$(cat "$home/.tmux.conf")" = tmux ] || {
  echo 'install_dotfiles missed .tmux.conf' >&2
  exit 1
}
[ "$(cat "$home/.gitconfig")" = gitconfig ] || {
  echo 'install_dotfiles missed .gitconfig' >&2
  exit 1
}
[ "$(cat "$home/.gitignore_global")" = ignore ] || {
  echo 'install_dotfiles missed .gitignore_global' >&2
  exit 1
}
[ "$(cat "$home/.config/ohmyposh/theme.omp.json")" = omp ] || {
  echo 'install_dotfiles missed ohmyposh theme' >&2
  exit 1
}
[ "$(cat "$home/.config/direnv/direnv.toml")" = direnv ] || {
  echo 'install_dotfiles missed direnv config' >&2
  exit 1
}
[ "$(cat "$home/.ssh/config")" = sshconfig ] || {
  echo 'install_dotfiles missed ssh config' >&2
  exit 1
}
[ "$(cat "$home/.ssh/authorized_keys")" = keys ] || {
  echo 'install_dotfiles missed authorized_keys' >&2
  exit 1
}
[ "$(cat "$home/.ssh/allowed_signers")" = signers ] || {
  echo 'install_dotfiles missed allowed_signers' >&2
  exit 1
}
[ "$(file_mode "$home/.ssh")" = 700 ] || {
  echo "ssh dir mode: $(file_mode "$home/.ssh")" >&2
  exit 1
}
[ "$(file_mode "$home/.ssh/config")" = 600 ] || {
  echo "ssh config mode: $(file_mode "$home/.ssh/config")" >&2
  exit 1
}
for dest in .codex/AGENTS.md .config/opencode/AGENTS.md .gemini/AGENTS.md .claude/AGENTS.md; do
  [ "$(cat "$home/$dest" 2>/dev/null)" = 'agent rules' ] || {
    echo "install_dotfiles missed agents/AGENTS.md -> ~/$dest" >&2
    exit 1
  }
done
[ ! -e "$home/.claude/saucefiguration.md" ] || {
  echo 'install_dotfiles kept the old ~/.claude/saucefiguration.md' >&2
  exit 1
}
want_claude=$(printf '%s\n' '<!-- other:start -->' '@/elsewhere.md' '<!-- other:end -->' '@~/.claude/AGENTS.md')
[ "$(cat "$home/.claude/CLAUDE.md")" = "$want_claude" ] || {
  printf 'CLAUDE.md import\n%s\n' "$(cat "$home/.claude/CLAUDE.md")" >&2
  exit 1
}
[ "$(file_mode "$home/.local/bin/update-tstack")" = 755 ] || {
  echo "update-tstack mode: $(file_mode "$home/.local/bin/update-tstack" 2>/dev/null)" >&2
  exit 1
}
# Re-run: the import is not added twice, and an identical update-tstack that
# lost +x gets it back.
chmod 644 "$home/.local/bin/update-tstack"
HOME="$home" SAUCE_ROOT="$tree" install_dotfiles >/dev/null 2>&1 || true
[ "$(cat "$home/.claude/CLAUDE.md")" = "$want_claude" ] || {
  printf 'CLAUDE.md import added twice\n%s\n' "$(cat "$home/.claude/CLAUDE.md")" >&2
  exit 1
}
[ "$(file_mode "$home/.local/bin/update-tstack")" = 755 ] || {
  echo "identical update-tstack kept mode $(file_mode "$home/.local/bin/update-tstack")" >&2
  exit 1
}

# update-tstack: copies only tstack's skills into both skill folders, keeps
# other skills, and replaces an old copy of a tstack skill. A local repo stands
# in for GitHub.
ts="$work/tstack-src"
mkdir -p "$ts/skills/council" "$ts/skills/file-pr"
printf 'new council\n' >"$ts/skills/council/SKILL.md"
printf 'file-pr\n' >"$ts/skills/file-pr/SKILL.md"
git -C "$ts" init -q
git -C "$ts" add -A
git -C "$ts" -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -qm init
th="$work/tstackhome"
mkdir -p "$th/.claude/skills/council" "$th/.claude/skills/improve"
printf 'old council\n' >"$th/.claude/skills/council/SKILL.md"
printf 'stale\n' >"$th/.claude/skills/council/stale.md"
printf 'mine\n' >"$th/.claude/skills/improve/SKILL.md"
out=$(HOME="$th" TSTACK_DIR="$th/tstack" TSTACK_URL="$ts" bash "$script_dir/../agents/update-tstack.sh" 2>&1) || {
  printf 'update-tstack failed\n%s\n' "$out" >&2
  exit 1
}
for dir in "$th/.claude/skills" "$th/.agents/skills"; do
  [ "$(cat "$dir/council/SKILL.md" 2>/dev/null)" = 'new council' ] &&
    [ -f "$dir/file-pr/SKILL.md" ] && [ ! -e "$dir/council/stale.md" ] || {
    printf 'update-tstack did not refresh %s\n%s\n' "$dir" "$out" >&2
    exit 1
  }
done
[ "$(cat "$th/.claude/skills/improve/SKILL.md")" = mine ] || {
  echo 'update-tstack touched a skill tstack does not ship' >&2
  exit 1
}
# Second run pulls the existing clone instead of cloning again.
HOME="$th" TSTACK_DIR="$th/tstack" TSTACK_URL="$ts" bash "$script_dir/../agents/update-tstack.sh" >/dev/null 2>&1 || {
  echo 'update-tstack failed on an existing clone' >&2
  exit 1
}

# tidy-claude: turns off listed plugins that are installed, and drops the
# skill's second copy of its commands and hooks only when Claude loads the
# skill as a plugin. Edited commands and other hooks stay.
if have jq; then
  tc="$work/tidyhome"
  tcs="$tc/.claude/skills/obsidian-second-brain/commands"
  mkdir -p "$tcs" "$tc/.claude/commands" "$tc/bin"
  printf 'a\n' | tee "$tcs/same.md" >"$tc/.claude/commands/same.md"
  printf 'a\n' >"$tcs/edited.md"
  printf 'mine\n' >"$tc/.claude/commands/edited.md"
  cat >"$tc/.claude/settings.json" <<'EOF'
{"enabledPlugins":{"ponytail@ponytail":true,"other@other":true},
 "hooks":{"SessionStart":[
   {"matcher":"","hooks":[{"type":"command","command":"/x/obsidian-second-brain/hooks/load.sh"}]},
   {"matcher":"","hooks":[{"type":"command","command":"mine.sh"}]}],
  "PostCompact":[{"matcher":"","hooks":[{"type":"command","command":"/x/obsidian-second-brain/hooks/bg.sh"}]}]}}
EOF
  tidy() { HOME="$tc" PATH="$tc/bin:$PATH" bash "$script_dir/../agents/tidy-claude.sh"; }
  tidy_state() { jq -c '[.enabledPlugins, (.hooks | map_values(length))]' "$tc/.claude/settings.json" | tr -d '\r'; }
  printf '%s\n' '#!/bin/sh' 'echo none' >"$tc/bin/claude"
  chmod +x "$tc/bin/claude"
  tidy >/dev/null
  [ "$(tidy_state)" = '[{"ponytail@ponytail":false,"other@other":true},{"SessionStart":2,"PostCompact":1}]' ] &&
    [ -f "$tc/.claude/commands/same.md" ] || {
    echo "tidy-claude without the skill plugin: $(tidy_state)" >&2
    exit 1
  }
  printf '%s\n' '#!/bin/sh' 'echo obsidian-second-brain@skills-dir' >"$tc/bin/claude"
  tidy >/dev/null
  [ "$(tidy_state)" = '[{"ponytail@ponytail":false,"other@other":true},{"SessionStart":1}]' ] &&
    [ ! -e "$tc/.claude/commands/same.md" ] && [ "$(cat "$tc/.claude/commands/edited.md")" = mine ] || {
    echo "tidy-claude with the skill plugin: $(tidy_state)" >&2
    exit 1
  }
  [ -z "$(tidy)" ] || {
    echo 'tidy-claude changed something on a second run' >&2
    exit 1
  }
fi

# authorized_keys on a server: keys only it has survive, after the repo's.
# The repo's line for a key replaces an old one with another comment.
aktree="$work/aktree"
cp -R "$tree" "$aktree"
printf '%s\n' \
  'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIrepo1 s@desktop' \
  'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIrepo2 s@macbook' >"$aktree/ssh/authorized_keys"
akh="$work/akhome"
mkdir -p "$akh/.ssh"
printf '%s\n' \
  'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIrepo1 old-comment' \
  '' \
  'from="10.0.0.0/8",no-pty ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIserver deploy@ci' >"$akh/.ssh/authorized_keys"
chmod 600 "$akh/.ssh/authorized_keys"
old_keys=$(cat "$akh/.ssh/authorized_keys")
HOME="$akh" SAUCE_ROOT="$aktree" install_dotfiles >/dev/null 2>&1 || true
want=$(printf '%s\n' \
  'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIrepo1 s@desktop' \
  'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIrepo2 s@macbook' \
  'from="10.0.0.0/8",no-pty ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIserver deploy@ci')
[ "$(cat "$akh/.ssh/authorized_keys")" = "$want" ] || {
  printf 'authorized_keys merge\n%s\n' "$(cat "$akh/.ssh/authorized_keys")" >&2
  exit 1
}
ak_backup=$(ls "$akh/.ssh"/authorized_keys.bak.*) || {
  echo 'replaced authorized_keys has no backup' >&2
  exit 1
}
[ "$(cat "$ak_backup")" = "$old_keys" ] || {
  echo 'authorized_keys backup does not hold the old file' >&2
  exit 1
}
# find -perm, not stat: GNU and BSD (macOS) stat take different flags.
for f in "$ak_backup" "$akh/.ssh/authorized_keys"; do
  [ -n "$(find "$f" -perm 600)" ] || {
    echo 'authorized_keys mode is not 600:' >&2
    ls -l "$f" >&2
    exit 1
  }
done
# Re-run: the merge is stable, so nothing is replaced or backed up again.
err=$(HOME="$akh" SAUCE_ROOT="$aktree" install_dotfiles 2>&1 >/dev/null) || true
printf '%s\n' "$err" | grep -q 'replacing' && {
  printf 're-run should replace nothing\n%s\n' "$err" >&2
  exit 1
}

# Real clone: every file in git/, ssh/, ohmyposh/, direnv/ must land in $HOME.
# zsh/ is only the platform .zshrc; install.sh and tests stay in the clone.
real_root=$(CDPATH='' cd -- "$script_dir/.." && pwd)
real_home="$work/realhome"
mkdir -p "$real_home"
HOME="$real_home" SAUCE_ROOT="$real_root" install_dotfiles >/dev/null
case "$(uname -s)" in
  Darwin) platform=darwin ;;
  *) platform=linux ;;
esac
cmp -s "$real_root/zsh/$platform/.zshrc" "$real_home/.zshrc" || {
  echo "install_dotfiles missed real zsh/$platform/.zshrc" >&2
  exit 1
}
cmp -s "$real_root/tmux/.tmux.conf" "$real_home/.tmux.conf" || {
  echo 'install_dotfiles missed real tmux/.tmux.conf' >&2
  exit 1
}
for src in "$real_root/git"/* "$real_root/git"/.[!.]*; do
  [ -f "$src" ] || continue
  cmp -s "$src" "$real_home/$(basename "$src")" || {
    echo "install_dotfiles missed real git/$(basename "$src")" >&2
    exit 1
  }
done
for src in "$real_root/ohmyposh"/* "$real_root/ohmyposh"/.[!.]*; do
  [ -f "$src" ] || continue
  cmp -s "$src" "$real_home/.config/ohmyposh/$(basename "$src")" || {
    echo "install_dotfiles missed real ohmyposh/$(basename "$src")" >&2
    exit 1
  }
done
for src in "$real_root/direnv"/* "$real_root/direnv"/.[!.]*; do
  [ -f "$src" ] || continue
  cmp -s "$src" "$real_home/.config/direnv/$(basename "$src")" || {
    echo "install_dotfiles missed real direnv/$(basename "$src")" >&2
    exit 1
  }
done
for src in "$real_root/ssh"/* "$real_root/ssh"/.[!.]*; do
  [ -f "$src" ] || continue
  cmp -s "$src" "$real_home/.ssh/$(basename "$src")" || {
    echo "install_dotfiles missed real ssh/$(basename "$src")" >&2
    exit 1
  }
done
for dest in .codex/AGENTS.md .config/opencode/AGENTS.md .gemini/AGENTS.md .claude/AGENTS.md; do
  cmp -s "$real_root/agents/AGENTS.md" "$real_home/$dest" || {
    echo "install_dotfiles missed real agents/AGENTS.md -> ~/$dest" >&2
    exit 1
  }
done
[ "$(cat "$real_home/.claude/CLAUDE.md")" = '@~/.claude/AGENTS.md' ] || {
  echo 'install_dotfiles did not create CLAUDE.md with the import' >&2
  exit 1
}
cmp -s "$real_root/agents/update-tstack.sh" "$real_home/.local/bin/update-tstack" || {
  echo 'install_dotfiles missed real agents/update-tstack.sh' >&2
  exit 1
}

# Whole run on a Linux box with no sudo rights and every installer script
# failing. PATH holds only these stubs and basic tools, so nothing real runs.
# Configs must still land and the rev be stamped, or the update prompt asks
# again in every new shell.
stubs="$work/stubs"
mkdir -p "$stubs"
for cmd in bash sh tr mktemp tar find mkdir mv chmod rm cp cmp dirname basename awk date; do
  ln -s "$(command -v "$cmd")" "$stubs/$cmd"
done
cat >"$stubs/uname" <<'EOF'
#!/bin/sh
case "$1" in -m) echo x86_64 ;; *) echo Linux ;; esac
EOF
printf '%s\n' '#!/bin/sh' 'echo 1000' >"$stubs/id"
printf '%s\n' '#!/bin/sh' 'echo "sudo: a password is required" >&2' 'exit 1' >"$stubs/sudo"
printf '%s\n' '#!/bin/sh' 'exit 100' >"$stubs/apt-get"
# A script that fails, for the installers piped from curl into a shell.
printf '%s\n' '#!/bin/sh' 'echo "exit 7"' 'exit 22' >"$stubs/curl"
printf '%s\n' '#!/bin/sh' 'case "$*" in *rev-parse*) echo 1111111111111111111111111111111111111111 ;; *) exit 128 ;; esac' >"$stubs/git"
# Only the scripts: chmod follows the symlinks above to the real tools, which
# a non-root user (CI) may not change.
chmod +x "$stubs/uname" "$stubs/id" "$stubs/sudo" "$stubs/apt-get" "$stubs/curl" "$stubs/git"
fail_home="$work/failhome"
mkdir -p "$fail_home"
status=0
out=$(env -i HOME="$fail_home" PATH="$stubs" SAUCE_ROOT="$tree" SAUCE_STATE_DIR="$work/failstate" \
  SAUCE_WSL_INTEROP="$work/wsl/none" "$BASH" "$script_dir/install.sh" 2>&1) || status=$?
[ "$status" = 1 ] || {
  printf 'failed install should exit 1, got %s\n%s\n' "$status" "$out" >&2
  exit 1
}
[ "$(cat "$fail_home/.zshrc" 2>/dev/null)" = zshrc ] || {
  printf 'failed install skipped the configs\n%s\n' "$out" >&2
  exit 1
}
[ "$(cat "$work/failstate/sha" 2>/dev/null)" = 1111111111111111111111111111111111111111 ] || {
  printf 'failed install did not stamp the rev\n%s\n' "$out" >&2
  exit 1
}
printf '%s\n' "$out" | grep -q 'apt-get update, Oh My Zsh install, nvm install, Oh My Posh install, tstack skills\. Configs are copied' || {
  printf 'missing summary of failed steps\n%s\n' "$out" >&2
  exit 1
}
# No sudo still falls back to ~/.local.
printf '%s\n' "$out" | grep -q 'Installing eza into ~/.local/bin' || {
  printf 'no ~/.local fallback without sudo\n%s\n' "$out" >&2
  exit 1
}
# Plain Linux: WSL-only packages are neither tried nor reported missing.
printf '%s\n' "$out" | grep -q 'wslu\|WSL' && {
  printf 'plain Linux run mentioned WSL packages\n%s\n' "$out" >&2
  exit 1
}

echo ok
