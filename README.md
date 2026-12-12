# SPI Master Controller (Verilog)

A parameterizable SPI master controller implemented in Verilog. The design supports full-duplex serial transfers and exposes configuration parameters for SPI clock polarity, clock phase, bit order, transfer width, and clock timing.

## Architecture

![SPI master controller architecture](block_diagram/spi_architecture.png)

The diagram summarizes the controller, configuration inputs, transmit/receive buffers, clock timing, and external SPI signals. It is a conceptual view of the submitted RTL.

## Features

- FSM-based controller with `IDLE`, `TRANSFER`, and `DONE` states.
- Simultaneous MOSI transmission and MISO reception.
- Configurable `CPOL` and `CPHA` parameters.
- MSB-first / LSB-first bit ordering.
- Configurable word length and `HALF_PERIOD` clock timing.
- Active-low chip select and asynchronous active-low reset.
- `busy` status output.

## Verification

## Simulation

### SPI Mode 0 — ModelSim RTL Simulation

The following waveform demonstrates an 8-bit SPI
communication transaction.

![SPI Mode 0 Waveform](Waveforms/waveform.png)

**Configuration**
- CPOL = 0
- CPHA = 0
- Word length = 8 bits
- Bit order = MSB first
- System clock = 50 MHz
- SPI clock = 1 MHz

**Observed results**
- Eight SCLK pulses generated.
- Active-low chip select operation.
- Serial data transmission and reception.
- Received data matched expected data.
- Error count = 0.


The submitted ModelSim testbench exercises six transmit/receive patterns and reports `No errors encountered, congratulations!`.

**Verification scope:** The submitted testbench checks Mode 0 (`CPOL=0`, `CPHA=0`), MSB-first, 8-bit transfers. Other parameter settings are present in the RTL but are not independently verified by this testbench.

## FPGA implementation

- Tool: Intel Quartus Prime 20.1.1 Lite
- Target: Cyclone IV E `EP4CE22F17C6`
- Fitter: Successful
- Reported resources: 69 logic elements and 41 registers

The submitted timing report contains negative setup slack and minimum-pulse-width slack. Successful fitting should therefore not be interpreted as timing closure.

## Repository layout

- `code/t2a_spi.v` — RTL implementation
- `Testbench/tb.v` — simulation testbench
- `t2a_spi.qpf`, `t2a_spi.qsf` — Quartus project files


> No physical FPGA-board testing is claimed for this project.
