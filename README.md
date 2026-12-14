# FPGA Hardware Security Module (HSM) with SHA-256 Secure Boot

A synthesizable Hardware Security Module written in Verilog HDL for the Xilinx Artix-7 FPGA (xc7a35t). It integrates a SHA-256 hashing engine, a secure boot controller, a tamper detector, a true random number generator (TRNG), a secure key store, and a UART command interface.

**Tools:** Verilog HDL, Vivado 2024.1 (synthesis and XSim simulation)

## Features

- **SHA-256 engine** following FIPS 180-4, built from separate constants, message scheduler, compression, padding, and core modules.
- **Secure boot controller** with a two-phase flow: golden hash enrollment, then runtime hash verification of the firmware. A hash mismatch locks out the CPU.
- **Tamper detector** monitoring voltage glitches, thermal anomalies, clock injection, and boot failure limits. A tamper event triggers key zeroization within 1 clock cycle (10 ns).
- **TRNG** built from dual LFSRs.
- **Secure key store** with 4 slots of 256 bits each, zeroizable on emergency.
- **UART command interface** (`uart_tx`, `uart_rx`, `command_interface`) for controlling the HSM through a custom command protocol.
- **I/O wrapper** (`hsm_wrapper`) that reduces the physical pin count from 308 to 24 for FPGA implementation.

## Repository structure

```text
FPGA_HSM_SHA256_SecureBoot/
├── README.md
├── constraints/
│   └── hsm_constraints.xdc
├── rtl/
│   ├── hsm_design.v
│   └── hsm_wrapper.v
├── tb/
│   └── tb_hsm_top.v
└── docs/
    ├── test_results.png
    ├── waveform.png
    ├── utilization.png
    └── power.png
```

## Modules

All design modules are in `rtl/hsm_design.v` except the wrapper.

| Module | Role |
|---|---|
| `sha256_constants` | SHA-256 round constants |
| `sha256_msg_scheduler` | Message schedule expansion |
| `sha256_compression` | Compression function |
| `sha256_padding` | Message padding |
| `sha256_core` | Top-level SHA-256 engine |
| `firmware_memory` | Firmware storage that is hashed at boot |
| `secure_boot_controller` | Golden hash enrollment, runtime verification, CPU lockout |
| `trng` | Dual-LFSR true random number generator |
| `secure_key_store` | 4-slot, 256-bit key storage with zeroization |
| `tamper_detector` | Multi-vector tamper monitoring |
| `uart_tx`, `uart_rx` | UART transmitter and receiver |
| `command_interface` | UART command protocol handler |
| `hsm_top` | Top-level integration |
| `hsm_wrapper` (`rtl/hsm_wrapper.v`) | Production I/O wrapper for the target FPGA |

## Results

Results from Vivado 2024.1 on the Xilinx Artix-7 xc7a35t:

| Metric | Result |
|---|---|
| LUTs | 1,436 (6.90%) |
| Flip-flops | 2,876 (6.91%) |
| Total power | 100 mW |
| Pin count (with `hsm_wrapper`) | 24 (down from 308) |
| Tamper response | Key zeroization within 1 clock cycle (10 ns) |
| Self-checking tests | 23 of 23 passed |
| SHA-256 avalanche effect | 50.00% (128 of 256 bits) |

Screenshots of the reports and simulation are in [`docs/`](docs/):

![Test results](docs/test_results.png)
![Utilization report](docs/utilization.png)
![Power report](docs/power.png)
![Simulation waveform](docs/waveform.png)

## Simulation

The self-checking testbench is `tb/tb_hsm_top.v` with top module `tb_hsm_top`. It prints PASS or FAIL for each test and a final summary.

1. Create or open a Vivado 2024.1 RTL project.
2. Add `rtl/hsm_design.v` and `rtl/hsm_wrapper.v` as design sources.
3. Add `tb/tb_hsm_top.v` as a simulation source and `constraints/hsm_constraints.xdc` as a constraints file.
4. Set `tb_hsm_top` as the simulation top.
5. Run behavioral simulation and read the Tcl console for the test summary.

## Limitations

- Verified by behavioral simulation with a directed, self-checking testbench. The design has not been tested on a physical board or against an external attacker model.
- The tamper inputs (voltage, thermal, clock injection) are modeled as digital signals. Real sensors would need analog front ends.
- The TRNG is LFSR-based and has not been through NIST SP 800-22 statistical testing, so it should not be treated as a certified entropy source.
- This is an educational project and is not a certified security product.

## License

No license file is included yet. Add a `LICENSE` file if you want to share this project under an open-source license.
