`timescale 1ns / 1ps

module mux2x1(
input [31:0] i_a,
input [31:0] i_b,
input i_sel,
output logic [31:0] o_mux_data
    );


always_comb begin
    o_mux_data = i_a;
    if (i_sel) o_mux_data = i_b;
end

endmodule
