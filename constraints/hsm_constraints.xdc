#============================================================================
# HSM Constraints File for Artix-7 xc7a35tcpg236-1
# Clock + I/O constraints for accurate power and timing
#============================================================================
# Change this line:
create_clock -period 15.000 -name clk [get_ports clk]

# ─── Input Delays ───
set_input_delay -clock clk 2.000 [get_ports rst_n]
set_input_delay -clock clk 2.000 [get_ports uart_rx_pin]
set_input_delay -clock clk 2.000 [get_ports boot_trigger_ext]
set_input_delay -clock clk 2.000 [get_ports tamper_inject]
set_input_delay -clock clk 2.000 [get_ports voltage_alert]
set_input_delay -clock clk 2.000 [get_ports temperature_alert]
set_input_delay -clock clk 2.000 [get_ports clock_glitch_in]

# ─── Output Delays ───
set_output_delay -clock clk 2.000 [get_ports uart_tx_pin]
set_output_delay -clock clk 2.000 [get_ports cpu_reset_n]
set_output_delay -clock clk 2.000 [get_ports boot_success]
set_output_delay -clock clk 2.000 [get_ports boot_fail]
set_output_delay -clock clk 2.000 [get_ports alarm]
set_output_delay -clock clk 2.000 [get_ports tamper_detected]
set_output_delay -clock clk 2.000 [get_ports hash_valid]
set_output_delay -clock clk 2.000 [get_ports rng_valid]
set_output_delay -clock clk 2.000 [get_ports {boot_state[*]}]
set_output_delay -clock clk 2.000 [get_ports {status_leds[*]}]

# ─── I/O Standards ───
set_property IOSTANDARD LVCMOS33 [get_ports *]

# ─── Power Optimization ───
set_property BITSTREAM.CONFIG.UNUSEDPIN PULLDOWN [current_design]