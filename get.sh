#!/usr/bin/env bash
# exitlag-kit, the whole install in one step (unofficial, not affiliated with ExitLag):
#
#   curl -fsSL https://raw.githubusercontent.com/bladescorp/exitlag-kit/main/get.sh | bash
#
# It installs the ExitLag app and nothing else: no games are chosen for you. Run it again to update.
set -euo pipefail

main() {
  local repo=https://github.com/bladescorp/exitlag-kit pkg=exitlag-kit.pkg.tar.zst
  local exe_name=SetupExitLag-5.25.0-x64.exe unit=/etc/systemd/system/exitlag-redirect.service
  local state=${XDG_DATA_HOME:-$HOME/.local/share}/exitlag-kit
  step() { printf '\n==> %s\n' "$*"; }
  die() { echo "error: $*" >&2; exit 1; }

  ((EUID != 0)) || die "run this as your normal user, not with sudo"
  command -v pacman >/dev/null || die "this installer is for Arch Linux and distributions based on it"
  [[ $(uname -m) == x86_64 ]] || die "x86_64 only"
  [[ -n ${DISPLAY:-} ]] || die "run this in a terminal inside your desktop session"
  local tmp; tmp=$(mktemp -d); trap "rm -rf '$tmp'" EXIT

  ! pgrep -f -- "bwrap .*--bind [^ ]+ /home/sbx( |$)" >/dev/null ||
    die "ExitLag is running. Quit it first (exitlag-kit off), then run this again"

  step "Downloading the package"
  curl -fsSL -o "$tmp/$pkg" "$repo/releases/latest/download/$pkg"
  curl -fsSL -o "$tmp/SHA256SUMS" "$repo/releases/latest/download/SHA256SUMS"
  (cd "$tmp" && grep " $pkg\$" SHA256SUMS | sha256sum -c --quiet) || die "the download is damaged, try again"

  # which ExitLag version this package needs, and which one is installed
  local want have=''
  want=$(bsdtar -xOf "$tmp/$pkg" usr/bin/exitlag-kit | sed -n 's/^VERSION=//p')
  [[ -n $want ]] || die "cannot read the ExitLag version from the package"
  if [[ -d $state/home/pfx/drive_c/exitlag &&
        ( -f $state/exitlag-version || -f $state/original/nfapi.dll ) ]]; then
    have=$(cat "$state/exitlag-version" 2>/dev/null || echo 5.25.0)
  fi

  local exe=''
  if [[ $have != "$want" ]]; then
    local exe_name=SetupExitLag-$want-x64.exe
    step "Looking for the ExitLag installer ($exe_name)"
    local dl; dl=$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads")
    [[ -n $dl && ${dl%/} != "$HOME" ]] || dl=$HOME/Downloads   # xdg-user-dir says $HOME when unset
    exe=$dl/$exe_name
    if [[ ! -s $exe ]]; then
      echo "Not there yet. Sign in at exitlag.com, download the Windows installer and save it to $dl"
      echo "It must be version $want. Waiting for it (Ctrl-C to stop)..."
      xdg-open https://www.exitlag.com >/dev/null 2>&1 || true
      until [[ -s $exe && ! -e $exe.part ]]; do sleep 3; done
    fi
    local size=0
    until [[ $(stat -c %s "$exe") == "$size" ]]; do size=$(stat -c %s "$exe"); sleep 3; done
    echo "found $exe"
  fi

  step "Installing it (your sudo password)"
  sudo pacman -U --needed --noconfirm "$tmp/$pkg" ||
    die "pacman could not install it. Update your system (sudo pacman -Syu), then run this again"

  if [[ $have != "$want" ]]; then
    step "Installing ExitLag $want (takes a minute or two)"
    exitlag-kit install "$exe"
  else
    step "Updating the Linux components"
    exitlag-kit patch
    [[ -f $state/keep-all-files ]] || exitlag-kit slim
  fi

  step "Setting up the routing service"
  if [[ -f $unit ]]; then
    # already set up: keep the earlier choice of games
    local games file=()
    games=$(sed -n 's/^ExecStart=.* --games \([^ ]*\).*/\1/p' "$unit")
    if grep -q -- '--games-file' "$unit"; then
      cp /usr/local/lib/exitlag-linux/extra-games.json "$tmp/games.json"
      file=(--games-file "$tmp/games.json")
    fi
    sudo /usr/lib/exitlag-kit/redirector/system-install.sh --games "${games:-,}" "${file[@]}"
  else
    exitlag-kit setup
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
  echo "To route a game, first add this to its Steam launch options:"
  echo "  exitlag-run GAME-ID -- %command%      (exitlag-kit find NAME shows the id)"
  echo "Then open ExitLag, sign in, pick the game, apply its route, and only then start the game."
}

main "$@"
