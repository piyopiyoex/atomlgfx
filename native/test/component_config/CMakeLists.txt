# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0
cmake_minimum_required(VERSION 3.16)
project(atomlgfx_component_config LANGUAGES C CXX)

# ESP-IDF's registration API is stubbed. Configure only: no ESP32 compilation.
# Including the actual component CMakeLists checks all source and include paths,
# the generated config header and the Japanese font source after relocation.
function(idf_component_register)
    cmake_parse_arguments(IDF "WHOLE_ARCHIVE" "" "SRCS;PRIV_INCLUDE_DIRS;REQUIRES;PRIV_REQUIRES" ${ARGN})
    if(NOT IDF_WHOLE_ARCHIVE)
        message(FATAL_ERROR "NIF registration requires WHOLE_ARCHIVE")
    endif()
    set(sources)
    foreach(source IN LISTS IDF_SRCS)
        if(NOT EXISTS "${CMAKE_CURRENT_LIST_DIR}/${source}")
            message(FATAL_ERROR "Missing component source: ${source}")
        endif()
        list(APPEND sources "${CMAKE_CURRENT_LIST_DIR}/${source}")
    endforeach()
    add_library(atomlgfx_probe STATIC ${sources})
    foreach(dir IN LISTS IDF_PRIV_INCLUDE_DIRS)
        get_filename_component(abs "${dir}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_LIST_DIR}")
        if(NOT IS_DIRECTORY "${abs}")
            message(FATAL_ERROR "Missing include directory: ${abs}")
        endif()
        target_include_directories(atomlgfx_probe PRIVATE "${abs}")
    endforeach()
    set(COMPONENT_LIB atomlgfx_probe PARENT_SCOPE)
endfunction()

include("${CMAKE_CURRENT_LIST_DIR}/../../CMakeLists.txt")
if(NOT EXISTS "${CMAKE_CURRENT_BINARY_DIR}/generated/atom_lgfx/lgfx_port_config.h")
    message(FATAL_ERROR "Missing generated configuration header")
endif()
