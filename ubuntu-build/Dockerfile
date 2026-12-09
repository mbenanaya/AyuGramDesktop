FROM ghcr.io/telegramdesktop/tdesktop/centos_env:latest
USER root
WORKDIR /tmp/w
RUN <<X
set -e
git init patches && cd patches
git remote add origin https://github.com/desktop-app/patches.git
git fetch --depth=1 origin 519aaa084608fa6f9a2bfbd1959d133c44d94227
git reset --hard FETCH_HEAD
cd ..
RUST_TOOLCHAIN=1.96.1
export RUSTUP_HOME=/usr/src/rustup CARGO_HOME=/usr/src/cargo
wget -O rustup-init.sh https://sh.rustup.rs
sh rustup-init.sh -y --no-modify-path --profile minimal --default-toolchain $RUST_TOOLCHAIN
export RUSTUP_TOOLCHAIN=$RUST_TOOLCHAIN PATH=/usr/src/cargo/bin:$PATH
git init tlottie && cd tlottie
git remote add origin https://github.com/dkaraush/tlottie.git
git fetch --depth=1 origin 31f1b542f88e7b4be9a01e749920d857535fc715
git reset --hard FETCH_HEAD
git apply ../patches/tlottie.patch
cargo rustc --lib --release --locked --features c-api --crate-type staticlib --target x86_64-unknown-linux-gnu -- --print native-static-libs
mkdir -p /usr/local/lib /usr/local/include/tlottie
objcopy --strip-debug target/x86_64-unknown-linux-gnu/release/libtlottie.a /usr/local/lib/libtlottie.a
cp include/tlottie.h /usr/local/include/tlottie/tlottie.h
cd .. && rm -rf tlottie patches /usr/src/rustup /usr/src/cargo
git clone -b v3.2.4 --depth=1 https://github.com/ada-url/ada.git
cd ada
cmake -B build . -DADA_TESTING=OFF -DADA_TOOLS=OFF -DADA_INCLUDE_URL_PATTERN=OFF
cmake --build build
cmake --install build
cd .. && rm -rf ada
X
