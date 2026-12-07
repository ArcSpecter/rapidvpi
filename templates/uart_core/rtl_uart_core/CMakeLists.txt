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

cmake_minimum_required(VERSION 3.10)

project(rtl_uart_core VERSION 0.0.1 LANGUAGES NONE)

set(RTL_PRODUCT_TOP_MODULE "uart_core")
set(RTL_TOP_MODULE "dut_wrapper")
set(VIP_DESIGN_NAME "vip_uart_core")

set(SRC_DIR "${CMAKE_CURRENT_SOURCE_DIR}/src")
set(EXT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/ext")
set(SIM_WRAPPER_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/dut_wrapper.sv")

include(scripts/cmake/rtl_sources.cmake)
include(scripts/cmake/rtl_profiles.cmake)
include(scripts/cmake/rtl_dependency_helpers.cmake)
include(scripts/cmake/rtl_profile_helpers.cmake)

# --- DUT profile selection ---
set(RTL_PROFILE P0)

# Regression performance
set(REGRESSION_PROFILE_JOBS 2)
set(REGRESSION_COMPILE_JOBS 4)
set(REGRESSION_TIMEOUT_SEC 600)

# Regression profile selection
set(REGRESSION_PROFILES ALL)
include(scripts/cmake/sim_regression.cmake)
rtl_select_profile("${RTL_PROFILE}")

include(scripts/cmake/sim_questa.cmake)
rtl_questa_prepare()

# Import external RTL dependencies here in compilation order when required.

rtl_questa_add_targets()

include(scripts/cmake/rtl_dev_targets.cmake)

# Verilator performance configuration
set(VERILATOR_THREADS 1)
set(VERILATOR_JOBS 0)

include(scripts/cmake/sim_verilator.cmake)

rtl_add_regression_targets()
