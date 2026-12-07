#!/usr/bin/env bash
# FFmpeg for OpenToonz: ffmpeg.exe + ffprobe.exe sharing DLLs, MinGW-w64 UCRT
# (FFmpeg runs as a separate process, so its toolchain does not have to
# match OpenToonz). Only what OpenToonz imports and exports, plus hardware
# decoding (D3D11VA/DXVA2/D3D12VA) and hardware H.264/HEVC encoders
# (Media Foundation for any GPU, Intel QSV, NVIDIA NVENC).
# Usage: build.sh <sources dir> <install dir>
set -euo pipefail
SRC=$1
OUT=$2
DEPS=$PWD/deps
mkdir -p "$DEPS" "$OUT"
export PKG_CONFIG_PATH=$DEPS/lib/pkgconfig
OPT="-O3 -march=x86-64-v3 -pipe"
export CFLAGS="$OPT" CXXFLAGS="$OPT"
J=$(nproc)

# x264 (H.264 encoder, GPL)
cd "$SRC/x264"
./configure --prefix="$DEPS" --enable-static --disable-cli --enable-pic \
  --disable-opencl --bit-depth=8 --chroma-format=all
make -j"$J" && make install

# libvpx (VP8/VP9 encoder and alpha WebM decoder)
cd "$SRC/libvpx"
./configure --prefix="$DEPS" --target=x86_64-win64-gcc --enable-static \
  --disable-shared --disable-examples --disable-tools --disable-docs \
  --disable-unit-tests --enable-vp9-highbitdepth --enable-runtime-cpu-detect \
  --as=nasm
make -j"$J" && make install

# dav1d (AV1 decoder)
cd "$SRC/dav1d"
meson setup build --prefix="$DEPS" --buildtype=release --default-library=static \
  -Denable_tools=false -Denable_tests=false
ninja -C build && ninja -C build install

# nv-codec-headers (NVENC/NVDEC are loaded at run time, headers only)
cd "$SRC/nv-codec-headers"
make PREFIX="$DEPS" install

# libvpl (Intel Quick Sync dispatcher). It is C++: FFmpeg links the static
# libstdc++ with it (--extra-libs below), so no libstdc++ DLL is shipped
cd "$SRC/libvpl"
# Its wcscpy_s/wcscat_s fallbacks for old MSVC also hit GCC and break MinGW's
# own stralign.h
sed -i 's/^#if _MSC_VER < 1400$/#if defined(_MSC_VER) \&\& _MSC_VER < 1400/' \
  libvpl/src/windows/mfx_dispatcher_defs.h
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$DEPS" -DBUILD_SHARED_LIBS=OFF \
  -DBUILD_TOOLS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTS=OFF -DINSTALL_EXAMPLES=OFF
cmake --build build && cmake --install build

cd "$SRC/ffmpeg"
DEC=h264,hevc,vp8,vp9,libdav1d,prores,mpeg4,mpeg2video,mjpeg,png,apng,gif,webp,\
dnxhd,ffv1,qtrle,rawvideo,utvideo,huffyuv,bmp,tiff,\
aac,mp3,mp3float,opus,vorbis,flac,alac,ac3,eac3,pcm_s16le,pcm_s16be,pcm_s24le,\
pcm_s24be,pcm_s32le,pcm_f32le,pcm_f32be,pcm_u8,libvpx_vp8,libvpx_vp9
ENC=libx264,libvpx_vp8,libvpx_vp9,prores_ks,gif,apng,png,rawvideo,aac,\
pcm_s16le,pcm_s24le,pcm_f32le,h264_mf,hevc_mf,h264_qsv,hevc_qsv,\
h264_nvenc,hevc_nvenc
DMX=mov,matroska,avi,gif,apng,image2,image2pipe,mp3,wav,aiff,ogg,flac,\
mpegts,webp_pipe,png_pipe,rawvideo,pcm_s16le,pcm_f32le,s16le,f32le
MUX=mp4,mov,webm,matroska,gif,apng,image2,image2pipe,wav,pcm_s16le,\
pcm_f32le,s16le,f32le,rawvideo,null
PARSE=h264,hevc,vp8,vp9,av1,aac,mpegaudio,mpeg4video,png,gif,mjpeg,webp,\
opus,vorbis,flac,dnxhd,ac3
HW=h264_d3d11va,h264_d3d11va2,h264_dxva2,h264_d3d12va,hevc_d3d11va,\
hevc_d3d11va2,hevc_dxva2,hevc_d3d12va,vp9_d3d11va,vp9_d3d11va2,vp9_dxva2,\
vp9_d3d12va,av1_d3d11va,av1_d3d11va2,av1_dxva2,av1_d3d12va

./configure --prefix="$OUT" --enable-gpl --enable-version3 \
  --enable-shared --disable-static --disable-programs --enable-ffmpeg \
  --enable-ffprobe --disable-doc --disable-debug --disable-autodetect \
  --enable-w32threads --enable-zlib --enable-bzlib \
  --disable-everything \
  --enable-decoder="$DEC" --enable-encoder="$ENC" \
  --enable-demuxer="$DMX" --enable-muxer="$MUX" --enable-parser="$PARSE" \
  --enable-hwaccel="$HW" --enable-bsfs --enable-filters \
  --enable-protocol=file,pipe \
  --enable-libx264 --enable-libvpx --enable-libdav1d \
  --enable-d3d11va --enable-dxva2 --enable-d3d12va --enable-mediafoundation \
  --enable-libvpl --enable-ffnvcodec --enable-nvenc --enable-nvdec \
  --extra-cflags="$OPT -I$DEPS/include" --extra-ldflags="-L$DEPS/lib -static-libgcc" \
  --extra-libs="-l:libstdc++.a -lwinpthread" \
  --pkg-config-flags=--static || { tail -n 80 ffbuild/config.log; exit 1; }
make -j"$J" && make install

# MSYS2 DLLs the binaries need (MinGW runtime, zlib, bzip2)
for dll in libwinpthread-1.dll libz-1.dll libbz2-1.dll; do
  cp "/ucrt64/bin/$dll" "$OUT/bin/"
done

# Every DLL imported must be in the package or in Windows
missing=0
for f in "$OUT"/bin/*.exe "$OUT"/bin/*.dll; do
  for dll in $(objdump -p "$f" | awk '/DLL Name/ {print $3}'); do
    case "$dll" in api-ms-win-*) continue ;; esac
    [ -f "$OUT/bin/$dll" ] && continue
    ls /c/Windows/System32 | grep -qix "$dll" && continue
    echo "$(basename "$f") needs $dll, missing from the package"
    missing=1
  done
done
[ $missing = 0 ]
