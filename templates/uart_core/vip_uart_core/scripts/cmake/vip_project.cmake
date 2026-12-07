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
