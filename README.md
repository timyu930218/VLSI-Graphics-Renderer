# VLSI Graphics Renderer

An RTL implementation of a simple graphics renderer using
pipelining, parallel processing, and computational sharing.

This project is based on CVSD 2026 Fall HW2 and presented
as part of the DSP in VLSI final project at NTU.

## Features

- 3D vertex transformation and screen-space projection
- Bounding-box triangle rasterization
- Five-stage FP32 coverage pipeline
- Four-lane parallel pixel processing
- Shared arithmetic computation

## Architecture Comparison

| Architecture        | Avg. Cycles | Est. Clock Period | Speedup |
|---------------------|-------------|-------------------|---------|
| Original            | 482884      | 8.5-9.0 ns        | 1.00x   |
| Pipeline            | 604377      | 3.0-3.5 ns        | 2.15x   |
| Pipeline + Parallel | 270127      | 3.0-3.5 ns        | 4.81x   |

Clock periods are estimated for 130 nm technology.
Speedups are calculated using the midpoint of each
clock period range.

## Verification

All test patterns passed.

## Development Environment

- Language: Verilog HDL
- Simulation: Synopsys VCS
- Floating-point arithmetic: Synopsys DesignWare IP

## Conclusion

Combining pipelining and parallel processing achieves
an estimated 4.81x speedup over the original architecture
while maintaining functional correctness.
