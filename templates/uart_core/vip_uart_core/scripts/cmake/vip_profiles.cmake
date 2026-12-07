include_guard(GLOBAL)

function(vip_resolve_profile)
    set(profile_header "${PROJECT_SOURCE_DIR}/src/dut_profiles.hpp")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${profile_header}")

    set(profile "${VIP_PROFILE}")
    if (DEFINED VIP_PROFILE_OVERRIDE)
        set(VIP_PROFILE_OVERRIDE "${VIP_PROFILE_OVERRIDE}" CACHE STRING
                "Override the project DUT profile for this build tree")
        mark_as_advanced(VIP_PROFILE_OVERRIDE)
        set(profile "${VIP_PROFILE_OVERRIDE}")
    endif ()
    if (NOT profile MATCHES "^[A-Za-z_][A-Za-z_0-9]*$" OR profile STREQUAL "ALL")
        message(FATAL_ERROR "Invalid DUT profile name '${profile}'.")
    endif ()

    # The header resolves VIP_DUT_PROFILE in C++. Validate that same selection
    # at configure time. Regression enumeration uses the existing Python parser.
    file(SHA256 "${profile_header}" header_digest)
    set(profile_check "${profile}:${header_digest}")
    if (NOT "${VIP_VALIDATED_PROFILE}" STREQUAL "${profile_check}")
        include(CheckCXXSourceCompiles)
        set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
        set(CMAKE_REQUIRED_DEFINITIONS "-DVIP_DUT_PROFILE=${profile}")
        set(CMAKE_REQUIRED_INCLUDES "${PROJECT_SOURCE_DIR}/src")
        set(CMAKE_REQUIRED_QUIET TRUE)
        check_cxx_source_compiles("#include \"dut_profiles.hpp\"" _vip_profile_compiles)
        if (NOT _vip_profile_compiles)
            unset(_vip_profile_compiles CACHE)
            message(FATAL_ERROR
                    "Could not compile DUT profile '${profile}' from '${profile_header}'. "
                    "Check the selected profile and the CMake configure log.")
        endif ()
        unset(_vip_profile_compiles CACHE)
        set(VIP_VALIDATED_PROFILE "${profile_check}" CACHE INTERNAL "Last validated DUT profile")
    endif ()

    set(VIP_PROFILE "${profile}" PARENT_SCOPE)
    set(VIP_PROFILE_HEADER "${profile_header}" PARENT_SCOPE)
endfunction()
