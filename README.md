# Origo

Origo is a modular RISC-V system-on-chip written in SystemVerilog.
The first hardware target is the Tang Nano 9K FPGA board.

## Project status

Origo is in early development. The repository contains RTL sources,
testbenches, and architecture diagrams.

The first milestone is to verify a minimal SoC in simulation, then boot
a bare-metal program and print `BOOT OK` over UART on the Tang Nano 9K.

## Base SoC

The initial design brings together a RISC-V core, program and data memory,
an address decoder, and a UART transmitter. The goal is to keep the CPU
separate from board-specific wiring and peripherals so that features like
a TFT display controller can be added later without changing the CPU core.

## Repository layout

- [`rtl/`](rtl/) — SystemVerilog sources
- [`tb/`](tb/) — Testbenches
- [`docs/diagrams/`](docs/diagrams/) — Draw.io architecture diagrams

## Contributing

Interested in RTL, verification, or documentation? Good starting points
are reviewing the SoC diagram, adding a small testbench, or helping
document the FPGA build flow. You don't need a board to help with
architecture, simulation, or documentation.

Open an issue to discuss what you'd like to work on, or fork the
repository and submit a pull request targeting `master`.