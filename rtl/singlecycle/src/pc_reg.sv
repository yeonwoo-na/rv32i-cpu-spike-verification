`timescale 1ns / 1ps

module pc_reg (
    input               clk,
    input               rst,
    input  logic [31:0] i_pc_next,
    output logic [31:0] o_pc_data
);
    always_ff @(posedge clk, posedge rst) begin
        if (rst) o_pc_data <= 32'h8000_0000;
        else o_pc_data <= i_pc_next;
    end
endmodule
