#!/usr/bin/env bash
# exitlag-kit, the whole install in one step (unofficial, not affiliated with ExitLag):
#
#   curl -fsSL https://raw.githubusercontent.com/bladescorp/exitlag-kit/main/get.sh | bash
#
# Run it again to update. Options go after `bash -s --`:  --sk-europe  |  --games ID,...
set -euo pipefail

main() {
  local repo=https://github.com/bladescorp/exitlag-kit pkg=exitlag-kit.pkg.tar.zst
  local exe_name=SetupExitLag-5.25.0-x64.exe unit=/etc/systemd/system/exitlag-redirect.service
  local state=${XDG_DATA_HOME:-$HOME/.local/share}/exitlag-kit
  step() { printf '\n==> %s\n' "$*"; }
  die() { echo "error: $*" >&2; exit 1; }

  case ${1:-} in ''|--sk-europe|--games) ;; *) die "unknown option '$1' (--sk-europe or --games ID,...)" ;; esac
  ((EUID != 0)) || die "run this as your normal user, not with sudo"
  command -v pacman >/dev/null || die "this installer is for Arch Linux and distributions based on it"
  [[ $(uname -m) == x86_64 ]] || die "x86_64 only"
  [[ -n ${DISPLAY:-} ]] || die "run this in a terminal inside your desktop session"
  local tmp; tmp=$(mktemp -d); trap "rm -rf '$tmp'" EXIT

  local exe='' installed=0
  [[ -d $state/home/pfx/drive_c/exitlag ]] && installed=1
  if ((!installed)); then
    step "Looking for the ExitLag installer ($exe_name)"
    local dl; dl=$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads")
    exe=$dl/$exe_name
    if [[ ! -s $exe ]]; then
      echo "Not there yet. Sign in at exitlag.com, download the Windows installer and save it to $dl"
      echo "It must be version 5.25.0. Waiting for it (Ctrl-C to stop)..."
      xdg-open https://www.exitlag.com >/dev/null 2>&1 || true
      until [[ -s $exe && ! -e $exe.part ]]; do sleep 3; done
    fi
    local size=0
    until [[ $(stat -c %s "$exe") == "$size" ]]; do size=$(stat -c %s "$exe"); sleep 3; done
    echo "found $exe"
  fi

  step "Downloading the package"
  curl -fsSL -o "$tmp/$pkg" "$repo/releases/latest/download/$pkg"
  curl -fsSL -o "$tmp/SHA256SUMS" "$repo/releases/latest/download/SHA256SUMS"
  (cd "$tmp" && grep " $pkg\$" SHA256SUMS | sha256sum -c --quiet) || die "the download is damaged, try again"

  step "Installing it (your sudo password)"
  sudo pacman -U --needed --noconfirm "$tmp/$pkg" ||
    die "pacman could not install it. Update your system (sudo pacman -Syu), then run this again"

  if ((!installed)); then
    step "Installing ExitLag (takes a minute or two)"
    exitlag-kit install "$exe"
  elif [[ ! -f $state/keep-all-files ]]; then
    step "Cleaning up unused files"
    exitlag-kit slim || echo "Close ExitLag, then run: exitlag-kit slim"
  fi

  step "Setting up the routing service"
  if (($#)); then
    exitlag-kit setup "$@"
  elif [[ -f $unit ]]; then
    # already set up: keep the earlier choice of games
    local games file=()
    games=$(sed -n 's/^ExecStart=.* --games \([^ ]*\).*/\1/p' "$unit")
    if grep -q -- '--games-file' "$unit"; then
      cp /usr/local/lib/exitlag-linux/extra-games.json "$tmp/games.json"
      file=(--games-file "$tmp/games.json")
    fi
    sudo /usr/lib/exitlag-kit/redirector/system-install.sh --games "${games:-,}" "${file[@]}"
  else
    choose_game
  fi

  # Hyprland: one line in your config so ExitLag tiles like other windows (harmless once removed)
  local hypr=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua rule=/usr/share/exitlag-kit/hyprland.lua
  if [[ -f $hypr ]]; then
    grep -qF "$rule" "$hypr" ||
      printf '\npcall(dofile, "%s") -- exitlag-kit: ExitLag tiles like other windows\n' "$rule" >>"$hypr"
    # every run: the line may be there already while the file it loads has just changed
    hyprctl reload >/dev/null 2>&1 || true
  fi

  step "Done"
  echo "Press Super+Space and type ExitLag (other desktops: your app menu)."
  echo "The first time: sign in with Google or Discord, pick your game and apply its route."
}

# ask which game to capture by its ports; games without ports use a Steam launch option instead
choose_game() {
  local name='' id='' line
  { read -rp "Game to route (part of its name, Enter to skip): " name </dev/tty; } 2>/dev/null || true
  if [[ -n $name ]]; then
    exitlag-kit find "$name" | head -20
    read -rp "Its id (first column, Enter to skip): " id </dev/tty || true
  fi
  line=$([[ -z $id ]] || exitlag-kit find "$id" | awk -v id="$id" '$1 == id')
  if [[ -n $line && $line != *"exitlag-run only"* ]]; then
    exitlag-kit setup --games "$id"
  else
    exitlag-kit setup
    echo "For a Steam game, set this as its launch option:  exitlag-run ${id:-GAME-ID} -- %command%"
  fi
}

main "$@"
