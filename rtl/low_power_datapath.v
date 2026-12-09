`timescale 1ns/1ps

/* verilator lint_off DECLFILENAME */
module icg_cell (
    input  wire clk,
    input  wire en,
    input  wire test_en,
    output wire gclk
);
    reg en_latched;
    /* verilator lint_off LATCH */
    always @(*) begin
        if (!clk) en_latched = en || test_en;
    end
    /* verilator lint_on LATCH */
    assign gclk = clk & en_latched;
endmodule
/* verilator lint_on DECLFILENAME */

module low_power_datapath #(
    parameter integer DATA_WIDTH  = 16,
    parameter integer IDLE_THRESH = 4
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  test_en,
    input  wire                  lp_enable,
    input  wire                  wakeup_req,
    input  wire                  data_valid,
    input  wire [DATA_WIDTH-1:0] data_in,
    output reg  [DATA_WIDTH-1:0] data_out,
    output reg                   out_valid,
    output wire [1:0]            pwr_state,
    output wire                  gclk_out
);
    localparam [1:0] PWR_ACTIVE = 2'd0, PWR_IDLE = 2'd1, PWR_SLEEP = 2'd2;
    reg [1:0] state;
    reg [7:0] idle_cnt;
    reg       dp_valid_d1;

    assign pwr_state = state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= PWR_ACTIVE; idle_cnt <= 8'd0; dp_valid_d1 <= 1'b0;
        end else begin
            dp_valid_d1 <= data_valid;
            case (state)
                PWR_ACTIVE: begin
                    if (!lp_enable || data_valid || wakeup_req) idle_cnt <= 8'd0;
                    else if (idle_cnt >= IDLE_THRESH[7:0]) state <= PWR_SLEEP;
                    else begin
                        idle_cnt <= idle_cnt + 8'd1;
                        if (idle_cnt == 8'd0) state <= PWR_IDLE;
                    end
                end
                PWR_IDLE: begin
                    if (!lp_enable || data_valid || wakeup_req) begin state <= PWR_ACTIVE; idle_cnt <= 8'd0; end
                    else if (idle_cnt >= IDLE_THRESH[7:0]) state <= PWR_SLEEP;
                    else idle_cnt <= idle_cnt + 8'd1;
                end
                PWR_SLEEP: begin
                    if (!lp_enable || data_valid || wakeup_req) begin state <= PWR_ACTIVE; idle_cnt <= 8'd0; end
                end
                default: state <= PWR_ACTIVE;
            endcase
        end
    end

    wire cg_en = !lp_enable || (state != PWR_SLEEP) || data_valid || wakeup_req || dp_valid_d1;
    wire gclk;
    assign gclk_out = gclk;
    icg_cell u_icg (.clk(clk), .en(cg_en), .test_en(test_en), .gclk(gclk));

    reg [DATA_WIDTH-1:0] stage1_data;
    reg                  stage1_valid;

    always @(posedge gclk or negedge rst_n) begin
        if (!rst_n) begin
            stage1_data <= 0; stage1_valid <= 0; data_out <= 0; out_valid <= 0;
        end else begin
            stage1_valid <= data_valid;
            if (data_valid) stage1_data <= data_in ^ {{(DATA_WIDTH-4){1'b0}}, 4'h5};
            out_valid <= stage1_valid;
            if (stage1_valid) data_out <= stage1_data + {{(DATA_WIDTH-1){1'b0}}, 1'b1};
        end
    end
endmodule
