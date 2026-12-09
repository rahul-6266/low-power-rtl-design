`timescale 1ns/1ps

module low_power_tb;
    localparam integer DATA_WIDTH = 16;
    reg clk = 0, rst_n = 0, wakeup_req = 0, data_valid = 0;
    reg [15:0] data_in = 0;
    wire [15:0] out_gated, out_ungated;
    wire valid_gated, valid_ungated, gclk_g, gclk_u;
    wire [1:0] pwr_state_g, pwr_state_u;

    always #5 clk = ~clk;
    initial begin #200000; $display("FAIL [TIMEOUT]"); $fatal(1); end

    low_power_datapath #(.DATA_WIDTH(DATA_WIDTH), .IDLE_THRESH(4)) dut_gated (
        .clk(clk), .rst_n(rst_n), .test_en(1'b0), .lp_enable(1'b1),
        .wakeup_req(wakeup_req), .data_valid(data_valid), .data_in(data_in),
        .data_out(out_gated), .out_valid(valid_gated), .pwr_state(pwr_state_g), .gclk_out(gclk_g)
    );

    low_power_datapath #(.DATA_WIDTH(DATA_WIDTH), .IDLE_THRESH(4)) dut_ungated (
        .clk(clk), .rst_n(rst_n), .test_en(1'b0), .lp_enable(1'b0),
        .wakeup_req(wakeup_req), .data_valid(data_valid), .data_in(data_in),
        .data_out(out_ungated), .out_valid(valid_ungated), .pwr_state(pwr_state_u), .gclk_out(gclk_u)
    );

    integer gated_edges = 0, ungated_edges = 0;
    always @(posedge gclk_g) if (rst_n) gated_edges <= gated_edges + 1;
    always @(posedge gclk_u) if (rst_n) ungated_edges <= ungated_edges + 1;

    always @(posedge clk) begin
        if (rst_n) begin
            if (valid_gated !== valid_ungated) $fatal(1);
            if (valid_gated && (out_gated !== out_ungated)) $fatal(1);
        end
    end

    integer i;
    initial begin
        $dumpfile("low_power_tb.vcd"); $dumpvars(0, low_power_tb);
        rst_n = 0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1;

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk); data_valid = 1; data_in = 16'h1000 + i[15:0];
        end
        @(negedge clk); data_valid = 0;
        repeat (20) @(posedge clk);
        if (pwr_state_g !== 2'd2) $fatal(1);

        @(negedge clk); wakeup_req = 1; @(posedge clk); @(negedge clk); wakeup_req = 0;
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk); data_valid = 1; data_in = 16'h2000 + i[15:0];
        end
        @(negedge clk); data_valid = 0;
        repeat (15) @(posedge clk);

        if (gated_edges >= ungated_edges) $fatal(1);
        $display("ALL LOW-POWER RTL TESTS PASSED (Gated clk edges=%0d vs Ungated=%0d)", gated_edges, ungated_edges);
        $finish;
    end
endmodule
