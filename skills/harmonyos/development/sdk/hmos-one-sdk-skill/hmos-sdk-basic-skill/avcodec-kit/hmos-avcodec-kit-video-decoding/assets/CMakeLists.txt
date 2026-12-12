# CMakeLists.txt for Video Decoder Examples
# 
# This CMake configuration demonstrates how to build video decoder examples
# with proper dependencies and library linking

cmake_minimum_required(VERSION 3.10)
project(video_decoder_examples)

# Set C++ standard
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Include directories
include_directories(
    ${CMAKE_CURRENT_SOURCE_DIR}
    # Add HarmonyOS SDK include paths
    # ${HARMONYOS_SDK_PATH}/native/sysroot/usr/include
)

# Library directories
link_directories(
    # Add HarmonyOS SDK library paths
    # ${HARMONYOS_SDK_PATH}/native/sysroot/usr/lib
)

# Video Decoder Surface Mode Example
add_executable(video_decoder_surface
    video_decoder_surface.cpp
)

target_link_libraries(video_decoder_surface
    libnative_media_codecbase.so     # Base codec library
    libnative_media_core.so          # Core media library
    libnative_media_vdec.so          # Video decoder library
    libnative_window.so              # Native window library (Surface mode)
    pthread                          # POSIX threads
)

# Video Decoder Buffer Mode Example
add_executable(video_decoder_buffer
    video_decoder_buffer.cpp
)

target_link_libraries(video_decoder_buffer
    libnative_media_codecbase.so     # Base codec library
    libnative_media_core.so          # Core media library
    libnative_media_vdec.so          # Video decoder library
    pthread                          # POSIX threads
)

# DRM Decryption Configuration Example (optional)
option(ENABLE_DRM "Enable DRM decryption support" OFF)

if(ENABLE_DRM)
    add_executable(drm_decryption_config
        drm_decryption_config.cpp
    )
    
    target_link_libraries(drm_decryption_config
        libnative_media_codecbase.so
        libnative_media_core.so
        libnative_media_vdec.so
        libnative_drm.so              # DRM library
        pthread
    )
endif()

# Compiler flags
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(video_decoder_surface PRIVATE
        -Wall
        -Wextra
        -O2
        -fPIC
    )
    
    target_compile_options(video_decoder_buffer PRIVATE
        -Wall
        -Wextra
        -O2
        -fPIC
    )
    
    if(ENABLE_DRM)
        target_compile_options(drm_decryption_config PRIVATE
            -Wall
            -Wextra
            -O2
            -fPIC
        )
    endif()
endif()

# Installation rules
install(TARGETS video_decoder_surface video_decoder_buffer
    RUNTIME DESTINATION bin
)

if(ENABLE_DRM)
    install(TARGETS drm_decryption_config
        RUNTIME DESTINATION bin
    )
endif()

install(FILES codec_buffer_queue.h
    DESTINATION include
)

# Print build info
message(STATUS "Video Decoder Examples Configuration:")
message(STATUS "  C++ Standard: ${CMAKE_CXX_STANDARD}")
message(STATUS "  DRM Support: ${ENABLE_DRM}")
message(STATUS "  Surface Mode Example: video_decoder_surface")
message(STATUS "  Buffer Mode Example: video_decoder_buffer")