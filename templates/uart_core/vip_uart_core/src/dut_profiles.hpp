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
