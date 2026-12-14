//============================================================================
// HSM TESTBENCH - SIMULATION ONLY
// File: tb_hsm_top.v
// Add as: SIMULATION SOURCE
// Set Top: tb_hsm_top
//============================================================================

`timescale 1ns / 1ps

module tb_hsm_top;

    // Clock and reset
    reg         clk;
    reg         rst_n;

    // DUT connections
    reg         uart_rx_pin;
    wire        uart_tx_pin;
    reg         boot_trigger_ext;
    reg         tamper_inject;
    reg         voltage_alert;
    reg         temperature_alert;
    reg         clock_glitch;

    wire        cpu_reset_n;
    wire        boot_success;
    wire        boot_fail;
    wire        alarm;
    wire        tamper_detected;
    wire [3:0]  boot_state;
    wire [255:0] hash_result;
    wire         hash_valid;
    wire [31:0]  rng_out;
    wire         rng_valid;

    // Test tracking variables
    integer test_num;
    integer pass_count;
    integer fail_count;
    integer timeout;

    // Variables for avalanche analysis
    reg [255:0] first_boot_hash;
    reg [255:0] tampered_hash;
    reg [255:0] xor_diff;
    integer     bit_diff;
    integer     bi;
    reg [31:0]  rng_first;

    // 100MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    // DUT instantiation
    hsm_top #(.CLKS_PER_BIT(8)) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .uart_rx_pin(uart_rx_pin),
        .uart_tx_pin(uart_tx_pin),
        .boot_trigger_ext(boot_trigger_ext),
        .tamper_inject(tamper_inject),
        .voltage_alert(voltage_alert),
        .temperature_alert(temperature_alert),
        .clock_glitch(clock_glitch),
        .cpu_reset_n(cpu_reset_n),
        .boot_success(boot_success),
        .boot_fail(boot_fail),
        .alarm(alarm),
        .tamper_detected(tamper_detected),
        .boot_state(boot_state),
        .hash_result(hash_result),
        .hash_valid(hash_valid),
        .rng_out(rng_out),
        .rng_valid(rng_valid)
    );

    // ─── TASKS ───

    task reset_system;
    begin
        $display("\n[%0t] === SYSTEM RESET ===", $time);
        rst_n <= 1'b0;
        boot_trigger_ext <= 1'b0;
        tamper_inject <= 1'b0;
        voltage_alert <= 1'b0;
        temperature_alert <= 1'b0;
        clock_glitch <= 1'b0;
        uart_rx_pin <= 1'b1;
        repeat(20) @(posedge clk);
        rst_n <= 1'b1;
        repeat(10) @(posedge clk);
        $display("[%0t] Reset complete.", $time);
    end
    endtask

    task check;
        input [399:0] msg;
        input         cond;
    begin
        test_num = test_num + 1;
        if (cond) begin
            $display("[%0t] TEST %0d PASS: %0s", $time, test_num, msg);
            pass_count = pass_count + 1;
        end else begin
            $display("[%0t] TEST %0d FAIL: %0s", $time, test_num, msg);
            fail_count = fail_count + 1;
        end
    end
    endtask

    task wait_boot_done;
    begin
        timeout = 0;
        while (boot_state == 4'd0 && timeout < 100) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        timeout = 0;
        while (boot_state != 4'd0 && timeout < 50000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        repeat(30) @(posedge clk);
    end
    endtask

    // ─── MAIN TEST SEQUENCE ───

    initial begin
        test_num   = 0;
        pass_count = 0;
        fail_count = 0;

        $display("");
        $display("============================================================");
        $display("   HARDWARE SECURITY MODULE (HSM) - FULL TEST SUITE");
        $display("   SHA-256 + Secure Boot + Tamper Detection + TRNG");
        $display("============================================================");
        $display("");

        // ════════════════════════════════════════
        // GROUP 1: RESET & INITIALIZATION
        // ════════════════════════════════════════
        $display("--- GROUP 1: RESET & INIT ---");
        reset_system;

        check("CPU held in reset on power-on",   cpu_reset_n == 1'b0);
        check("No alarm on fresh start",         alarm == 1'b0);
        check("No tamper on fresh start",        tamper_detected == 1'b0);
        check("Boot not yet done",               boot_success == 1'b0);

        // ════════════════════════════════════════
        // GROUP 2: FIRST BOOT (SET GOLDEN HASH)
        // ════════════════════════════════════════
        $display("\n--- GROUP 2: FIRST BOOT (GOLDEN HASH) ---");

        $display("[%0t] Triggering first boot...", $time);
        boot_trigger_ext <= 1'b1;
        @(posedge clk);
        boot_trigger_ext <= 1'b0;

        repeat(10) @(posedge clk);
        check("Boot FSM activated", boot_state != 4'd0);

        wait_boot_done;

        first_boot_hash = hash_result;

        check("First boot succeeded",            boot_success == 1'b1);
        check("CPU released",                    cpu_reset_n == 1'b1);
        check("No boot failure",                 boot_fail == 1'b0);
        check("Hash is non-zero",                hash_result != 256'd0);

        $display("[%0t] Golden hash = %h", $time, hash_result);

        // ════════════════════════════════════════
        // GROUP 3: SECOND BOOT (VERIFY MATCH)
        // ════════════════════════════════════════
        $display("\n--- GROUP 3: SECOND BOOT (VERIFY) ---");

        $display("[%0t] Triggering second boot...", $time);
        boot_trigger_ext <= 1'b1;
        @(posedge clk);
        boot_trigger_ext <= 1'b0;

        wait_boot_done;

        check("Second boot passed (hash match)", boot_success == 1'b1);
        check("CPU still running",               cpu_reset_n == 1'b1);
        check("Hash matches first boot",         hash_result == first_boot_hash);

        // ════════════════════════════════════════
        // GROUP 4: TAMPERED FIRMWARE
        // ════════════════════════════════════════
        $display("\n--- GROUP 4: TAMPERED FIRMWARE ---");

        $display("[%0t] INJECTING FIRMWARE TAMPERING!", $time);
        tamper_inject <= 1'b1;

        boot_trigger_ext <= 1'b1;
        @(posedge clk);
        boot_trigger_ext <= 1'b0;

        wait_boot_done;

        tampered_hash = hash_result;

        check("Tampered boot FAILED",            boot_fail == 1'b1);
        check("Alarm raised",                    alarm == 1'b1);
        check("CPU halted",                      cpu_reset_n == 1'b0);
        check("Hash differs from golden",        hash_result != first_boot_hash);

        $display("[%0t] Tampered hash = %h", $time, hash_result);

        // Avalanche analysis
        xor_diff = first_boot_hash ^ tampered_hash;
        bit_diff = 0;
        for (bi = 0; bi < 256; bi = bi + 1) begin
            if (xor_diff[bi])
                bit_diff = bit_diff + 1;
        end
        $display("[%0t] Avalanche: %0d/256 bits differ", $time, bit_diff);
        check("Avalanche > 100 bits (good diffusion)", bit_diff > 100);

        tamper_inject <= 1'b0;

        // ════════════════════════════════════════
        // GROUP 5: PHYSICAL TAMPER DETECTION
        // ════════════════════════════════════════
        $display("\n--- GROUP 5: PHYSICAL TAMPER ---");

        // Voltage attack
        reset_system;
        $display("[%0t] Voltage glitch attack!", $time);
        voltage_alert <= 1'b1;
        repeat(5) @(posedge clk);
        voltage_alert <= 1'b0;
        repeat(5) @(posedge clk);
        check("Voltage tamper detected", tamper_detected == 1'b1);

        // Temperature attack
        reset_system;
        $display("[%0t] Temperature attack!", $time);
        temperature_alert <= 1'b1;
        repeat(5) @(posedge clk);
        temperature_alert <= 1'b0;
        repeat(5) @(posedge clk);
        check("Temperature tamper detected", tamper_detected == 1'b1);

        // Clock glitch attack
        reset_system;
        $display("[%0t] Clock glitch attack!", $time);
        clock_glitch <= 1'b1;
        repeat(5) @(posedge clk);
        clock_glitch <= 1'b0;
        repeat(5) @(posedge clk);
        check("Clock glitch detected", tamper_detected == 1'b1);

        // ════════════════════════════════════════
        // GROUP 6: TRNG
        // ════════════════════════════════════════
        $display("\n--- GROUP 6: TRNG ---");
        reset_system;
        repeat(100) @(posedge clk);

        check("TRNG output non-zero",  rng_out != 32'd0);
        check("TRNG valid asserted",   rng_valid == 1'b1);
        $display("[%0t] Random value 1 = 0x%h", $time, rng_out);

        rng_first = rng_out;
        repeat(64) @(posedge clk);
        check("TRNG produces varying output", rng_out != rng_first);
        $display("[%0t] Random value 2 = 0x%h", $time, rng_out);

        // ════════════════════════════════════════
        // FINAL RESULTS
        // ════════════════════════════════════════
        repeat(20) @(posedge clk);

        $display("");
        $display("============================================================");
        $display("                    FINAL RESULTS");
        $display("============================================================");
        $display("  Total : %0d", test_num);
        $display("  PASSED: %0d", pass_count);
        $display("  FAILED: %0d", fail_count);
        $display("");
        if (fail_count == 0) begin
            $display("  *** ALL %0d TESTS PASSED! ***", pass_count);
            $display("  HSM VERIFIED SUCCESSFULLY!");
        end else begin
            $display("  !!! %0d TESTS FAILED - CHECK ABOVE !!!", fail_count);
        end
        $display("============================================================");
        $display("");

        $finish;
    end

    // Watchdog timer
    initial begin
        #20000000;
        $display("\n[TIMEOUT] Simulation exceeded 20ms!");
        $finish;
    end

    // Hash completion monitor
    always @(posedge clk) begin
        if (hash_valid)
            $display("[%0t] [SHA256] Hash = %h", $time, hash_result);
    end

endmodule