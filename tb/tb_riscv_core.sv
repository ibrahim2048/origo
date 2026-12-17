`timescale 1ns / 1ps

module tb_riscv_core();

    logic clk;
    logic reset;
    logic [7:0] leds;

    // SADECE SOC ÇAĞRILACAK (Çıplak riscv_core silindi)
    // Yeni eklediğimiz uart_tx_pin'i simülasyonda boşta bırakıyoruz
    soc u_soc (
        .clk(clk),
        .reset(reset),
        .leds(leds),
        .uart_tx_pin() // <-- YENİ: Hata vermemesi için boş bağladık
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        #10;
        reset = 0;

        // Sistemin diğer başlangıç ayarları...
        $monitor("Zaman: %0t | LED'lere Giden Sinyal Degisti -> Binary: %8b | Sayi: %0d", $time, leds, leds);

        // YENİ: Sisteme harfleri yollaması ve kesmeleri işlemesi için devasa bir süre tanı
        #1000000;
        
        // Süre dolduğunda simülasyonun fişini çek
        $finish;
    end

endmodule