# Maintainer: bladescorp
pkgname=exitlag-kit
pkgver=0.6.3
pkgrel=1
pkgdesc="Run the ExitLag Windows client on Linux (unofficial, not affiliated with ExitLag)"
arch=(x86_64)
url="https://github.com/bladescorp/exitlag-kit"
license=(MIT)
depends=(bash wine bubblewrap nftables iproute2 python xdotool xorg-server-xvfb)
makedepends=(git mingw-w64-gcc)
optdepends=('libnotify: desktop notifications')
install=exitlag-kit.install
options=(!strip !debug)
_commit=ab6680d864aa1b1ea4b457c6ee1b26ac5fbd29ad   # femoral/exitlag-linux v0.3.0
source=("exitlag-linux::git+https://github.com/femoral/exitlag-linux.git#commit=$_commit"
        exitlag-kit exitlag-kit.desktop LICENSE
        no-debug-commands.patch readonly-root.patch hyprland.lua
        share-ipc.patch)
sha256sums=('SKIP' '3239eb8ad5a4c6491f6be16a562e93b091fd93677c873a8c0d33ba9c1f7d44de' '41fe831eda2cd334e35f76987995fe6f30faf409e8ae5c1dc33058f908a54725' '9be55ebb7dc71e574d268ebdeb84416233696fe0545ee09da4b9e7565395819a' 'f1b8346f9cf86694c9925fa249e677d22c366ba62599ae100930b3891fba7c69' 'a1f0db07f16299c6bec9276c07da3ee84706bab36d9c0b1fea7daf125336f43a' 'c99097f647520d2228e1b0c3b90cddaa31e1d78e8793e200aaa980999d35bf54' 'd42f4564ca5608c8ea4cc453464f72969bdaa4e849b9c7f873be6cc67cc2a362')

prepare() {
  cd exitlag-linux
  patch -p1 -i "$srcdir/no-debug-commands.patch"
  patch -p1 -i "$srcdir/readonly-root.patch"
  patch -p1 -i "$srcdir/share-ipc.patch"
}

build() {
  cd exitlag-linux
  EXITLAG_DEPS=host ./shim/build.sh
}

package() {
  local lib="$pkgdir/usr/lib/$pkgname"
  install -d "$lib"/{scripts,redirector,shim/build}
  cd exitlag-linux
  install -m755 install.sh launch.sh exitlag-run "$lib/"
  install -m644 scripts/common.sh "$lib/scripts/"
  install -m755 redirector/{rules.sh,system-install.sh,exitlag-redirect.py} "$lib/redirector/"
  install -m644 redirector/{games.json,games-catalog.json} "$lib/redirector/"
  install -m755 shim/apply.sh shim/build.sh "$lib/shim/"
  install -m755 shim/build/{nfapi.dll,nfextlag.sys,standin.exe} "$lib/shim/build/"
  install -Dm755 "$srcdir/exitlag-kit" "$pkgdir/usr/bin/exitlag-kit"
  install -Dm644 "$srcdir/exitlag-kit.desktop" "$pkgdir/usr/share/applications/exitlag-kit.desktop"
  install -Dm644 "$srcdir/hyprland.lua" "$pkgdir/usr/share/$pkgname/hyprland.lua"
  install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
  install -Dm644 LICENSE "$pkgdir/usr/share/licenses/$pkgname/LICENSE.exitlag-linux"
}
