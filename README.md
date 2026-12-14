# FPGA Hardware Security Module (HSM) with SHA-256 Secure Boot

A Verilog RTL implementation of a small Hardware Security Module for the Xilinx Artix-7 (xc7a35t). It combines a SHA-256 hashing engine, a hash-based secure boot controller, a tamper detector with key zeroization, an LFSR-based random number generator, a 4-slot key store, and a UART command interface.

The design is verified in simulation with three self-checking testbenches (23 system tests, 10 SHA-256 known-answer tests, 8 UART command tests) and synthesized for the Artix-7 with Vivado 2024.1.

> **Scope:** This is a simulation-verified FPGA prototype for learning and demonstration. It has not been tested on hardware against real attacks and is not a certified security product. See [Limitations](#limitations).

## Contents

- [Highlights](#highlights)
- [System architecture](#system-architecture)
- [Secure boot flow](#secure-boot-flow)
- [UART command interface](#uart-command-interface)
- [Module overview](#module-overview)
- [Wrapper pinout](#wrapper-pinout)
- [Repository structure](#repository-structure)
- [Verification](#verification)
- [Implementation results](#implementation-results)
- [Simulation](#simulation)
- [Limitations](#limitations)
- [Suggested next steps](#suggested-next-steps)

## Highlights

- **SHA-256 engine** built from separate constants, message-schedule, compression, and padding modules. Output matches reference SHA-256 digests (generated with Python `hashlib`) for byte-aligned messages of 0 to 55 bytes.
- **Secure boot controller** that hashes the first 16 words (64 bytes) of firmware, stores the first result as a golden hash, and on later boots compares against it. A mismatch holds the CPU in reset and raises an alarm.
- **Tamper detector** with inputs for voltage, temperature, and clock-glitch alerts, plus a boot-failure counter. Any tamper event asserts `tamper_detected` and issues a key-zeroize request.
- **Key store** with four 256-bit slots, lock and zeroize controls.
- **LFSR random number generator** using two 32-bit LFSRs that are combined every 32 clocks.
- **UART command interface** (boot, hash, status, RNG, zeroize) at 115200 baud for a 100 MHz clock.
- **Pin-reduced wrapper** (`hsm_wrapper`) that brings the 308-bit top-level interface down to 24 FPGA pins.

## System architecture

```mermaid
flowchart LR
    HOST(["Host terminal"]) -->|serial command byte| RX["uart_rx"]
    RX --> CMD["command_interface"]
    CMD --> TX["uart_tx"]
    TX -->|response byte| HOST

    EXT(["boot_trigger_ext pin"]) --> SBC
    CMD -->|boot trigger| SBC["secure_boot_controller"]
    CMD -->|hash trigger| SHA
    FW["firmware_memory<br/>64 x 32-bit ROM"] -->|first 16 words| SBC
    SBC -->|512-bit block| SHA["sha256_core<br/>padding, scheduler,<br/>compression, constants"]
    SHA -->|256-bit hash| SBC

    SBC -->|"cpu_reset_n, boot_success,<br/>boot_fail, alarm"| OUT(["Status outputs"])
    SBC -->|boot failure event| TD["tamper_detector"]
    ALERT(["voltage_alert<br/>temperature_alert<br/>clock_glitch"]) --> TD
    TD -->|tamper_detected| OUT
    TD -->|zeroize request| KS["secure_key_store<br/>4 x 256-bit"]
    CMD -->|zeroize command| KS

    RNG["trng<br/>dual LFSR"] -->|rng_valid| OUT
```

`hsm_top` wires these blocks together. `hsm_wrapper` instantiates `hsm_top` with the UART divisor for a 100 MHz clock and exposes only 24 pins.

## Secure boot flow

1. A boot is requested by the `boot_trigger_ext` pin or the UART `BOOT` command.
2. The controller reads 16 words (512 bits) from the firmware ROM.
3. The 512-bit block is sent to the SHA-256 engine as a single block.
4. **First boot after reset (enrollment):** the resulting hash is stored as the golden hash, the CPU is released, and boot is reported as successful.
5. **Later boots (verification):** the new hash is compared with the golden hash.
   - **Match:** the CPU is released (`cpu_reset_n` high) and `boot_success` is set.
   - **Mismatch:** the CPU is held in reset, `boot_fail` and `alarm` are set.
6. The `tamper_inject` input corrupts the word read from firmware address 2, which simulates a modified firmware image.

The golden hash is held in a register, so it is cleared by reset and must be enrolled again after every power cycle.

## UART command interface

The interface uses 8 data bits, no parity, 1 stop bit. Each command byte gets a one-byte response.

| Command | Byte | Response | Action |
|---|---|---|---|
| BOOT | `0xB0` | `0x06` (ACK) | Starts the secure boot sequence |
| HASH | `0xA5` | `0x06` (ACK) | Starts the SHA-256 engine on a zero-length message |
| STATUS | `0x55` | status byte | `{4'b0, tamper_detected, boot_fail, boot_success, 1'b1}` |
| RNG | `0xC3` | `0x06` (ACK) | Acknowledges the RNG read; the random value is not returned over UART |
| ZEROIZE | `0xFF` | `0x06` (ACK) | Clears all key-store slots |
| Anything else | any | `0x15` (NAK) | Command rejected |

## Module overview

All design modules except the wrapper are in `rtl/hsm_design.v`.

| Module | Responsibility |
|---|---|
| `sha256_constants` | The 64 SHA-256 round constants |
| `sha256_msg_scheduler` | 16-word sliding window that expands the message schedule |
| `sha256_compression` | 64-round compression function with working variables a to h |
| `sha256_padding` | Pads byte-aligned messages of up to 55 bytes; passes a full 64-byte block through unchanged |
| `sha256_core` | FSM that sequences padding, scheduling, and compression; outputs the digest and `hash_valid` |
| `firmware_memory` | 64 x 32-bit ROM holding the firmware image, with a tamper-injection input |
| `secure_boot_controller` | Reads firmware, drives the SHA engine, enrolls and checks the golden hash, controls `cpu_reset_n` |
| `trng` | Two 32-bit LFSRs combined every 32 clocks (see [Limitations](#limitations)) |
| `secure_key_store` | Four 256-bit key slots with write, lock, and zeroize logic |
| `tamper_detector` | Latches voltage, temperature, clock-glitch, and boot-failure events; issues zeroize requests |
| `uart_tx`, `uart_rx` | UART transmitter and receiver with a configurable clocks-per-bit parameter |
| `command_interface` | Decodes command bytes and generates responses |
| `hsm_top` | Top-level integration of all blocks |
| `hsm_wrapper` | Pin-reduced top level for FPGA implementation |

## Wrapper pinout

`hsm_wrapper` has 24 pins:

| Group | Pins | Signals |
|---|---|---|
| Clock and reset | 2 | `clk`, `rst_n` |
| UART | 2 | `uart_rx_pin`, `uart_tx_pin` |
| Control inputs | 5 | `boot_trigger_ext`, `tamper_inject`, `voltage_alert`, `temperature_alert`, `clock_glitch_in` |
| Status outputs | 7 | `cpu_reset_n`, `boot_success`, `boot_fail`, `alarm`, `tamper_detected`, `hash_valid`, `rng_valid` |
| State and LEDs | 8 | `boot_state[3:0]`, `status_leds[3:0]` |

The 256-bit hash and 32-bit random value are not brought out to pins in the wrapper.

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
│   ├── tb_hsm_top.v
│   ├── tb_sha256_kat.v
│   └── tb_uart_cmd.v
└── docs/
    ├── test_results.png
    ├── waveform.png
    ├── utilization.png
    └── power.png
```

| File | Responsibility |
|---|---|
| `hsm_design.v` | All synthesizable HSM modules; top module `hsm_top` |
| `hsm_wrapper.v` | Pin-reduced FPGA top level |
| `hsm_constraints.xdc` | Clock, I/O delay, and I/O standard constraints for xc7a35tcpg236-1 |
| `tb_hsm_top.v` | System testbench: reset, boot, firmware tamper, physical tamper, RNG |
| `tb_sha256_kat.v` | SHA-256 known-answer tests against reference digests |
| `tb_uart_cmd.v` | UART command tests at the serial pin |

## Verification

Three self-checking testbenches, all passing.

### System testbench: `tb_hsm_top` (23 tests)

| Group | Tests | What is checked |
|---|---|---|
| Reset and init | 4 | CPU held in reset, no alarm, no tamper, boot not done |
| First boot | 5 | Boot FSM starts, boot succeeds, CPU released, no failure, non-zero hash |
| Second boot | 3 | Boot passes, CPU stays running, hash equals golden hash |
| Tampered firmware | 5 | Boot fails, alarm raised, CPU halted, hash differs, more than 100 of 256 hash bits change |
| Physical tamper | 3 | Voltage, temperature, and clock-glitch alerts each set `tamper_detected` |
| RNG | 3 | Output non-zero, `valid` asserted, output changes over time |

When one firmware word is modified, 119 of 256 hash bits change (46.5%). This is a single diffusion sample and is not a statistical test.

### SHA-256 known-answer tests: `tb_sha256_kat` (10 tests)

Messages of 0, 1, 3, 8, 11, 16, 30, 32, 47, and 55 bytes are compared against digests generated with Python `hashlib`. All 10 match, including the empty message (`e3b0c442...b855`) and `"abc"` (`ba7816bf...15ad`).

### UART tests: `tb_uart_cmd` (8 checks)

Sends each command byte over the serial pin and checks the response: status before and after boot, UART-triggered boot, HASH, RNG, ZEROIZE, and NAK for an unknown command.

### Running the whole suite with Icarus Verilog

```bash
iverilog -g2012 -s tb_hsm_top    -o sim_top  rtl/hsm_design.v tb/tb_hsm_top.v    && vvp sim_top
iverilog -g2012 -s tb_sha256_kat -o sim_kat  rtl/hsm_design.v tb/tb_sha256_kat.v && vvp sim_kat
iverilog -g2012 -s tb_uart_cmd   -o sim_uart rtl/hsm_design.v tb/tb_uart_cmd.v   && vvp sim_uart
```

## Implementation results

Vivado 2024.1, Xilinx Artix-7 xc7a35tcpg236-1, `hsm_wrapper` as top module. Report screenshots are in [`docs/`](docs/).

| Metric | Result |
|---|---|
| LUTs | 1,436 (6.90%) |
| Flip-flops | 2,876 (6.91%) |
| Total on-chip power | 100 mW |
| Package pins used | 24 (down from 308 bits at `hsm_top`) |
| Self-checking system tests | 23 of 23 passed |
| SHA-256 known-answer tests | 10 of 10 passed |

![Test results](docs/test_results.png)
![Utilization report](docs/utilization.png)
![Power report](docs/power.png)
![Simulation waveform](docs/waveform.png)

## Simulation

### Vivado Simulator

1. Create a Vivado 2024.1 RTL project for part `xc7a35tcpg236-1`.
2. Add `rtl/hsm_design.v` and `rtl/hsm_wrapper.v` as design sources, and `constraints/hsm_constraints.xdc` as a constraints file.
3. Add the files in `tb/` as simulation sources.
4. Set the simulation top to `tb_hsm_top`, `tb_sha256_kat`, or `tb_uart_cmd`, then run behavioral simulation.
5. Read the Tcl console for the PASS/FAIL summary.

For synthesis, set `hsm_wrapper` as the top module.

## Limitations

These are known properties of the current design, listed so that the project is not mistaken for a finished security product.

1. **Secure boot measures one block.** The firmware hash covers the first 64 bytes only and is computed as a single SHA-256 compression without a padding block. It is deterministic and sensitive to changes in those 64 bytes, but it is not equal to the standard SHA-256 of that data. The engine supports messages of up to 55 bytes with padding, and a single unpadded 64-byte block; multi-block messages are not supported.
2. **The golden hash is volatile.** It is enrolled on the first boot after reset and lost on power cycle. There is no non-volatile storage or signature check.
3. **The random generator is not a true random number generator.** The module is named `trng`, but it consists of two LFSRs with fixed seeds, so its output is deterministic after reset. It has not been through statistical randomness testing and should not be used as an entropy source.
4. **The key store is not reachable from outside.** In `hsm_top` the key write, slot select, and data inputs are tied to constants, so only zeroize is wired to the tamper detector and the UART. Key write and read commands are not implemented.
5. **Tamper inputs are discrete alert signals.** `voltage_alert`, `temperature_alert`, and `clock_glitch` must come from external sensors or circuits; the design contains no sensing logic of its own.
6. **Zeroize latency.** After an alert input rises, `tamper_detected` and the zeroize request are registered one clock later, and the key store clears one clock after that. At 100 MHz this is 10 ns to the flag and 20 ns to cleared keys. This timing is not checked by the system testbench.
7. **One failed boot triggers a tamper event.** `boot_fail` stays high until the next boot, and the tamper detector counts every clock cycle while it is high, so the threshold of 3 is reached within a few cycles of a single failed boot. The tamper flag is sticky until reset.
8. **Timing constraint is relaxed.** The XDC defines a 15 ns clock (about 66.7 MHz) while the testbenches and the UART divisor assume 100 MHz. Timing closure at 100 MHz has not been demonstrated.
9. **Synthesis removes unconnected logic.** The wrapper does not connect the hash value, random value, or key-store outputs to pins, so synthesis is expected to remove logic that drives nothing, such as the key-store array. The utilization figures reflect the design as wrapped.
10. **Simulation only.** The design has not been run on a board, and the testbenches use directed stimulus with no randomized or negative-protocol tests.

## Suggested next steps

1. Implement a full multi-block SHA-256 with standard padding, and hash the entire firmware image.
2. Replace the LFSR generator with a ring-oscillator or other physical entropy source, and run NIST SP 800-22 or SP 800-90B tests.
3. Add UART commands for key write, read, lock, and slot select, and wire the key store through `hsm_top`.
4. Count boot failures on a rising edge rather than every clock cycle.
5. Constrain the design at 100 MHz, close timing, and re-run implementation and power analysis.
6. Add a UART output path for the hash and random value, and tests for corrupted or partial UART frames.
7. Run the design on a board and add a block diagram and waveforms to `docs/`.

## License

No license file is included yet. Add a `LICENSE` file if you want to share this project under an open-source license.
