cmake_minimum_required(VERSION 3.20)

project(vip_uart_core VERSION 0.0.1)

# DUT profile selection
set(VIP_PROFILE P0)

# Regression performance configuration
set(REGRESSION_PROFILE_JOBS 4)
set(REGRESSION_COMPILE_JOBS 8)

# Standard VIP infrastructure
include(scripts/cmake/vip_project.cmake)

vip_project_setup()

# Project dependencies
add_subdirectory(ext/vip_common)
add_subdirectory(ext/vip_uart)

# Verification components
add_subdirectory(src/scoreboard)
add_subdirectory(src/agents)
add_subdirectory(src/cases)
