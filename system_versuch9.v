`timescale 1ns / 1ps

module system (
    input  wire       BOARD_CLK,
    input  wire       BOARD_RESN,

    output wire [3:0] BOARD_LED,
    output wire [2:0] BOARD_LED_RGB0,
    output wire [2:0] BOARD_LED_RGB1,

    input  wire [3:0] BOARD_BUTTON,
    input  wire [3:0] BOARD_SWITCH,

    output wire       BOARD_VGA_HSYNC,
    output wire       BOARD_VGA_VSYNC,
    output wire [3:0] BOARD_VGA_R,
    output wire [3:0] BOARD_VGA_G,
    output wire [3:0] BOARD_VGA_B,

    input  wire       BOARD_UART_RX,
    output wire       BOARD_UART_TX
);


    // Takt: In der Simulation erzeugen wir ihn selbst (100 MHz, also
    // 10 ns Periode), auf dem Board kommt er vom Oszillator.
  
    reg clk;
    

`ifdef XILINX_SIMULATOR
    // Nur für die Simulation in XSim
    initial
    begin
        clk = 0;
        
    end
    always
        #5 clk = ~clk;
`else
    always @(BOARD_CLK)
        clk = BOARD_CLK;
`endif

 
    // Leitungen zwischen SoC und Prozessor
  
    wire        cpu_clk;
    wire        cpu_res;

    wire        instr_req;
    wire        instr_valid;
    wire [31:0] instr_adr;
    wire [31:0] instr_read;

    wire        data_req;
    wire        data_valid;
    wire        data_write_enable;
    wire [31:0] data_adr;
    wire [31:0] data_write;
    wire [31:0] data_read;

    // Befehlsschnittstelle zwischen Prozessor und Cache
    wire        cpu_instr_req;
    wire        cpu_instr_valid;
    wire [31:0] cpu_instr_adr;
    wire [31:0] cpu_instr_read;

    wire        irq;
    wire [4:0]  irq_id;
    wire        irq_ack;
    wire [4:0]  irq_ack_id;

    // EduSoC

    edusoc_basic soc (
        .BOARD_CLK       (clk),            // das Signal clk von oben
        .BOARD_RESN      (BOARD_RESN),

        .BOARD_LED       (BOARD_LED),
        .BOARD_LED_RGB0  (BOARD_LED_RGB0),
        .BOARD_LED_RGB1  (BOARD_LED_RGB1),
        .BOARD_BUTTON    (BOARD_BUTTON),
        .BOARD_SWITCH    (BOARD_SWITCH),

        .BOARD_VGA_HSYNC (BOARD_VGA_HSYNC),
        .BOARD_VGA_VSYNC (BOARD_VGA_VSYNC),
        .BOARD_VGA_R     (BOARD_VGA_R),
        .BOARD_VGA_G     (BOARD_VGA_G),
        .BOARD_VGA_B     (BOARD_VGA_B),
        .BOARD_UART_RX   (BOARD_UART_RX),
        .BOARD_UART_TX   (BOARD_UART_TX),

        .CPU_CLK         (cpu_clk),
        .CPU_RES         (cpu_res),

        .INSTR_REQ       (instr_req),
        .INSTR_VALID     (instr_valid),
        .INSTR_ADDR      (instr_adr),
        .INSTR_RDATA     (instr_read),

        .DATA_REQ        (data_req),
        .DATA_VALID      (data_valid),
        .DATA_WE         (data_write_enable),
        .DATA_BE         (4'b1111),        // vorerst immer ganze Worte
        .DATA_ADDR       (data_adr),
        .DATA_WDATA      (data_write),
        .DATA_RDATA      (data_read),

        .IRQ             (irq),
        .IRQ_ID          (irq_id),
        .IRQ_ACK         (irq_ack),
        .IRQ_ACK_ID      (irq_ack_id)
    );

  
    // Befehlscache 
    // laeuft mit Takt und Reset des Prozessors
    // fuer aufgabe 14 3 verschiedene werte für LOG_SIZE ausprobieren 
    instr_cache #(
        .LOG_SIZE(6)
    ) icache (
        .clk                (cpu_clk),
        .res                (cpu_res),

        .cached_instr_req   (cpu_instr_req),
        .cached_instr_adr   (cpu_instr_adr),
        .cached_instr_valid (cpu_instr_valid),
        .cached_instr_read  (cpu_instr_read),

        .instr_req          (instr_req),
        .instr_adr          (instr_adr),
        .instr_valid        (instr_valid),
        .instr_read         (instr_read)
    );

    // Prozessor
    
    proc cpu (
        .clk               (cpu_clk),
        .res               (cpu_res),

        .instr_read        (cpu_instr_read),   // ueber den Cache
        .instr_adr         (cpu_instr_adr),
        .instr_req         (cpu_instr_req),
        .instr_valid       (cpu_instr_valid),

        .data_read         (data_read),
        .data_write        (data_write),
        .data_adr          (data_adr),
        .data_req          (data_req),
        .data_valid        (data_valid),
        .data_write_enable (data_write_enable),
        .data_be           (),             // bleibt offen, DATA_BE ist beim SoC fest auf 4'b1111

        .irq               (irq),
        .irq_id            (irq_id),
        .irq_ack           (irq_ack),
        .irq_ack_id        (irq_ack_id)
    );
    
    

endmodule
