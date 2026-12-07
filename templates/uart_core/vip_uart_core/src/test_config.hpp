#ifndef VIP_UART_CORE_TEST_CONFIG_HPP
#define VIP_UART_CORE_TEST_CONFIG_HPP

#include "dut_profiles.hpp"

#include <cstdint>
#include <limits>
#include <string>

namespace test {

// --- Verification environment settings ---
// Adjust these settings for the desired operating conditions.
static constexpr std::uint64_t CLK_HZ = 100'000'000ull;
static constexpr std::uint32_t BASIC_BAUD_RATE = 921'600u;
static constexpr std::uint32_t SLOW_BAUD_RATE = 460'800u;
static constexpr unsigned HANDSHAKE_TIMEOUT_CYCLES = 1024u;

// --- Verification environment identifiers ---
// Logical names used by the VIP agents.
inline std::string uart_rx_port_name = "uart_rx";
inline std::string uart_tx_port_name = "uart_tx";

// --- Derived constants and compile-time validation ---
// Calculated from the environment settings and the selected DUT profile.
static_assert(CLK_HZ > 0u, "UART clock frequency must be positive");
static constexpr double CLK_PERIOD_NS = 1.0e9 / static_cast<double>(CLK_HZ);

static constexpr std::uint32_t BAUD_INC_DISABLED = 0u;
static_assert(DUT.BAUD_ACC_W > 0u && DUT.BAUD_ACC_W <= std::numeric_limits<std::uint32_t>::digits,
              "UART baud accumulator width must be between 1 and 32 bits");
static constexpr std::uint64_t BAUD_INC_SCALE = std::uint64_t{1} << DUT.BAUD_ACC_W;
static_assert(SLOW_BAUD_RATE > 0u && SLOW_BAUD_RATE <= BASIC_BAUD_RATE,
              "UART baud rates must satisfy 0 < SLOW_BAUD_RATE <= BASIC_BAUD_RATE");
static_assert(DUT.OVERSAMPLE > 0u, "UART oversampling ratio must be positive");
// Bound the rounded numerator for both rates used by the testcase helpers.
static_assert(DUT.OVERSAMPLE <=
                  (std::numeric_limits<std::uint64_t>::max() - CLK_HZ / 2u) /
                      BAUD_INC_SCALE / BASIC_BAUD_RATE,
              "Rounded UART baud increment numerator must fit in 64 bits");
static constexpr std::uint64_t BASIC_BAUD_INC_ROUNDED =
    (BASIC_BAUD_RATE * BAUD_INC_SCALE * DUT.OVERSAMPLE + CLK_HZ / 2u) / CLK_HZ;
static_assert(BASIC_BAUD_INC_ROUNDED < BAUD_INC_SCALE,
              "UART baud increment must fit the configured accumulator width");
static_assert((SLOW_BAUD_RATE * BAUD_INC_SCALE * DUT.OVERSAMPLE + CLK_HZ / 2u) / CLK_HZ
                  > BAUD_INC_DISABLED,
              "Slow UART baud increment must be nonzero");
static constexpr std::uint32_t BASIC_BAUD_INC =
    static_cast<std::uint32_t>(BASIC_BAUD_INC_ROUNDED);

// Serial peer timing uses the requested baud rounded to whole clock cycles.
static constexpr unsigned BASIC_UART_BIT_CLKS =
    static_cast<unsigned>((CLK_HZ + (BASIC_BAUD_RATE / 2u)) / BASIC_BAUD_RATE);
static constexpr unsigned BASIC_UART_SAMPLE_CLK_INDEX = BASIC_UART_BIT_CLKS / 2u;
static constexpr unsigned TX_IDLE_TIMEOUT_CYCLES = BASIC_UART_BIT_CLKS * 16u;

} // namespace test

#endif // VIP_UART_CORE_TEST_CONFIG_HPP
