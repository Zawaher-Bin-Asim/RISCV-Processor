`timescale 1ns / 1ps


// =============================================================
// RISC-V Processor Core Testbench
// =============================================================
// Responsibilities:
//   1. Generate the processor clock.
//   2. Apply and release the active-low reset.
//   3. Enable instruction fetching and PC updates.
//   4. Provide machine-level interrupt inputs.
//   5. Monitor basic processor outputs.
//
// DUT:
//   - mkr_core : RISC-V processor core.
//
// =============================================================

module tb_mkr_core;

    // ---------------------------------------------------------
    // Testbench Signals
    // ---------------------------------------------------------

    logic clk_i;
    logic rst_ni;

    logic enable_f_i;
    logic enable_pc_i;

    // Machine-level interrupt inputs
    logic irq_software_i;
    logic irq_timer_i;
    logic irq_external_i;

    // Processor outputs
    logic [31:0] alu_out_o;
    logic [31:0] fetch_instruction_o;


    // ---------------------------------------------------------
    // Device Under Test (DUT)
    // ---------------------------------------------------------

    mkr_core DUT
    (
        // Clock and reset
        .clk_i                  (clk_i),
        .rst_ni                 (rst_ni),

        // Pipeline enables
        .enable_f_i             (enable_f_i),
        .enable_pc_i            (enable_pc_i),

        // Machine-level interrupts
        .irq_software_i         (irq_software_i),
        .irq_timer_i            (irq_timer_i),
        .irq_external_i         (irq_external_i),

        // Processor outputs
        .alu_out_o              (alu_out_o),
        .fetch_instruction_o    (fetch_instruction_o)
    );


    // ---------------------------------------------------------
    // Clock Generation
    // ---------------------------------------------------------
    // Generate a 10 ns clock period (100 MHz).

    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end


    // ---------------------------------------------------------
    // Reset and Initialization
    // ---------------------------------------------------------
    // Apply active-low reset and initialize all control inputs.

    initial begin

        rst_ni         = 1'b0;

        enable_f_i     = 1'b0;
        enable_pc_i    = 1'b0;

        irq_software_i = 1'b0;
        irq_timer_i    = 1'b0;
        irq_external_i = 1'b0;


        // Hold reset for two clock cycles
        repeat (2) @(posedge clk_i);


        // Release reset on the falling edge
        @(negedge clk_i);

        rst_ni      = 1'b1;
        enable_f_i  = 1'b1;
        enable_pc_i = 1'b1;


        // Allow the processor to execute instructions
        repeat (12) @(posedge clk_i);


        // End simulation
        $finish;

    end

endmodule