`timescale 1ns / 1ps

// Minimal machine-mode CSR file: mstatus, mie, mtvec, mepc, mcause, mscratch.
// Supports interrupt entry from ext_irq and MRET.
module csr (
    input  logic        clk,
    input  logic        reset,

    input  logic        ext_irq,
    input  logic [31:0] current_pc,

    input  logic [11:0] addr,
    input  logic [31:0] wdata,
    input  logic        we,

    input  logic        trap_ack,
    input  logic        mret,

    output logic [31:0] rdata,
    output logic        irq_req,
    output logic [31:0] trap_addr,
    output logic [31:0] return_pc
);
    logic [31:0] mstatus;
    logic [31:0] mie;
    logic [31:0] mtvec;
    logic [31:0] mepc;
    logic [31:0] mcause;
    logic [31:0] mscratch;

    // Machine external interrupt (cause 11) is delivered when both the global
    // MIE bit (mstatus[3]) and the external interrupt enable (mie[11]) are set.
    assign irq_req   = ext_irq & mstatus[3] & mie[11];
    assign trap_addr = mtvec;
    assign return_pc = mepc;

    always_comb begin
        case (addr)
            12'h300: rdata = mstatus;
            12'h304: rdata = mie;
            12'h305: rdata = mtvec;
            12'h340: rdata = mscratch;
            12'h341: rdata = mepc;
            12'h342: rdata = mcause;
            default: rdata = 32'd0;
        endcase
    end

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            mstatus  <= 32'd0;
            mie      <= 32'd0;
            mtvec    <= 32'd0;
            mepc     <= 32'd0;
            mcause   <= 32'd0;
            mscratch <= 32'd0;
        end else begin
            if (trap_ack) begin
                mepc         <= current_pc;
                mcause       <= 32'h8000_000B; // machine external interrupt
                mstatus[3]   <= 1'b0;
            end else if (mret) begin
                mstatus[3]   <= 1'b1;
            end else if (we) begin
                case (addr)
                    12'h300: mstatus  <= wdata;
                    12'h304: mie      <= wdata;
                    12'h305: mtvec    <= wdata;
                    12'h340: mscratch <= wdata;
                    12'h341: mepc     <= wdata;
                    12'h342: mcause   <= wdata;
                    default: ;
                endcase
            end
        end
    end
endmodule
