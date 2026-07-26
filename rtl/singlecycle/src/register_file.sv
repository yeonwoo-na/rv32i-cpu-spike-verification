`timescale 1ns / 1ps
`define SIMULATION

module register_file (
    input         clk,
    // reg_file은 rst이 없지만 걍 대충 시뮬 상 타이밍 맞추려고.. 
    input         rst,
    input  [ 4:0] i_ra1,
    input  [ 4:0] i_ra2,
    input  [ 4:0] i_wa,
    input         i_we,
    input  [31:0] i_wdata,
    output [31:0] o_rd1,
    output [31:0] o_rd2
);

    logic [31:0] register_file [0:31];

    // 시뮬레이션 할 때만 들어감.
    `ifdef SIMULATION
        initial begin
            for (int i = 0; i < 32; i++) begin
                register_file[i] = 0;
            end
        end
    `endif
    
    always_ff @( posedge clk ) begin
        if((!rst)&&(i_we)&&(i_wa != 5'b0)) register_file[i_wa] <= i_wdata;
    end
    
    assign o_rd1 = (i_ra1 != 0) ? register_file[i_ra1] : 32'b0;
    assign o_rd2 = (i_ra2 != 0) ? register_file[i_ra2] : 32'b0;
endmodule
