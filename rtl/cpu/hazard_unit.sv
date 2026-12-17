`timescale 1ns / 1ps

module hazard_unit (
    input  logic [4:0] id_rs1_addr,
    input  logic [4:0] id_rs2_addr,
    input  logic       ex_mem_to_reg,   // EX istasyonundaki komut RAM'den veri okuyacak mı? (LOAD)
    input  logic [4:0] ex_rd_addr,      // EX istasyonundaki komutun hedef çekmecesi
    input  logic       mem_take_branch, // Zıplama (Branch/Jump) gerçekleşti mi?

    output logic       stall,           // Fetch ve Decode'u dondur
    output logic       flush_if_id,     // Fetch-Decode duvarını temizle
    output logic       flush_id_ex      // Decode-Execute duvarını temizle
);

    always_comb begin
        // 1. YÜKLEME TEHLİKESİ (Load-Use Hazard)
        // Eğer EX aşamasındaki komut bir Load komutuysa (mem_to_reg = 1) 
        // VE onun hedef çekmecesi, bizim şu an okuyacağımız çekmecelerden biriyse:
        if (ex_mem_to_reg && (ex_rd_addr != 5'b0) && 
           ((ex_rd_addr == id_rs1_addr) || (ex_rd_addr == id_rs2_addr))) begin
            stall       = 1'b1; // Motoru 1 vuruş durdur!
            flush_id_ex = 1'b1; // ALU'ya çöp gitmesin diye araya 1 boşluk (Bubble/NOP) at
            flush_if_id = 1'b0;
        end 
        // 2. KONTROL TEHLİKESİ (Control Hazard / Zıplama)
        // Eğer işlemci aniden zıplama kararı aldıysa, arkadan giren yanlış komutların sifonunu çek!
        else if (mem_take_branch) begin
            stall       = 1'b0;
            flush_if_id = 1'b1;
            flush_id_ex = 1'b1;
        end 
        // NORMAL DURUM (Tehlike Yok)
        else begin
            stall       = 1'b0;
            flush_if_id = 1'b0;
            flush_id_ex = 1'b0;
        end
    end

endmodule