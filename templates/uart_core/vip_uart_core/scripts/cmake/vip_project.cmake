# MIT License
#
# Copyright (c) 2024 Rovshan Rustamov
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

include_guard(GLOBAL)

include("${CMAKE_CURRENT_LIST_DIR}/vip_profiles.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/vip_vpi.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/vip_regression.cmake")

# Use the caller's directory scope so later subdirectories inherit these settings.
macro(vip_project_setup)
    cmake_parse_arguments(_vip_setup "" "" "FORWARD_CACHE" ${ARGN})

    set(CMAKE_CXX_STANDARD 23)
    set(CMAKE_CXX_STANDARD_REQUIRED ON)

    vip_resolve_profile()
    add_compile_definitions(VIP_DUT_PROFILE=${VIP_PROFILE})

    list(APPEND CMAKE_PREFIX_PATH "/usr/local/lib/cmake/rapidvpi")
    list(REMOVE_DUPLICATES CMAKE_PREFIX_PATH)
    find_package(rapidvpi REQUIRED)
    find_library(ZSTD_LIB zstd REQUIRED)

    add_library(${PROJECT_NAME} SHARED src/test.cpp src/init.cpp)
    target_include_directories(${PROJECT_NAME} PRIVATE
            /usr/local/include/rapidvpi/core
            /usr/local/include/rapidvpi/scheduler
            /usr/local/include/rapidvpi/testbase
            /usr/local/include/rapidvpi/testmanager
            src
            ext)
    target_link_libraries(${PROJECT_NAME} PRIVATE rapidvpi::rapidvpi.vpi)
    vip_configure_vpi(${PROJECT_NAME})
    target_link_libraries(${PROJECT_NAME} PRIVATE ${ZSTD_LIB})

    vip_add_regression(
            TARGET ${PROJECT_NAME}
            PROFILE_HEADER "${VIP_PROFILE_HEADER}"
            FORWARD_CACHE rapidvpi_DIR ZSTD_LIB VERILATOR_EXECUTABLE ${_vip_setup_FORWARD_CACHE}
            EXISTING_ARGS "-Dvpi_include_dir:PATH=${VIP_EXISTING_VPI_INCLUDE_DIR}")
endmacro()
