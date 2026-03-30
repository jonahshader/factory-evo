cmake_minimum_required(VERSION 3.18)
project(prog CUDA CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CUDA_STANDARD 20)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

# Export compile commands for IDE integration
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Disable CUDA response files so clangd can parse include paths
set(CMAKE_CUDA_USE_RESPONSE_FILE_FOR_INCLUDES 0)

# Copy compile_commands.json to project root for LSP/clangd
if(CMAKE_EXPORT_COMPILE_COMMANDS)
  add_custom_target(
    copy-compile-commands ALL
    ${CMAKE_COMMAND} -E copy_if_different
      ${CMAKE_BINARY_DIR}/compile_commands.json
      ${CMAKE_SOURCE_DIR}/compile_commands.json
    DEPENDS ${CMAKE_BINARY_DIR}/compile_commands.json
  )
endif()

# Generate .clangd configuration for CUDA support
find_package(CUDAToolkit REQUIRED)
# Get CUDA path - CUDAToolkit_BIN_DIR is something like /usr/local/cuda-13.0/bin
get_filename_component(CUDA_ROOT_DIR "${CUDAToolkit_BIN_DIR}" DIRECTORY)
# Normalize path separators for cross-platform compatibility
file(TO_CMAKE_PATH "${CUDA_ROOT_DIR}" CUDA_ROOT_DIR)
# Get CUDA architecture from CUDA_ARCHITECTURES or default
if(CMAKE_CUDA_ARCHITECTURES)
  list(GET CMAKE_CUDA_ARCHITECTURES 0 CUDA_ARCH)
  set(CLANGD_CUDA_ARCH "sm_${CUDA_ARCH}")
else()
  set(CLANGD_CUDA_ARCH "sm_75")
endif()
# Write .clangd configuration
file(WRITE "${CMAKE_SOURCE_DIR}/.clangd"
"CompileFlags:
  Remove:
    # Remove CUDA-specific flags that clangd doesn't understand
    - --extended-lambda
    - --expt-relaxed-constexpr
    - --generate-code=*
    - -forward-unknown-to-host-compiler
    - -rdc=true
    - -x
    - cu
  Add:
    # Treat .cu files as C++ with CUDA support
    - -xc++
    - --cuda-path=${CUDA_ROOT_DIR}
    - --cuda-gpu-arch=${CLANGD_CUDA_ARCH}
    - -I${CUDA_ROOT_DIR}/include
"
)

# Add CUDA extended lambda support and relaxed constexpr
set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} --extended-lambda --expt-relaxed-constexpr")

# Add clang-format target for code formatting
find_program(CLANG_FORMAT clang-format)
if(CLANG_FORMAT)
  file(GLOB_RECURSE ALL_SOURCE_FILES
    ${CMAKE_SOURCE_DIR}/src/*.cpp
    ${CMAKE_SOURCE_DIR}/src/*.h
    ${CMAKE_SOURCE_DIR}/src/*.cu
    ${CMAKE_SOURCE_DIR}/src/*.cuh
  )
  add_custom_target(format
    COMMAND ${CLANG_FORMAT} -i ${ALL_SOURCE_FILES}
    COMMENT "Running clang-format on all source files"
  )
endif()

# Include FetchContent for downloading dependencies
include(FetchContent)

# SDL3
FetchContent_Declare(
  SDL3
  GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
  GIT_TAG release-3.2.28
)
FetchContent_MakeAvailable(SDL3)

# GLAD
FetchContent_Declare(
  glad
  GIT_REPOSITORY https://github.com/jonahshader/glad_opengl46.git
  GIT_TAG main
)
FetchContent_MakeAvailable(glad)

# GLM
FetchContent_Declare(
  glm
  GIT_REPOSITORY https://github.com/g-truc/glm.git
  GIT_TAG 1.0.2
)
FetchContent_MakeAvailable(glm)

# Eigen (header-only library)
FetchContent_Declare(
  eigen
  GIT_REPOSITORY https://gitlab.com/libeigen/eigen.git
  GIT_TAG 5.0.1
)
FetchContent_MakeAvailable(eigen)

# Artery Font (header-only library)
FetchContent_Declare(
  artery_font
  GIT_REPOSITORY https://github.com/Chlumsky/artery-font-format.git
  GIT_TAG v1.1
)
set(ARTERY_FONT_BUILD_STANDALONE OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(artery_font)
# Create interface library for artery-font headers
add_library(artery_font_headers INTERFACE)
target_include_directories(artery_font_headers INTERFACE ${artery_font_SOURCE_DIR}/artery-font)

# lodepng
FetchContent_Declare(
  lodepng
  GIT_REPOSITORY https://github.com/lvandeve/lodepng.git
  GIT_TAG master
)
FetchContent_MakeAvailable(lodepng)

# Random123 (header-only library)
FetchContent_Declare(
  random123
  GIT_REPOSITORY https://github.com/DEShawResearch/random123.git
  GIT_TAG v1.14.0
)
FetchContent_MakeAvailable(random123)
# Create interface library for random123 headers
add_library(random123_headers INTERFACE)
target_include_directories(random123_headers INTERFACE ${random123_SOURCE_DIR}/include)

# # GoogleTest
# FetchContent_Declare(
#   googletest
#   GIT_REPOSITORY https://github.com/google/googletest.git
#   GIT_TAG v1.14.0
# )
# # For Windows: Prevent overriding the parent project's compiler/linker settings
# set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
# FetchContent_MakeAvailable(googletest)

# Thread pool library (header-only)
FetchContent_Declare(
  thread-pool
  GIT_REPOSITORY https://github.com/DeveloperPaul123/thread-pool.git
  GIT_TAG 0.7.0
)
set(TP_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(TP_BUILD_BENCHMARKS OFF CACHE BOOL "" FORCE)
set(TP_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(thread-pool)

# Create executable
add_executable(prog
  src/main.cu
  ${lodepng_SOURCE_DIR}/lodepng.cpp
  src/graphics/renderers/base_renderer.h
  src/graphics/renderers/circle.cu
  src/graphics/renderers/circle.cuh
  src/graphics/renderers/font.cpp
  src/graphics/renderers/font.h
  src/graphics/renderers/line.cu
  src/graphics/renderers/line.cuh
  src/graphics/renderers/rect.cu
  src/graphics/renderers/rect.cuh
  src/graphics/renderers/simple_rect.cu
  src/graphics/renderers/simple_rect.cuh
  src/graphics/renderers/mesh3d.cu
  src/graphics/renderers/mesh3d.cuh
  src/graphics/viewports/extend.cpp
  src/graphics/viewports/extend.h
  src/graphics/viewports/perspective.cpp
  src/graphics/viewports/perspective.h
  src/graphics/shader.cpp
  src/graphics/shader.h
  src/screens/default.cu
  src/screens/default.cuh
  src/screens/demo.cu
  src/screens/demo.cuh
  src/screens/demo3d.cu
  src/screens/demo3d.cuh
  src/screens/screen.h
  src/systems/game.cu
  src/systems/game.cuh
  src/systems/resources.cuh
  src/systems/screen_context.cuh
)

# Set CUDA properties
set_target_properties(prog PROPERTIES
  CUDA_SEPARABLE_COMPILATION ON
)

# Link libraries
target_link_libraries(prog PRIVATE
  SDL3::SDL3
  glad
  glm::glm
  Eigen3::Eigen
  artery_font_headers
  dp::thread-pool
  curand
  cublas
  cublasLt
  random123_headers
)

# Include headers
target_include_directories(prog PRIVATE
  ${CMAKE_CURRENT_SOURCE_DIR}/src
  ${glad_SOURCE_DIR}/include
  ${lodepng_SOURCE_DIR}
)

# # Add test executable
# add_executable(matrix_tests
#   tests/eigen_cublas_test.cu
#   src/systems/eigen_impl.cpp
# )

# # Set CUDA properties for tests
# set_target_properties(matrix_tests PROPERTIES
#   CUDA_SEPARABLE_COMPILATION ON
# )

# # Set source file properties to compile eigen_impl.cpp as C++, not CUDA
# set_source_files_properties(src/systems/eigen_impl.cpp PROPERTIES
#   LANGUAGE CXX
# )

# # Link test libraries
# target_link_libraries(matrix_tests PRIVATE
#   eigen
#   curand
#   cublas
#   cublasLt
#   GTest::gtest_main
#   GTest::gtest
# )

# target_include_directories(matrix_tests PRIVATE
#   ${CMAKE_CURRENT_SOURCE_DIR}/src
#   ${CMAKE_CURRENT_SOURCE_DIR}/tests
# )

# # Enable testing
# enable_testing()
# add_test(NAME MatrixTests COMMAND matrix_tests)


# Platform-specific configurations
if(WIN32)
  target_link_libraries(prog PRIVATE SDL3::SDL3-shared)
  if(MSVC)
    # Add win_subsystem:windows to remove console window
    set_target_properties(prog PROPERTIES
      LINK_FLAGS "/SUBSYSTEM:WINDOWS"
      LINK_FLAGS_DEBUG "/SUBSYSTEM:CONSOLE"
      LINK_FLAGS_RELWITHDEBINFO "/SUBSYSTEM:CONSOLE"
    )

    # Use the MultiThreaded DLL runtime library for both Debug and Release
    set_property(TARGET ${PROJECT_NAME} PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")
  endif()

  # Copy SDL3 DLL to output directory on Windows
  add_custom_command(TARGET prog POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    $<TARGET_FILE:SDL3::SDL3-shared>
    $<TARGET_FILE_DIR:prog>
  )
endif()
