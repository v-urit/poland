#!/usr/bin/env bash
# Private arm64 debug APK only. Do not copy these files into src/main or release.
set -euo pipefail
cd "$(dirname "$0")/../.."
rev=fcb04d3b46fde69a6f73461a75567f94d613f0f9
work="$PWD/build/mestra-asr"
mkdir -p "$work"
if [[ ! -f "$work/src/Cargo.toml" ]]; then
  mkdir -p "$work/src"
  curl -fsSL --retry 3 "https://codeload.github.com/dkaraush/tinyasr/tar.gz/$rev" -o "$work/source.tar.gz"
  tar -xzf "$work/source.tar.gz" -C "$work/src" --strip-components=1
fi
root="$work/src"
target=aarch64-linux-android
rustup target add "$target"
cargo build --offline --manifest-path "$root/Cargo.toml" --release --features c-api --target "$target"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
ndk="${ANDROID_NDK_HOME:-}"
if [[ ! -d "$ndk/toolchains" ]]; then
  ndk=$(ls -d "$sdk"/ndk/* | sort | tail -1)
fi
cc=$(echo "$ndk"/toolchains/llvm/prebuilt/*/bin/aarch64-linux-android24-clang)
debug=android/app/src/debug
out="$debug/jniLibs/arm64-v8a"
mkdir -p "$out" "$debug/assets/tiny"
"$cc" -Oz -shared -fPIC -Wall -Werror -I"$root/include" tool/offline/bridge.c \
  "$root/target/$target/release/libtinyasr.a" -Wl,--no-undefined,-z,max-page-size=16384 -landroid -llog -ldl -lm -lz -o "$out/libmestra_asr.so"
for pack in ar en-es-it-pt en-ru-uk fr-de ka-hy tr-az zh; do
  cp "$root/models/$pack.tzf.gz" "$debug/assets/tiny/"
done
cp "$root/models/silero_vad.onnx.gz" "$root/LICENSE" "$debug/assets/tiny/"
