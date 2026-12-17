`timescale 1ns / 1ps

// AXI4-Lite Standard Otoyol Paketi (Kablo Demeti)
interface axi4_lite_if #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
)(

    input logic clk
);
    // 1. Yazma Adresi Kanalı (AW)
    logic [ADDR_WIDTH-1:0] awaddr;
    logic                  awvalid;
    logic                  awready;

    // 2. Yazma Verisi Kanalı (W)
    logic [DATA_WIDTH-1:0] wdata;
    logic [3:0]            wstrb;   // 32-bit'in hangi byte'ları yazılacak? (Strobe)
    logic                  wvalid;
    logic                  wready;

    // 3. Yazma Cevap Kanalı (B)
    logic [1:0]            bresp;   // 00: Başarılı, 10/11: Hata
    logic                  bvalid;
    logic                  bready;

    // 4. Okuma Adresi Kanalı (AR)
    logic [ADDR_WIDTH-1:0] araddr;
    logic                  arvalid;
    logic                  arready;

    // 5. Okuma Verisi Kanalı (R)
    logic [DATA_WIDTH-1:0] rdata;
    logic [1:0]            rresp;
    logic                  rvalid;
    logic                  rready;

    // İşlemci (Master) bu kabloların hangisine veri yazar, hangisinden okur?
    modport master (
        output awaddr, awvalid, wdata, wstrb, wvalid, bready, araddr, arvalid, rready,
        input  awready, wready, bresp, bvalid, arready, rdata, rresp, rvalid
    );

    // Çevre Birimleri (Slave - RAM, UART, GPIO) bu kabloların hangisine veri yazar, hangisinden okur?
    modport slave (
        input  awaddr, awvalid, wdata, wstrb, wvalid, bready, araddr, arvalid, rready,
        output awready, wready, bresp, bvalid, arready, rdata, rresp, rvalid
    );

endinterface