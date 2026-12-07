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

#include "tc_utils.hpp"

#include "../dut_profiles.hpp"
#include "../test.hpp"
#include "../test_config.hpp"

#include "vip_common/common/logger.hpp"

namespace test {

vip::uart::UartParams make_uart_params() {
    return tc_uart_params_for(BASIC_BAUD_RATE);
}

std::uint32_t tc_calc_baud_inc(const std::uint64_t baud_rate) {
    const std::uint64_t num = baud_rate * DUT.OVERSAMPLE * BAUD_INC_SCALE;
    return static_cast<std::uint32_t>((num + (CLK_HZ / 2u)) / CLK_HZ);
}

vip::uart::UartParams tc_uart_params_for(const std::uint32_t baud_rate,
                                         const unsigned data_bits,
                                         const unsigned stop_bits,
                                         const vip::uart::UartParity parity) {
    vip::uart::UartParams params{};
    params.data_bits = data_bits;
    params.stop_bits = stop_bits;
    params.parity = parity;
    params.bit_clks = static_cast<unsigned>((CLK_HZ + (baud_rate / 2u)) / baud_rate);
    params.sample_clk_index = params.bit_clks / 2u;
    params.idle_high = true;
    params.lsb_first = true;
    params.cts_active_low = DUT.CTS_ACTIVE_LOW;
    params.rts_active_low = DUT.RTS_ACTIVE_LOW;
    return params;
}

UartCoreConfig tc_make_uart_config(const std::uint32_t baud_rate,
                                   const unsigned parity_mode,
                                   const unsigned stop_bits,
                                   const unsigned data_bits,
                                   const bool enable,
                                   const bool rx_enable,
                                   const bool tx_enable,
                                   const bool hw_flow_enable) {
    UartCoreConfig cfg{};
    cfg.enable = enable;
    cfg.rx_enable = rx_enable;
    cfg.tx_enable = tx_enable;
    cfg.baud_inc = tc_calc_baud_inc(baud_rate);
    cfg.parity_mode = parity_mode;
    cfg.stop_bits = stop_bits;
    cfg.data_bits = data_bits;
    cfg.hw_flow_enable = hw_flow_enable;
    return cfg;
}

TestBase::RunUserTask tc_local_reset(Test& test) {
    vip::common::log_line("tc_utils", "INFO", "local reset start");

    co_await test.clock_agent.start<test::ns>(CLK_PERIOD_NS);
    co_await test.core_intf.drive_idle();
    co_await test.uart_peer_rx.drive_cts_now(uart_tx_port_name, true);

    co_await test.por.assert_reset<test::ns>(CLK_PERIOD_NS * 4.0);
    co_await test.por.deassert_reset();
    co_await test.utils.clock(4, 1);

    co_await tc_apply_basic_config(test);
    co_await test.utils.clock(4, 1);

    vip::common::log_line("tc_utils", "INFO", "local reset done");
    co_return;
}

TestBase::RunUserTask tc_apply_basic_config(Test& test) {
    co_await tc_apply_uart_config(test, make_basic_uart_core_config(), make_uart_params());
    co_return;
}

TestBase::RunUserTask tc_apply_uart_config(Test& test,
                                           const UartCoreConfig& cfg,
                                           const vip::uart::UartParams& params) {
    test.uart_peer_tx.set_params(params);
    test.uart_peer_rx.set_params(params);
    test.scb_uart_stream.set_params(params);
    co_await test.core_intf.apply_config(cfg);
    co_return;
}

TestBase::RunUserTask tc_wait_tx_frame(Test& test,
                                     const std::size_t expected_count,
                                     const unsigned timeout_cycles,
                                     std::string label,
                                     bool& observed) {
    observed = false;
    for (unsigned cycle = 0u; cycle < timeout_cycles; ++cycle) {
        if (test.uart_peer_rx.observed_count(uart_tx_port_name) >= expected_count) {
            observed = true;
            co_return;
        }
        co_await test.utils.clock(1, 1);
    }

    test.scb.note_fail(label + ": UART TX frame wait timed out");
    co_return;
}

TestBase::RunUserTask tc_expect_tx_byte(Test& test,
                                      const std::uint8_t push_data,
                                      const std::uint8_t expected_data,
                                      const vip::uart::UartParams& params,
                                      std::string label,
                                      vip::uart::UartFrame* observed_frame) {
    test.uart_peer_rx.clear_history(uart_tx_port_name);

    vip::uart::UartFrame exp_frame{};
    exp_frame.data = expected_data;
    exp_frame.data_bits = params.data_bits;
    exp_frame.stop_bits = params.stop_bits;
    exp_frame.parity = params.parity;
    test.scb_uart_stream.expect_frame(uart_tx_port_name, exp_frame);
    test.scb_core.expect_tx_byte(expected_data);

    co_await test.core_intf.push_tx_byte(push_data);

    bool observed = false;
    co_await tc_wait_tx_frame(test,
                             1u,
                             params.frame_clks() + (params.bit_clks * 8u) + HANDSHAKE_TIMEOUT_CYCLES,
                             label,
                             observed);

    const auto history = test.uart_peer_rx.get_history(uart_tx_port_name);
    if (observed && !history.empty()) {
        const vip::uart::UartFrame frame = history.back();
        test.scb_core.observe_uart_tx_frame(frame);
        if (observed_frame != nullptr) {
            *observed_frame = frame;
        }
    }

    co_await test.core_intf.wait_tx_idle(params.frame_clks() + HANDSHAKE_TIMEOUT_CYCLES);
    co_return;
}

} // namespace test
