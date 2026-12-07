#include "tc_cfg_no_flow_ctrl.hpp"

#include "tc_utils.hpp"

#include "../agents/uart_core_intf/intf_types.hpp"
#include "../test_config.hpp"

#include "vip_common/common/logger.hpp"
#include "vip_uart/common/uart_params.hpp"

namespace test {

TestBase::RunUserTask tc_cfg_no_flow_ctrl(Test& test) {
    vip::common::log_line("tc_cfg_no_flow_ctrl", "INFO", "cfg_hw_flow_enable sanity");
    co_await tc_local_reset(test);

    const vip::uart::UartParams params = tc_uart_params_for(BASIC_BAUD_RATE);
    UartCoreConfig cfg = tc_make_uart_config();
    cfg.hw_flow_enable = true;
    co_await tc_apply_uart_config(test, cfg, params);
    co_await test.utils.clock(2, 1);

    co_await test.uart_peer_rx.drive_cts_now(uart_tx_port_name, false);
    co_await tc_expect_tx_byte(test, 0x5cu, 0x5cu, params,
                               "tc_cfg_no_flow_ctrl: cfg_hw_flow_enable no RTS/CTS TX");

    UartCoreStatus status{};
    co_await test.core_intf.sample_status(status);
    if (status.cts_blocked) {
        test.scb.note_fail("tc_cfg_no_flow_ctrl: cfg_hw_flow_enable asserted cts_blocked with HAS_RTS_CTS=0");
    }
    if (status.rts_active) {
        test.scb.note_fail("tc_cfg_no_flow_ctrl: cfg_hw_flow_enable asserted rts_active with HAS_RTS_CTS=0");
    }

    // Cross a fresh edge out of the status sample's read-only phase before driving CTS.
    co_await test.utils.clock(1, 0);
    co_await test.uart_peer_rx.drive_cts_now(uart_tx_port_name, true);

    if (!test.scb.case_has_failures()) {
        test.scb.note_pass("tc_cfg_no_flow_ctrl cfg_hw_flow_enable behavior completed");
    }

    co_return;
}

} // namespace test
