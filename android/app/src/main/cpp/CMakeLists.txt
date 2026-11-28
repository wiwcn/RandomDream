cmake_minimum_required(VERSION 3.10.2)
project(randomdream_inference)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# ---------------------------------------------------------------------------
# Native Stable Diffusion inference via Alibaba MNN.
#
# The MNN runtime libs (libMNN / libMNN_Express / libMNNOpenCV) are shipped as
# prebuilt .so files under src/main/jniLibs/<abi>/, so this CMake only needs to
# compile the JNI bridge, the SD pipeline and the CLIP BPE tokenizer, then link
# against those prebuilt libraries via IMPORTED targets.
# ---------------------------------------------------------------------------

add_library(randomdream_inference SHARED
        random_dream_jni.cpp
        mnn_adapter.cpp
        mnn/pipeline/pipeline.cpp
        mnn/pipeline/clip_tokenizer.cpp)

target_include_directories(randomdream_inference PRIVATE
        ${CMAKE_CURRENT_LIST_DIR}
        ${CMAKE_CURRENT_LIST_DIR}/mnn/include
        ${CMAKE_CURRENT_LIST_DIR}/mnn/cv
        ${CMAKE_CURRENT_LIST_DIR}/mnn/pipeline)

find_library(log-lib log)

# Prebuilt MNN runtime libraries. AGP packages IMPORTED shared libraries into
# the APK automatically, so they must live here and NOT also in src/main/jniLibs
# (that would produce a duplicate-file merge error).
set(MNN_PREBUILT_DIR ${CMAKE_CURRENT_LIST_DIR}/mnn/libs/${ANDROID_ABI})

add_library(mnn SHARED IMPORTED)
set_target_properties(mnn PROPERTIES IMPORTED_LOCATION ${MNN_PREBUILT_DIR}/libMNN.so)

add_library(mnn_express SHARED IMPORTED)
set_target_properties(mnn_express PROPERTIES IMPORTED_LOCATION ${MNN_PREBUILT_DIR}/libMNN_Express.so)

add_library(mnn_opencv SHARED IMPORTED)
set_target_properties(mnn_opencv PROPERTIES IMPORTED_LOCATION ${MNN_PREBUILT_DIR}/libMNNOpenCV.so)

# NOTE: libc++_shared.so is NOT linked here. The MNN 2.9.0 libs were built with
# clang 14 (NDK r25) and require the TLS symbol __emutls_get_address, which the
# NDK-r21 libc++ that CMake/AGP would otherwise package does NOT export. That
# mismatch caused dlopen("libMNN_Express.so") to fail on real devices. MNN's
# matching libc++_shared.so is shipped via src/main/jniLibs/<abi>/ and forced
# into the APK with packagingOptions.pickFirsts (see build.gradle). Do NOT add
# an IMPORTED libc++ target here — AGP silently prefers its own NDK copy.

target_compile_definitions(randomdream_inference PRIVATE RANDOMDREAM_ENABLE_MNN)

target_link_libraries(randomdream_inference
        mnn
        mnn_express
        mnn_opencv
        ${log-lib})
