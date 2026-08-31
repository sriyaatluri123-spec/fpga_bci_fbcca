# FPGA Filter-Bank CCA for SSVEP BCI

Real-time SSVEP target detection on a **Digilent Genesys 2** (Xilinx Kintex-7) using filter-bank canonical correlation analysis (FBCCA). Eight occipital EEG channels, 40 targets (8.0–15.8 Hz), Tsinghua SSVEP Benchmark.

## Results (4 s window)

Subject S01, all 6 blocks, 40 targets each — hardware-faithful RTL simulation:

| Block | Correct | Trials | Accuracy |
|------:|--------:|-------:|---------:|
| B1 | 36 | 40 | 90.0% |
| B2 | 36 | 40 | 90.0% |
| B3 | 33 | 40 | 82.5% |
| B4 | 36 | 40 | 90.0% |
| B5 | 32 | 40 | 80.0% |
| B6 | 31 | 40 | 77.5% |
| **S01 total** | **204** | **240** | **85.0%** |

Per-trial labels: `results/S01_W4s.csv`.  




## Hardware

| Item | Value |
|------|--------|
| Board | Digilent Genesys 2 |
| FPGA | Xilinx Kintex-7 XC7K325T |
| Clock | 100 MHz |
| HDL | Verilog-2001 |
| Tools | Vivado |
| Link | UART 115200 |
| EEG | 8 channels, Q8.15, 250 Hz |

## Algorithm

For each of 40 stimulus frequencies:

1. Five IIR sub-bands (approximately 8–90, 16–90, 24–90, 32–90, 40–90 Hz).
2. On each band, 5-harmonic CCA against sine/cosine references (dataset Freq_Phase).
3. Weighted sum across harmonics (`1/h`) and across bands (`a^{m-1}+b`, `a=1.25`, `b=0.25`).
4. Argmax over the 40 scores is the predicted target.

One `cca_core` is reused sequentially (5 bands × 5 harmonics × 2 mean-center passes).

## Repository

### RTL (`rtl/`)

| File | Role |
|------|------|
| `uart_rx.v` `uart_tx.v` `baud_gen.v` | 115200 UART |
| `sample_assesmbler.v` | 3 bytes → 24-bit sample |
| `circular_buffer.v` `eeg_buffer.v` `trail_buffer.v` | Trial storage |
| `window_manager.v` | Window length from switches |
| `ref_signal_gen.v` `cordic.v` | 5-harmonic references |
| `fb_iir_1ch.v` `fb_iir_8ch.v` `iir_biquad.v` | Filter bank |
| `mean_centre_8ch.v` `mean_centre_2ch.v` | Mean centering |
| `cov_matrix.v` | Sxx, Syy, Sxy |
| `inv_sqrt_2x2.v` `inv_sqrt_8x8.v` `jacobi_2x2.v` `jacobi_8x8.v` | Whitening |
| `form_matrix_M.v` `largest_sv_8x2.v` | Correlation ρ |
| `cca_core.v` `cca_weighted_top.v` | 5-harmonic CCA |
| `fbcca_top.v` | 5-band wrapper |
| `fbcca_class_top.v` `ssvep_fpga_top.v` | Classification / board top |

### Simulation

Golden bench: **`tb/fbcca_test.v`**.

- Reads `C:/bci_project/golden_ref_data/Sxx_By_W4s/T01.txt` … `T40.txt`
- 1000 samples / trial (4 s @ 250 Hz)

In Vivado: set `fbcca_test` as sim top, **Run All** (do not `run 1000 ns`).

## Data

Tsinghua University SSVEP Benchmark (35 subjects, 40 targets, 6 blocks, 250 Hz).  
This project uses 8 visual-cortex channels and the 4 s decision window.

