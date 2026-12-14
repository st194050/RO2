`timescale 1ns / 1ps

// Eine Cache-Line = 1 Befehl, Anzahl Lines = 2**LOG_SIZE.
// Adressaufteilung 
//   [31 : LOG_SIZE+2]  Tag  ->  30 - LOG_SIZE Bit
//   [LOG_SIZE+1 : 2]   Index -> LOG_SIZE Bit
//   [1:0]              Byte-Offset-> 2 Bit, immer 0 weil Befehle 4 Byte gross sind




module instr_cache
#(
    parameter LOG_SIZE = 4
)
(
    input  wire        clk,
    input  wire        res,

    // Schnittstelle zwischen Prozessor und Cache
    input  wire        cached_instr_req,    // Anfrage an den Cache
    input  wire [31:0] cached_instr_adr,    // Adresse des angefragten Befehls
    output reg         cached_instr_valid,  // Antwort an den Prozessor, Befehl ist gültig
    output reg  [31:0] cached_instr_read,   // Antwort an den Prozessor, gelesener Befehl

    // Schnittstelle zwischen Cache und Hauptspeicher
    output reg         instr_req,       // Anfrage an den Hauptspeicher
    output reg  [31:0] instr_adr,       // Adresse des angefragten Befehls    
    input  wire        instr_valid,     // Antwort vom Hauptspeicher, Befehl ist gültig
    input  wire [31:0] instr_read       // Antwort vom Hauptspeicher, gelesener Befehl
);

    localparam SIZE  = 2**LOG_SIZE;         // Anzahl Cache Lines
    localparam TAG_W = 30 - LOG_SIZE;       // Tag Breite

    // Aufgabe 5 
    reg [31:0]      lines  [SIZE-1:0];
    reg [TAG_W-1:0] tags   [SIZE-1:0];
    reg [SIZE-1:0]  valids;

    wire                hit;
    wire [LOG_SIZE-1:0] index;
    wire [TAG_W-1:0]    tag;

    assign index = cached_instr_adr[LOG_SIZE+1:2];
    assign tag   = cached_instr_adr[31:LOG_SIZE+2];

    // Asynchrones Lesen der Speicherfelder 
    wire [31:0]      line_data = lines[index];
    wire [TAG_W-1:0] tag_data  = tags[index];

    // Hit -> Prozessor fragt an, Eintrag gueltig und Tag stimmt
    assign hit = cached_instr_req & valids[index] & (tag_data == tag);

    // Aufgabe 6
    // Immer wenn eine Speicheranfrage des Caches vom SoC beantwortet wird, wird das Datenwort mitgeschrieben
    
    always @(posedge clk) begin
        if (res == 1'b1)
            valids <= {SIZE{1'b0}};
        else if (instr_req == 1'b1 && instr_valid == 1'b1) begin
            lines[index]  <= instr_read;
            tags[index]   <= tag;
            valids[index] <= 1'b1;
        end
    end

    // Mealy Automat
    localparam STATES = 2;
    localparam IDLE = 2'b01,   // keine Speicheranfrage offen
               MISS = 2'b10;   // Anfrage an den Hauptspeicher laeuft

    reg [STATES-1:0] state, next_state;

    
    always @(*) begin
        // Defaults -> keine Latches
        cached_instr_valid = 1'b0;
        cached_instr_read  = 32'd0;
        instr_req          = 1'b0;
        instr_adr          = cached_instr_adr;  // Adresse immer durchreichen
        next_state         = IDLE;

        case (state)
            IDLE: begin
                if (cached_instr_req == 1'b1) begin
                    if (hit == 1'b1) begin
                        // Hit -> Befehl sofort aus dem Cache liefern
                        cached_instr_valid = 1'b1;
                        cached_instr_read  = line_data;
                        next_state         = IDLE;
                    end else begin
                        // Miss -> Anfrage an den Speicher starten
                        instr_req  = 1'b1;
                        next_state = MISS;
                    end
                end
            end

            MISS: begin
                // Anfrage halten und Antwort des Speichers durchreichen
                instr_req          = 1'b1;
                cached_instr_valid = instr_valid;
                cached_instr_read  = instr_read;
                next_state         = (instr_valid == 1'b1) ? IDLE : MISS;
            end

            default: next_state = IDLE;
        endcase
    end

    // Zustandsregister
    always @(posedge clk) begin
        if (res == 1'b1) state <= IDLE;
        else             state <= next_state;
    end

endmodule
