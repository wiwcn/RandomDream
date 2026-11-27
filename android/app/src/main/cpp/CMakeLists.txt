cmake_minimum_required(VERSION 3.10.2)
project(randomdream_inference)

set(CMAKE_CXX_STANDARD 17)

# Optional backends. The default build has no external SDK dependency and still
# compiles a working JNI bridge that reports "model not available".
option(RD_ENABLE_MNN "Enable Alibaba MNN backend" OFF)
option(RD_ENABLE_QNN "Enable Qualcomm QNN backend" OFF)
option(RD_ENABLE_SDCPP "Link an external stable-diffusion.cpp pipeline" OFF)

add_library(randomdream_inference SHARED
        random_dream_jni.cpp
        mnn_adapter.cpp)

find_library(log-lib log)
target_link_libraries(randomdream_inference ${log-lib})

if (RD_ENABLE_MNN)
    target_compile_definitions(randomdream_inference PRIVATE RANDOMDREAM_ENABLE_MNN)
    if (DEFINED ENV{MNN_ROOT})
        target_include_directories(randomdream_inference PRIVATE $ENV{MNN_ROOT}/include)
        target_link_directories(randomdream_inference PRIVATE $ENV{MNN_ROOT}/lib/${ANDROID_ABI})
        target_link_libraries(randomdream_inference MNN)
    endif ()
endif ()

if (RD_ENABLE_QNN)
    target_compile_definitions(randomdream_inference PRIVATE RANDOMDREAM_ENABLE_QNN)
endif ()

if (RD_ENABLE_SDCPP)
    target_compile_definitions(randomdream_inference PRIVATE RANDOMDREAM_ENABLE_SDCPP)
    if (DEFINED ENV{SDCPP_ROOT})
        target_include_directories(randomdream_inference PRIVATE $ENV{SDCPP_ROOT}/include)
        target_link_directories(randomdream_inference PRIVATE $ENV{SDCPP_ROOT}/lib/${ANDROID_ABI})
        target_link_libraries(randomdream_inference stable-diffusion)
    endif ()
endif ()
