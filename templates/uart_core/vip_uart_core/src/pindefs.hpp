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

#ifndef VIP_UART_CORE_PINDEFS_HPP
#define VIP_UART_CORE_PINDEFS_HPP

#include "dut_profiles.hpp"

#include <bit>
#include <string>

namespace test {

static constexpr unsigned BAUD_ACC_W = DUT.BAUD_ACC_W;
static constexpr unsigned BYTE_W = 8u;
static constexpr unsigned CFG_MODE_W = 2u;
static_assert(DUT.RX_FIFO_DEPTH > 0u && DUT.TX_FIFO_DEPTH > 0u,
              "RX and TX FIFO depths must be positive for level net registration");
static constexpr unsigned RX_FIFO_LEVEL_W = std::bit_width(DUT.RX_FIFO_DEPTH);
static constexpr unsigned TX_FIFO_LEVEL_W = std::bit_width(DUT.TX_FIFO_DEPTH);

inline constexpr char dut_name[] = "dut_wrapper";

inline constexpr char clk[] = "clk";
inline constexpr char sim_clk_enable[] = "sim_clk_enable";
inline constexpr char sim_clk_period_ticks[] = "sim_clk_period_ticks";
inline constexpr char sim_clk_stopped[] = "sim_clk_stopped";
inline std::string rst_n = "rst_n";

inline std::string uart_rx_i = "uart_rx_i";
inline std::string uart_tx_o = "uart_tx_o";
inline std::string uart_cts_i = "uart_cts_i";
inline std::string uart_rts_o = "uart_rts_o";

inline std::string cfg_enable = "cfg_enable";
inline std::string cfg_rx_enable = "cfg_rx_enable";
inline std::string cfg_tx_enable = "cfg_tx_enable";
inline std::string cfg_baud_inc = "cfg_baud_inc";
inline std::string cfg_parity_mode = "cfg_parity_mode";
inline std::string cfg_stop_bits = "cfg_stop_bits";
inline std::string cfg_data_bits = "cfg_data_bits";
inline std::string cfg_hw_flow_enable = "cfg_hw_flow_enable";

inline std::string ctrl_rx_fifo_clear = "ctrl_rx_fifo_clear";
inline std::string ctrl_tx_fifo_clear = "ctrl_tx_fifo_clear";

inline std::string tx_byte_valid = "tx_byte_valid";
inline std::string tx_byte_ready = "tx_byte_ready";
inline std::string tx_byte_data = "tx_byte_data";

inline std::string rx_byte_valid = "rx_byte_valid";
inline std::string rx_byte_ready = "rx_byte_ready";
inline std::string rx_byte_data = "rx_byte_data";
inline std::string rx_byte_frame_error = "rx_byte_frame_error";
inline std::string rx_byte_parity_error = "rx_byte_parity_error";
inline std::string rx_byte_break_detect = "rx_byte_break_detect";

inline std::string rx_fifo_level = "rx_fifo_level";
inline std::string tx_fifo_level = "tx_fifo_level";
inline std::string rx_fifo_empty = "rx_fifo_empty";
inline std::string rx_fifo_full = "rx_fifo_full";
inline std::string tx_fifo_empty = "tx_fifo_empty";
inline std::string tx_fifo_full = "tx_fifo_full";

inline std::string rx_busy = "rx_busy";
inline std::string tx_busy = "tx_busy";
inline std::string cts_active = "cts_active";
inline std::string rts_active = "rts_active";
inline std::string cts_blocked = "cts_blocked";

inline std::string event_rx_overrun = "event_rx_overrun";
inline std::string event_rx_frame_error = "event_rx_frame_error";
inline std::string event_rx_parity_error = "event_rx_parity_error";
inline std::string event_rx_break_detect = "event_rx_break_detect";
inline std::string event_tx_done = "event_tx_done";

} // namespace test

#endif // VIP_UART_CORE_PINDEFS_HPP
