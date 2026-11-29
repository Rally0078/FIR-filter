# FIR Filter Implementation in Verilog

An implementation of a Sinc low pass filter with Hamming Window in Verilog, including testbench.

## Prerequisites

1. [uv](https://docs.astral.sh/uv) for Python package management.
2. iVerilog for Verilog compilation and simulation.

## Instructions

1. Run `uv sync` to setup the Python environment
2. Generate the filter tap using `uv run main.py`. This should output `in.hex`, `coeffs.hex`, and `expected.hex`
3. Compile the Verilog and run the testbench simulation:

```bash

iverilog -Wall -g2012 -o sim.vvp tb_fir.sv design.sv
vvp sim.vvp

```
4. After the simulation executes, an `actual.hex` is generated from the filter's output. By running the `plot.py` using `uv run plot.py`, a plot named `waveform.png` can be generated.
5. (Optional) Instead of running `plot.py`, it can also be opened as a Marimo notebook.