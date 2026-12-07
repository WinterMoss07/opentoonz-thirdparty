# Superbuild of the OpenToonz image libraries: static, Release, /MD, AVX2,
# installed into CMAKE_INSTALL_PREFIX (include/, lib/, lib/cmake/).
# Archives are extracted by the workflow into ${SRC}/<name>.
cmake_minimum_required(VERSION 3.24)
project(opentoonz_thirdparty_libs C CXX)

include(ExternalProject)

set(SRC "" CACHE PATH "Extracted sources")
set(P ${CMAKE_INSTALL_PREFIX})

# Same instruction set and runtime as OpenToonz (OT_SIMD=AVX2). No /GL:
# whole-program objects only link with the exact compiler that made them.
set(FLAGS "/O2 /Ob2 /Oi /Gy /arch:AVX2 /DNDEBUG")

set(COMMON
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_INSTALL_PREFIX=${P}
    -DCMAKE_PREFIX_PATH=${P}
    -DCMAKE_POLICY_DEFAULT_CMP0091=NEW
    -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON
    -DBUILD_SHARED_LIBS=OFF
    -DCMAKE_C_FLAGS_RELEASE=${FLAGS}
    -DCMAKE_CXX_FLAGS_RELEASE=${FLAGS}
    -DCMAKE_ASM_NASM_COMPILER=${CMAKE_ASM_NASM_COMPILER}
  )

# zlib-ng in zlib-compatible mode: drop-in zlib with SIMD (runtime dispatch)
ExternalProject_Add(zlib
    SOURCE_DIR ${SRC}/zlib-ng
    CMAKE_ARGS ${COMMON}
        -DZLIB_COMPAT=ON
        -DZLIB_ENABLE_TESTS=OFF
        -DZLIBNG_ENABLE_TESTS=OFF
        -DWITH_GTEST=OFF
        -DWITH_NATIVE_INSTRUCTIONS=OFF
        -DWITH_RUNTIME_CPU_DETECTION=ON
  )

ExternalProject_Add(libdeflate
    SOURCE_DIR ${SRC}/libdeflate
    CMAKE_ARGS ${COMMON}
        -DLIBDEFLATE_BUILD_SHARED_LIB=OFF
        -DLIBDEFLATE_BUILD_STATIC_LIB=ON
        -DLIBDEFLATE_BUILD_GZIP=OFF
  )

ExternalProject_Add(zstd
    SOURCE_DIR ${SRC}/zstd
    CMAKE_ARGS ${COMMON}
        -DZSTD_BUILD_SHARED=OFF
        -DZSTD_BUILD_STATIC=ON
        -DZSTD_BUILD_PROGRAMS=OFF
        -DZSTD_BUILD_TESTS=OFF
        -DZSTD_MULTITHREAD_SUPPORT=ON
        -DZSTD_LEGACY_SUPPORT=OFF
  )

ExternalProject_Add(jpeg
    SOURCE_DIR ${SRC}/libjpeg-turbo
    CMAKE_ARGS ${COMMON}
        -DENABLE_SHARED=OFF
        -DENABLE_STATIC=ON
        -DWITH_TURBOJPEG=OFF
        -DWITH_TOOLS=OFF
        -DWITH_TESTS=OFF
        -DWITH_SIMD=ON
        -DREQUIRE_SIMD=ON
  )

ExternalProject_Add(png
    SOURCE_DIR ${SRC}/libpng
    DEPENDS zlib
    CMAKE_ARGS ${COMMON}
        -DPNG_SHARED=OFF
        -DPNG_STATIC=ON
        -DPNG_TESTS=OFF
        -DPNG_TOOLS=OFF
        -DPNG_FRAMEWORK=OFF
        -DPNG_HARDWARE_OPTIMIZATIONS=ON
  )

ExternalProject_Add(tiff
    SOURCE_DIR ${SRC}/libtiff
    DEPENDS zlib libdeflate zstd jpeg
    CMAKE_ARGS ${COMMON}
        -Dtiff-tools=OFF
        -Dtiff-tests=OFF
        -Dtiff-contrib=OFF
        -Dtiff-docs=OFF
        -Dcxx=OFF
        -Dzlib=ON
        -Dlibdeflate=ON
        -Dzstd=ON
        -Djpeg=ON
        -Dold-jpeg=OFF
        -Djpeg12=OFF
        -Dpixarlog=ON
        -Dlzma=OFF
        -Dwebp=OFF
        -Djbig=OFF
        -Dlerc=OFF
  )

# tinyexr v3: pure C11 library, built with our own list of its sources (its
# CMakeLists only builds the v1 test). Vendored zstd and libdeflate copies are
# used as they come, since its sources include them by relative path.
ExternalProject_Add(tinyexr
    SOURCE_DIR ${SRC}/tinyexr
    DOWNLOAD_COMMAND ""
    PATCH_COMMAND ${CMAKE_COMMAND} -E copy
        ${CMAKE_CURRENT_SOURCE_DIR}/tinyexr/CMakeLists.txt <SOURCE_DIR>/CMakeLists.txt
    CMAKE_ARGS ${COMMON}
  )
