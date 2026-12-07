// MIT License
//
// Copyright (c) 2024 Rovshan Rustamov
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

#ifndef VIP_UART_CORE_DUT_PROFILES_HPP
#define VIP_UART_CORE_DUT_PROFILES_HPP

#include <string_view>

namespace test {

struct DutProfile {
    std::string_view NAME;
    unsigned BAUD_ACC_W;
    unsigned OVERSAMPLE;
    unsigned RX_FIFO_DEPTH;
    unsigned TX_FIFO_DEPTH;
    bool HAS_RTS_CTS;
    bool RTS_ACTIVE_LOW;
    bool CTS_ACTIVE_LOW;
    unsigned RTS_DEASSERT_LEVEL;
    unsigned RTS_ASSERT_LEVEL;
    bool RTL_DBG;
};

namespace profiles {

inline constexpr DutProfile P0{
    .NAME = "P0",
    .BAUD_ACC_W = 32u,
    .OVERSAMPLE = 16u,
    .RX_FIFO_DEPTH = 16u,
    .TX_FIFO_DEPTH = 16u,
    .HAS_RTS_CTS = false,
    .RTS_ACTIVE_LOW = true,
    .CTS_ACTIVE_LOW = true,
    .RTS_DEASSERT_LEVEL = 14u,
    .RTS_ASSERT_LEVEL = 8u,
    .RTL_DBG = true,
};

inline constexpr DutProfile P1{
    .NAME = "P1",
    .BAUD_ACC_W = 32u,
    .OVERSAMPLE = 16u,
    .RX_FIFO_DEPTH = 16u,
    .TX_FIFO_DEPTH = 16u,
    .HAS_RTS_CTS = true,
    .RTS_ACTIVE_LOW = true,
    .CTS_ACTIVE_LOW = true,
    .RTS_DEASSERT_LEVEL = 14u,
    .RTS_ASSERT_LEVEL = 8u,
    .RTL_DBG = true,
};

} // namespace profiles

#ifndef VIP_DUT_PROFILE
#error "VIP_DUT_PROFILE must be selected by CMake"
#endif

inline constexpr auto& DUT = profiles::VIP_DUT_PROFILE;

} // namespace test

#endif // VIP_UART_CORE_DUT_PROFILES_HPP
