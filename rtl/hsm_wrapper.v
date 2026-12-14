//============================================================================
// HSM WRAPPER - Production-Ready I/O Reduction
// Reduces 308 pins to 28 pins for real FPGA implementation
// Internal signals accessed through UART interface
// File: hsm_wrapper.v
// Set as TOP MODULE for synthesis
//============================================================================

`timescale 1ns / 1ps

module hsm_wrapper (
    // Clock and Reset (2 pins)
    input  wire       clk,
    input  wire       rst_n,
    
    // UART Interface (2 pins)
    input  wire       uart_rx_pin,
    output wire       uart_tx_pin,
    
    // Control Inputs (4 pins)
    input  wire       boot_trigger_ext,
    input  wire       tamper_inject,
    input  wire       voltage_alert,
    input  wire       temperature_alert,
    
    // Status Outputs (8 pins)
    output wire       cpu_reset_n,
    output wire       boot_success,
    output wire       boot_fail,
    output wire       alarm,
    output wire       tamper_detected,
    output wire       hash_valid,
    output wire       rng_valid,
    output wire       clock_glitch_in,
    
    // Reduced Data Outputs (8 pins instead of 288)
    output wire [3:0] boot_state,
    output wire [3:0] status_leds
);

    // Internal full-width signals
    wire [255:0] hash_result_internal;
    wire [31:0]  rng_out_internal;
    
    // Status LEDs show key information
    // LED[0] = boot_success
    // LED[1] = boot_fail  
    // LED[2] = tamper_detected
    // LED[3] = hash_valid
    assign status_leds[0] = boot_success;
    assign status_leds[1] = boot_fail;
    assign status_leds[2] = tamper_detected;
    assign status_leds[3] = hash_valid;
    
    // Clock glitch input directly from pin
    wire clock_glitch_wire;
    assign clock_glitch_wire = clock_glitch_in;

    // Instantiate full HSM
    hsm_top #(
        .CLKS_PER_BIT(868)  // 115200 baud at 100 MHz
    ) u_hsm (
        .clk(clk),
        .rst_n(rst_n),
        .uart_rx_pin(uart_rx_pin),
        .uart_tx_pin(uart_tx_pin),
        .boot_trigger_ext(boot_trigger_ext),
        .tamper_inject(tamper_inject),
        .voltage_alert(voltage_alert),
        .temperature_alert(temperature_alert),
        .clock_glitch(clock_glitch_wire),
        .cpu_reset_n(cpu_reset_n),
        .boot_success(boot_success),
        .boot_fail(boot_fail),
        .alarm(alarm),
        .tamper_detected(tamper_detected),
        .boot_state(boot_state),
        .hash_result(hash_result_internal),
        .hash_valid(hash_valid),
        .rng_out(rng_out_internal),
        .rng_valid(rng_valid)
    );

endmodule