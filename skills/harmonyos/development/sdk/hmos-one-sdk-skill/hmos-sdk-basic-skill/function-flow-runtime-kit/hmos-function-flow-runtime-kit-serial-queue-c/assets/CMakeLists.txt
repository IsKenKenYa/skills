cmake_minimum_required(VERSION 3.16)
project(ffrt_c_api_examples C)

set(CMAKE_C_STANDARD 11)

find_library(ffrt_lib libffrt.z.so)

add_executable(ffrt_task_management_example ffrt_task_management_example.c)
target_link_libraries(ffrt_task_management_example ${ffrt_lib})

add_executable(ffrt_queue_example ffrt_queue_example.c)
target_link_libraries(ffrt_queue_example ${ffrt_lib})

add_executable(ffrt_sync_primitives_example ffrt_sync_primitives_example.c)
target_link_libraries(ffrt_sync_primitives_example ${ffrt_lib})

add_executable(ffrt_timer_loop_example ffrt_timer_loop_example.c)
target_link_libraries(ffrt_timer_loop_example ${ffrt_lib})

add_executable(ffrt_fiber_example ffrt_fiber_example.c)
target_link_libraries(ffrt_fiber_example ${ffrt_lib})
