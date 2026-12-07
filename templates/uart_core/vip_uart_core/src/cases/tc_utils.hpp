#ifndef VIP_UART_CORE_CASES_TC_UTILS_HPP
#define VIP_UART_CORE_CASES_TC_UTILS_HPP

#include <cstddef>
#include <cstdint>
#include <string>

#include <rapidvpi/testbase/testbase.hpp>

#include "agents/uart_core_intf/intf_types.hpp"
#include "test_config.hpp"
#include "vip_uart/common/uart_params.hpp"
#include "vip_uart/common/uart_types.hpp"

namespace test {

class Test;

[[nodiscard]] vip::uart::UartParams make_uart_params();
std::uint32_t tc_calc_baud_inc(std::uint64_t baud_rate);
vip::uart::UartParams tc_uart_params_for(std::uint32_t baud_rate,
                                         unsigned data_bits = 8u,
                                         unsigned stop_bits = 1u,
                                         vip::uart::UartParity parity = vip::uart::UartParity::NONE);
UartCoreConfig tc_make_uart_config(std::uint32_t baud_rate = BASIC_BAUD_RATE,
                                   unsigned parity_mode = UART_PARITY_NONE,
                                   unsigned stop_bits = UART_STOP_1,
                                   unsigned data_bits = UART_DATA_8,
                                   bool enable = true,
                                   bool rx_enable = true,
                                   bool tx_enable = true,
                                   bool hw_flow_enable = false);

TestBase::RunUserTask tc_local_reset(Test& test);
TestBase::RunUserTask tc_apply_basic_config(Test& test);
TestBase::RunUserTask tc_apply_uart_config(Test& test,
                                           const UartCoreConfig& cfg,
                                           const vip::uart::UartParams& params);
TestBase::RunUserTask tc_wait_tx_frame(Test& test,
                                     std::size_t expected_count,
                                     unsigned timeout_cycles,
                                     std::string label,
                                     bool& observed);
TestBase::RunUserTask tc_expect_tx_byte(Test& test,
                                      std::uint8_t push_data,
                                      std::uint8_t expected_data,
                                      const vip::uart::UartParams& params,
                                      std::string label,
                                      vip::uart::UartFrame* observed_frame = nullptr);

} // namespace test

#endif // VIP_UART_CORE_CASES_TC_UTILS_HPP
