# MIT License
#
# Copyright (c) 2024 Rovshan Rustamov
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

set(RTL_PROFILES
    P0
    P1
)

# Baseline UART without hardware flow control.
set(RTL_PROFILE_P0
    BAUD_ACC_W=32
    OVERSAMPLE=16
    RX_FIFO_DEPTH=16
    TX_FIFO_DEPTH=16
    HAS_RTS_CTS=0
    RTS_ACTIVE_LOW=1
    CTS_ACTIVE_LOW=1
    RTS_DEASSERT_LEVEL=14
    RTS_ASSERT_LEVEL=8
    RTL_DBG=1
)

# UART with hardware flow control.
set(RTL_PROFILE_P1
    BAUD_ACC_W=32
    OVERSAMPLE=16
    RX_FIFO_DEPTH=16
    TX_FIFO_DEPTH=16
    HAS_RTS_CTS=1
    RTS_ACTIVE_LOW=1
    CTS_ACTIVE_LOW=1
    RTS_DEASSERT_LEVEL=14
    RTS_ASSERT_LEVEL=8
    RTL_DBG=1
)
