# exitlag-kit

Run the [ExitLag](https://www.exitlag.com) Windows client on Arch Linux and route games through it.

**Unofficial. Not affiliated with, endorsed by or supported by ExitLag.** Using it this way may break
ExitLag's terms of service, and an ExitLag update can break it. Don't send ExitLag support tickets
about it. It comes with no warranty.

This is a small package around [femoral/exitlag-linux](https://github.com/femoral/exitlag-linux)
(MIT), which does the real work. The package builds version 0.3.0 of it from source.

## What you need

- Arch Linux (or an Arch-based distribution) on x86_64, with X11 or XWayland.
- Your own ExitLag account that signs in with **Google or Discord** (email sign-in fails under Wine).
- The ExitLag **5.25.0** Windows installer, downloaded from your account. Other versions don't work.

No ExitLag files are included.

## Install

One command:

```sh
curl -fsSL https://raw.githubusercontent.com/bladescorp/exitlag-kit/main/get.sh | bash
```

It waits for you to download the ExitLag installer if it isn't in your Downloads folder, asks for your
sudo password and installs the app without showing any installer windows. It does not choose any game
for you. Then press **Super+Space** (or open
your app menu) and type **ExitLag**. Run the same command again to update.

Read [get.sh](get.sh) first if you don't like piping a script into a shell. By hand:

```sh
curl -LO https://github.com/bladescorp/exitlag-kit/releases/latest/download/exitlag-kit.pkg.tar.zst
sudo pacman -U ./exitlag-kit.pkg.tar.zst
exitlag-kit install ~/Downloads/SetupExitLag-5.25.0-x64.exe
exitlag-kit setup
exitlag-kit on
```

Sign in. To route a game, see [Telling it which game to route](#telling-it-which-game-to-route).

## Updates

Opening ExitLag checks GitHub once a day for a newer release of this package. If there is one, a
terminal asks to install it: press Enter, then type your password. `exitlag-kit update` does the same
by hand. Turn the check off with `EXITLAG_KIT_NO_UPDATE_CHECK=1`.

**A new ExitLag version does not arrive the day it comes out.** Each version needs new work in the
Linux layer ([exitlag-linux](https://github.com/femoral/exitlag-linux)) and then a release here. When
such a release is installed, the update asks you to download the new ExitLag installer from your
account and does the rest. If ExitLag stops accepting the old version before then, it will not work
until support arrives.

Maintainers: a daily workflow opens an issue when upstream has a new release. Nothing is published
automatically, because this code runs as root on users' PCs. GitHub switches scheduled workflows off
after 60 days without repository activity; re-enable it on the Actions tab.

## If you installed v0.6.1

Its installer could delete your desktop's X11 socket, after which X11 programs would not open. Log out
and back in to restore it, then update.

## Window and tray (Hyprland)

The installer adds one line to `~/.config/hypr/hyprland.lua` that loads
`/usr/share/exitlag-kit/hyprland.lua`, so ExitLag opens tiled and your tiling keybinds act on it as
on any window. Delete that line to undo. It acts on windows opened afterwards. Limits: ExitLag draws a fixed-size interface (1280x720 to sign in,
632x694 after), so a narrower tile cuts off the right side, and a bigger one leaves it in the
top-left. Super+T floats it again. Tiling was seen working on the sign-in
window; the signed-in window is not confirmed yet.

Once you are signed in, closing the window can hide ExitLag to the tray instead of quitting, and
it keeps routing. Wine draws the tray as a small white pill with the ExitLag icon; the Hyprland rule
keeps it out of sight. To get a hidden window back, open **ExitLag** again from your app menu: the
pill appears, and clicking it should show the window (not tested by us). The rule also hides the
tray window of any other Wine program. To quit: `exitlag-kit off`.

## Disk space

`install` removes parts of ExitLag that only work on Windows (uninstaller, FPS overlay service,
driver installers, unused renderers) and, on btrfs or XFS, shares Wine's duplicate files with the
system copy. Run `exitlag-kit slim` to do it again, for example after a Wine update. Options inside ExitLag's
own window can't be removed; the app is closed source.

The slimmed copy was only tested up to the sign-in screen. If something fails after you sign in, get
the full copy back (you sign in again):

```sh
rm -rf ~/.local/share/exitlag-kit
EXITLAG_KIT_KEEP=1 exitlag-kit install ~/Downloads/SetupExitLag-5.25.0-x64.exe
```

## Telling it which game to route

Unlike on Windows, picking a game inside ExitLag is not enough: Linux also has to know which traffic
is the game's. The order matters: open ExitLag, sign in, pick the game and apply its route, and only
then start the game. Either start the game through ExitLag with a Steam launch option (works for any game ExitLag knows):

```
exitlag-run GAME-ID -- %command%
```

or capture it by its server ports, with no change to how you start it:

```sh
exitlag-kit find warframe              # look up the id and whether it has ports
exitlag-kit setup --games GAME-ID      # only for games that list ports
```

`setup` replaces the earlier choice. After upgrading the package by hand, run `exitlag-kit update`.

## Check that it works, and whether it helps

`exitlag-kit status` shows what is going through ExitLag. A `via exitlag` line alone is not proof:
also check that the game stays connected and that status reports no dropped connections.

Then **compare your in-game ping with and without it**. If your normal route is already good, ExitLag
can make it worse. In the one setup this was measured on it went from
about 110 ms to 130-135 ms.

## Stopping and removing

- Quit with `exitlag-kit off`. Quitting drops **every connection listed by `status`**, including the
  `via direct` ones: ExitLag passed those, but they still run through the local service. Closing the
  window may only hide ExitLag (see above), which drops nothing.
- `exitlag-kit uninstall` removes the routing service. `sudo pacman -R exitlag-kit` removes the package.
  Your ExitLag sign-in stays in `~/.local/share/exitlag-kit` until you delete it.

## What runs with privileges

`setup` installs a systemd service that adds nftables rules and a routing rule as root; the
redirector itself runs as a throwaway user with `CAP_NET_RAW`. ExitLag runs in a sandbox that
cannot see your home folder. While it runs, local programs can reach ports 47800-47802 on
127.0.0.1. This package removes upstream's debug commands on port 47800, which would let any local
program read ExitLag's memory.

## Differences from upstream

Two small patches (`*.patch`): the debug commands above, and support for a read-only install folder.

## Tested

On Arch: a clean install and ExitLag's start to the sign-in screen from the package, and upstream's
end-to-end routing test (a stand-in in ExitLag's place) with the patched component. A real game was
routed only with unpatched upstream 0.3.0, and `setup` from this package ran with games captured by
port. `exitlag-run` and use after sign-in are untested with this package, as are other games and
distributions. The update paths were tested with stand-ins only; no newer supported ExitLag exists yet.
