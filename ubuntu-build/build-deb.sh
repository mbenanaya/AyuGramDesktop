#!/bin/bash
# Run from the repo root on an amd64 Ubuntu machine with Docker. Output: ./ayugram-desktop_<ver>_amd64.deb
set -e
R=$PWD; V=$(awk '/AppVersionStr /{print $2}' Telegram/build/version)
export DOCKER_DEFAULT_PLATFORM=linux/amd64
docker build -t ayu_env -f ubuntu-build/Dockerfile ubuntu-build
docker run --rm -e CMAKE_BUILD_PARALLEL_LEVEL=${JOBS:-3} -u $(id -u):$(id -g) -w /usr/src/tdesktop -v "$R:/usr/src/tdesktop" ayu_env \
  /usr/src/tdesktop/Telegram/build/docker/centos_env/build.sh \
  -D DESKTOP_APP_DISABLE_AUTOUPDATE=ON -D TDESKTOP_API_ID=2040 -D TDESKTOP_API_HASH=b18441a1ff607e10a989891a5462e627
P=ayugram-desktop_${V}_amd64; rm -rf $P; mkdir -p $P/DEBIAN $P/usr/bin $P/usr/share/applications
install -m755 out/Release/AyuGram $P/usr/bin/ayugram-desktop
docker run --rm -v "$R/$P:/p" ayu_env strip /p/usr/bin/ayugram-desktop
for s in 16 32 48 64 128 256 512; do
  f=ubuntu-build/icons/$s.png
  if [ -f $f ]; then d=$P/usr/share/icons/hicolor/${s}x${s}/apps; mkdir -p $d; install -m644 $f $d/com.ayugram.desktop.png; fi
done
cat > $P/usr/share/applications/com.ayugram.desktop.desktop <<D
[Desktop Entry]
Name=Telegram
Exec=ayugram-desktop -- %u
Icon=com.ayugram.desktop
Type=Application
Categories=Chat;Network;InstantMessaging;Qt;
MimeType=x-scheme-handler/tg;
StartupWMClass=AyuGram
D
cat > $P/DEBIAN/control <<C
Package: ayugram-desktop
Version: $V
Architecture: amd64
Maintainer: mbenanaya <mbenanaya@users.noreply.github.com>
Section: net
Priority: optional
Depends: libc6, libglib2.0-0t64 | libglib2.0-0, libcairo2, libpango-1.0-0, libpangocairo-1.0-0, libpangoft2-1.0-0, libfreetype6, libfontconfig1, libx11-6, libxcb1, libgl1
Description: Telegram Desktop (AyuGram fork)
 Author: mbenanaya
C
docker run --rm -u $(id -u):$(id -g) -v "$R:/w" -w /w ubuntu:24.04 dpkg-deb --root-owner-group -b $P $P.deb
echo "Done: $P.deb  ->  sudo apt install ./$P.deb"
