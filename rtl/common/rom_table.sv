`timescale 1ns / 1ps

module rom_table(
    input  logic [31:0] i_instr_addr,
    output logic [31:0] o_instr_data
);

    localparam logic [31:0] CODE_BASE = 32'h8000_0000;
    localparam int ROM_DEPTH = 2048; // 8 KB / 4 B

    logic [31:0] rom [0:ROM_DEPTH-1];
    string program_mem;
    integer i;

    wire rom_hit = (i_instr_addr >= CODE_BASE) &&
                   (i_instr_addr <  CODE_BASE + ROM_DEPTH*4);
    wire [31:0] rom_idx = (i_instr_addr - CODE_BASE) >> 2;

    initial begin
        if (!$value$plusargs("PROGRAM_MEM=%s", program_mem)) begin
            program_mem = "program.mem";
        end

        for (i = 0; i < ROM_DEPTH; i = i + 1) begin
            rom[i] = 32'h00000013; // NOP
        end

        $display("[rom_table] loading %s", program_mem);
        $readmemh(program_mem, rom);
    end

    always_comb begin
        if (rom_hit) o_instr_data = rom[rom_idx];
        else         o_instr_data = 32'h00000013;
    end

endmodule
