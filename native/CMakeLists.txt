cmake_minimum_required(VERSION 3.22)
project(auddio_tinyasr LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(NOT DEFINED TINYASR_DIR)
  set(TINYASR_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party/tinyasr")
endif()

if(NOT EXISTS "${TINYASR_DIR}/include/tinyasr.h")
  message(FATAL_ERROR "tinyasr not found at ${TINYASR_DIR}. Run scripts/fetch_tinyasr.sh first.")
endif()

if(NOT DEFINED TINYASR_STATIC_LIB OR NOT EXISTS "${TINYASR_STATIC_LIB}")
  message(FATAL_ERROR "TINYASR_STATIC_LIB must point to a built libtinyasr.a (got '${TINYASR_STATIC_LIB}').")
endif()

add_library(auddio_tinyasr SHARED
  "${CMAKE_CURRENT_SOURCE_DIR}/src/auddio_tinyasr_bridge.c"
)

target_include_directories(auddio_tinyasr PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/include"
  "${TINYASR_DIR}/include"
)

if(APPLE)
  # -force_load guarantees Rust #[no_mangle] tinyasr_* symbols are retained for
  # dart:ffi DynamicLibrary lookups even though C code only calls a subset.
  target_link_libraries(auddio_tinyasr PRIVATE
    "-Wl,-force_load,${TINYASR_STATIC_LIB}"
    "-framework Foundation"
  )
  set_target_properties(auddio_tinyasr PROPERTIES
    FRAMEWORK TRUE
    MACOSX_FRAMEWORK_IDENTIFIER app.audiio.tinyasr
    MACOSX_FRAMEWORK_BUNDLE_VERSION 1
    MACOSX_FRAMEWORK_SHORT_VERSION_STRING 1.0
    INSTALL_NAME_DIR "@rpath"
    BUILD_WITH_INSTALL_NAME_DIR ON
  )
elseif(ANDROID)
  target_link_libraries(auddio_tinyasr PRIVATE
    "-Wl,--whole-archive"
    "${TINYASR_STATIC_LIB}"
    "-Wl,--no-whole-archive"
    m
    dl
  )
elseif(UNIX)
  target_link_libraries(auddio_tinyasr PRIVATE
    "-Wl,--whole-archive"
    "${TINYASR_STATIC_LIB}"
    "-Wl,--no-whole-archive"
    m
    dl
    pthread
  )
endif()
