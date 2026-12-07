# Replaces tinyexr's own CMakeLists (v1 test only): builds the v3 C library.
cmake_minimum_required(VERSION 3.24)
project(tinyexr3 C)

file(GLOB EXR_SRC ${CMAKE_CURRENT_SOURCE_DIR}/src/*.c)
# No HTJ2K (exr_jph*): its code calls GCC builtins MSVC does not have, and
# tinyexr's HTJ2K is not compatible with OpenEXR's anyway
list(FILTER EXR_SRC EXCLUDE REGEX
    "(_neon|exr_freestanding|exr_gpu_cuda|exr_vk_vulkan|exr_jph[a-z_]*)\\.c$")
file(GLOB_RECURSE DEFLATE_SRC ${CMAKE_CURRENT_SOURCE_DIR}/deps/libdeflate/lib/*.c)
list(FILTER DEFLATE_SRC EXCLUDE REGEX "/(arm|riscv)/")

add_library(tinyexr3 STATIC ${EXR_SRC} ${DEFLATE_SRC}
    ${CMAKE_CURRENT_SOURCE_DIR}/deps/zstd/tinyexr_zstd.c)
set_property(TARGET tinyexr3 PROPERTY C_STANDARD 11)
set_property(TARGET tinyexr3 PROPERTY C_STANDARD_REQUIRED ON)
target_include_directories(tinyexr3
    PUBLIC  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
            $<INSTALL_INTERFACE:include>
    PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src
            ${CMAKE_CURRENT_SOURCE_DIR}/deps/zstd
            ${CMAKE_CURRENT_SOURCE_DIR}/deps/libdeflate)
target_compile_definitions(tinyexr3 PRIVATE EXR_NO_JPH _CRT_SECURE_NO_WARNINGS)

install(TARGETS tinyexr3 ARCHIVE DESTINATION lib)
install(FILES ${CMAKE_CURRENT_SOURCE_DIR}/include/exr.h DESTINATION include)
