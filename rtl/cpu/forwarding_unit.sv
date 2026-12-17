`timescale 1ns / 1ps

module forwarding_unit (
    input  logic [4:0] ex_rs1_addr, // Şu an ALU'da olan komutun 1. verisi
    input  logic [4:0] ex_rs2_addr, // Şu an ALU'da olan komutun 2. verisi
    
    input  logic       mem_reg_write,
    input  logic [4:0] mem_rd_addr, // Bir adım öndeki komutun hedefi
    
    input  logic       wb_reg_write,
    input  logic [4:0] wb_rd_addr,  // İki adım öndeki komutun hedefi
    
    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);

    // A Bacağı (RS1) için Yönlendirme
    always_comb begin
        // Eğer bir adım öndeki komut (MEM), benim okumaya çalıştığım çekmeceye (ex_rs1) veri yazacaksa:
        if (mem_reg_write && (mem_rd_addr != 5'b0) && (mem_rd_addr == ex_rs1_addr))
            forward_a = 2'b10; // ALU sonucunu havada kap! (MEM istasyonundan çek)
            
        // Eğer iki adım öndeki komut (WB), benim okumaya çalıştığım çekmeceye veri yazacaksa:
        else if (wb_reg_write && (wb_rd_addr != 5'b0) && (wb_rd_addr == ex_rs1_addr))
            forward_a = 2'b01; // Çekmeceye yazılmak üzere olan veriyi kap! (WB istasyonundan çek)
            
        else
            forward_a = 2'b00; // Hata yok, normal çekmeceden gelen eski veriyi kullan
    end

    // B Bacağı (RS2) için Yönlendirme
    always_comb begin
        if (mem_reg_write && (mem_rd_addr != 5'b0) && (mem_rd_addr == ex_rs2_addr))
            forward_b = 2'b10;
        else if (wb_reg_write && (wb_rd_addr != 5'b0) && (wb_rd_addr == ex_rs2_addr))
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end

endmodule