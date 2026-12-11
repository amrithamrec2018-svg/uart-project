# UART Transmitter and Receiver in Verilog

A synthesizable Universal Asynchronous Receiver-Transmitter (UART) design implemented in Verilog HDL and verified in Xilinx Vivado.

## Files Included
* **`transmitter.v`** — Complete RTL implementation (16x baud rate generator, UART transmitter, UART receiver, and top-level integration).
* **`Uart_tb.v`** — Self-checking testbench verifying serial transmission, reception, and baud timing.
* **`uartresults.png`** — Vivado behavioral simulation waveform output.

## Simulation Results
![UART Simulation Waveform](uartresults.png)
