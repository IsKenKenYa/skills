cmake_minimum_required(VERSION 3.4.1)
project(audio_suite_space_render)

set(CMAKE_CXX_STANDARD 14)

# 源文件
set(SOURCES
    assets/space_render_position.cpp
    assets/space_render_rotation.cpp
    assets/space_render_extension.cpp
)

# 可执行文件示例（固定摆位模式）
add_executable(space_render_position assets/space_render_position.cpp)

# 可执行文件示例（旋转模式）
add_executable(space_render_rotation assets/space_render_rotation.cpp)

# 可执行文件示例（扩展模式）
add_executable(space_render_extension assets/space_render_extension.cpp)

# 链接动态库
# 注意：OHOS SDK路径需要根据实际环境配置
target_link_libraries(space_render_position PUBLIC 
    libohaudio.so 
    libohaudiosuite.so
)

target_link_libraries(space_render_rotation PUBLIC 
    libohaudio.so 
    libohaudiosuite.so
)

target_link_libraries(space_render_extension PUBLIC 
    libohaudio.so 
    libohaudiosuite.so
)

# 添加头文件路径
# 注意：需要根据OHOS SDK的实际安装路径调整
# 示例路径，实际使用时需要替换为真实的SDK路径
include_directories(
    ${OHOS_SDK_PATH}/native/sysroot/usr/include
    ${OHOS_SDK_PATH}/native/sysroot/usr/include/ohaudiosuite
    ${OHOS_SDK_PATH}/native/sysroot/usr/include/ohaudio
)

# 编译选项
target_compile_options(space_render_position PRIVATE 
    -Wall 
    -Wextra 
    -Werror
)

target_compile_options(space_render_rotation PRIVATE 
    -Wall 
    -Wextra 
    -Werror
)

target_compile_options(space_render_extension PRIVATE 
    -Wall 
    -Wextra 
    -Werror
)

# API version检查（示例）
# 实际使用时需要在代码中通过OH_AudioSuiteEngine_IsNodeTypeSupported检查节点支持
message(STATUS "Audio Suite Space Render Example")
message(STATUS "Requirements:")
message(STATUS "  - API version >= 23")
message(STATUS "  - SystemCapability.Multimedia.Audio.SuiteEngine")
message(STATUS "  - Dynamic libraries: libohaudio.so, libohaudiosuite.so")
message(STATUS "")
message(STATUS "Coordinate System:")
message(STATUS "  - Left-hand coordinate system")
message(STATUS "  - X-axis: Left/Right [-5.0, 5.0] meters")
message(STATUS "  - Y-axis: Up/Down [-5.0, 5.0] meters")
message(STATUS "  - Z-axis: Front/Back [-5.0, 5.0] meters")
message(STATUS "")
message(STATUS "Work Modes:")
message(STATUS "  - Position Mode: Fixed positioning in 3D space")
message(STATUS "  - Rotation Mode: Dynamic rotation around center")
message(STATUS "  - Extension Mode: Expansion by radius and angle")