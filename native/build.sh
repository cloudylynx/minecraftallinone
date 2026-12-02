#!/usr/bin/env bash
# 编译 libmcjni.so（cubiomes JNI 桥）
#
# 用法:
#   ./native/build.sh              # 自动找 NDK
#   NDK=/path/to/ndk ./native/build.sh
#
# 产物会输出到 android/app/src/main/jniLibs/<abi>/libmcjni.so
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CUBIOMES="$ROOT/third_party/cubiomes"
OUT="$ROOT/android/app/src/main/jniLibs"

# ── 找 NDK ──
if [ -z "${NDK:-}" ]; then
  # 用 ${VAR:-} 避免 set -u 报错
  for cand in \
    "${ANDROID_HOME:-}/ndk"/* \
    "${ANDROID_SDK_ROOT:-}/ndk"/* \
    "${HOME:-}/Android/Sdk/ndk"/* \
    /opt/android-sdk/ndk/* ; do
    if [ -d "$cand" ]; then
      NDK="$cand"   # 遍历顺序即字典序，最后一个是最新
    fi
  done
fi
[ -n "${NDK:-}" ] && [ -d "$NDK" ] || {
  echo "错误：找不到 NDK。请设置 ANDROID_HOME 或 NDK 环境变量。"
  echo "  NDK=/path/to/ndk ./native/build.sh"
  exit 1
}

TC="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
[ -d "$TC" ] || TC="$NDK/toolchains/llvm/prebuilt/darwin-x86_64/bin"
[ -d "$TC" ] || { echo "错误：找不到 LLVM 工具链"; exit 1; }

API=24

SRCS=(
  "$ROOT/native/mc_jni.c"
  "$CUBIOMES/noise.c"
  "$CUBIOMES/biomes.c"
  "$CUBIOMES/layers.c"
  "$CUBIOMES/biomenoise.c"
  "$CUBIOMES/cave.c"
  "$CUBIOMES/generator.c"
  "$CUBIOMES/finders.c"
  "$CUBIOMES/jigsaw.c"
  "$CUBIOMES/util.c"
  "$CUBIOMES/quadbase.c"
  "$CUBIOMES/mt.c"
)

echo "NDK: $NDK"
echo

for pair in \
  "aarch64-linux-android${API}-clang:arm64-v8a" \
  "armv7a-linux-androideabi${API}-clang:armeabi-v7a" \
  "x86_64-linux-android${API}-clang:x86_64" ; do

  CC_NAME="${pair%%:*}"
  ABI="${pair##*:}"
  CC="$TC/$CC_NAME"

  if [ ! -x "$CC" ]; then
    echo "跳过 $ABI（找不到 $CC）"
    continue
  fi

  echo "编译 $ABI ..."
  mkdir -p "$OUT/$ABI"
  "$CC" -shared -fPIC -O2 -fwrapv -std=gnu11 \
    -Wno-c23-extensions \
    -o "$OUT/$ABI/libmcjni.so" \
    "${SRCS[@]}" \
    -I"$CUBIOMES" -lm -llog

  echo "  ✓ $OUT/$ABI/libmcjni.so ($(du -h "$OUT/$ABI/libmcjni.so" | cut -f1))"
done

echo
echo "完成。现在可以 flutter build apk"
