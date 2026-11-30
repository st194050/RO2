
# Timer-Interrupt-Test, kombiniert mit dem Hauptprogramm aus Aufgabe 3.
# Voraussetzung: RV32-Machine-Traps (mtvec/mie/mstatus/mcause/mepc/mret).
#
# EduSoC:
#   Timer-Interrupt-ID = 11
#   SOCCON_INT_EN SET  = 0x1B000014
#   TIMER_PERIOD_0    = 0x1B002020 (Schreiben setzt den Timerzaehler zurueck)
#   TIMER_CONTROL_0 SET = 0x1B002004 (Bit 0 ENABLE, Bit 2 INT_EN)
#
# Die ISR verwendet nur x5, x6 und x30, die das Hauptprogramm nicht benutzt.
# x30 dient als IRQ-Flag; dadurch braucht die ISR keinen Stack.

start:
    auipc x20, 0               # x20 = Programmanfang

    addi  x30, x0, 0           # IRQ-Flag loeschen; x30 ist ISR-reserviert

    # Trap-Vektor und Machine-External-Interrupt freischalten.
    la    t0, irq_handler
    csrw  mtvec, t0
    li    t0, 0x800             # mie.MEIE (Interrupt-Ursache 11)
    csrw  mie, t0               # Nur Machine-External-Interrupt freigeben

    # Timer konfigurieren. Periode zuerst setzen, dann Timer starten.
    li    t0, 0x1B002020
    li    t1, 500               # 500 Takte = 20 us bei 40 ns/Takt
    sw    t1, 0(t0)

    li    t0, 0x1B002004        # TIMER_CONTROL_0 SET
    li    t1, 0x5               # ENABLE | INT_EN, periodisch
    sw    t1, 0(t0)

    li    t0, 0x1B000014        # SOCCON_INT_EN SET
    li    t1, 0x800             # Timer-ID 11
    sw    t1, 0(t0)

    li    t0, 8                 # mstatus.MIE
    csrs  mstatus, t0

    addi  x1, x0, 12            # x1 = 12
    addi  x2, x0, 5             # x2 = 5
    addi  x3, x0, -8            # x3 = -8 = 0xFFFFFFF8

# R-Type
    add   x4, x1, x2            # 12 + 5 = 17
    addi  x28, x0, 17
    bne   x4, x28, fail
    sub   x4, x1, x2            # 12 - 5 = 7
    addi  x28, x0, 7
    bne   x4, x28, fail
    sll   x4, x1, x2            # 12 << 5 = 384
    addi  x28, x0, 384
    bne   x4, x28, fail
    slt   x4, x3, x1            # -8 < 12 -> 1
    addi  x28, x0, 1
    bne   x4, x28, fail
    sltu  x4, x3, x1            # unsigned: 0xFFFFFFF8 < 12 -> 0
    bne   x4, x0, fail
    xor   x4, x1, x2            # 12 ^ 5 = 9
    addi  x28, x0, 9
    bne   x4, x28, fail
    srl   x4, x3, x2            # 0xFFFFFFF8 >> 5 = 0x07FFFFFF
    lui   x28, 0x08000
    addi  x28, x28, -1
    bne   x4, x28, fail
    sra   x4, x3, x2            # -8 >> 5 = -1
    addi  x28, x0, -1
    bne   x4, x28, fail
    or    x4, x1, x2            # 12 | 5 = 13
    addi  x28, x0, 13
    bne   x4, x28, fail
    and   x4, x1, x2            # 12 & 5 = 4
    addi  x28, x0, 4
    bne   x4, x28, fail

# I-Type (ALU)
    addi  x4, x1, -2            # 12 - 2 = 10
    addi  x28, x0, 10
    bne   x4, x28, fail
    slti  x4, x3, 0             # -8 < 0 -> 1
    addi  x28, x0, 1
    bne   x4, x28, fail
    sltiu x4, x3, 1             # unsigned: 0xFFFFFFF8 < 1 -> 0
    bne   x4, x0, fail
    xori  x4, x1, 10            # 12 ^ 10 = 6
    addi  x28, x0, 6
    bne   x4, x28, fail
    ori   x4, x1, 3             # 12 | 3 = 15
    addi  x28, x0, 15
    bne   x4, x28, fail
    andi  x4, x1, 4             # 12 & 4 = 4
    addi  x28, x0, 4
    bne   x4, x28, fail
    slli  x4, x2, 4             # 5 << 4 = 80
    addi  x28, x0, 80
    bne   x4, x28, fail
    srli  x4, x3, 28            # 0xFFFFFFF8 >> 28 = 0xF
    addi  x28, x0, 15
    bne   x4, x28, fail
    srai  x4, x3, 2             # -8 >> 2 = -2
    addi  x28, x0, -2
    bne   x4, x28, fail

# LUI / AUIPC
    lui   x4, 0x00007           # x4 = 0x7000
    srli  x4, x4, 12            # x4 = 7
    addi  x28, x0, 7
    bne   x4, x28, fail
    auipc x14, 0                # x14 = eigene Adresse
    auipc x15, 0                # x15 = x14 + 4
    sub   x4, x15, x14
    addi  x28, x0, 4
    bne   x4, x28, fail

# SW / LW
    addi  x21, x20, 1024        # x21 = Datenbereich start+0x400
    sw    x1, 0(x21)
    sw    x3, 4(x21)
    addi  x22, x21, 16
    sw    x2, -8(x22)           # negativer Offset; schreibt nach x21+8
    lw    x4, 0(x21)
    addi  x28, x0, 12
    bne   x4, x28, fail
    lw    x4, 4(x21)
    addi  x28, x0, -8
    bne   x4, x28, fail
    lw    x4, -8(x22)
    addi  x28, x0, 5
    bne   x4, x28, fail

# Branches: genommen und nicht genommen
    beq   x1, x1, b1
    jal   x0, fail
b1: beq   x1, x2, fail
    bne   x1, x2, b2
    jal   x0, fail
b2: bne   x1, x1, fail
    blt   x3, x1, b3
    jal   x0, fail
b3: blt   x1, x3, fail
    bge   x1, x3, b4
    jal   x0, fail
b4: bge   x3, x1, fail
    bltu  x1, x3, b5
    jal   x0, fail
b5: bltu  x3, x1, fail
    bgeu  x3, x1, b6
    jal   x0, fail
b6: bgeu  x1, x3, fail

# JAL / JALR
    jal   x17, func
    auipc x18, 0                # Rueckkehrpunkt = x17
    jal   x0, after_func
func:
    addi  x27, x0, 42
    jalr  x0, 0(x17)
after_func:
    bne   x17, x18, fail
    addi  x28, x0, 42
    bne   x27, x28, fail

    auipc x19, 0                # x19 = P
    jalr  x29, 13(x19)          # Ziel (P+13)&~1 = P+12, Link = P+8
    jal   x0, fail
    sub   x4, x29, x19
    addi  x28, x0, 8
    bne   x4, x28, fail

    # Auf den ersten Timer-Interrupt warten und pruefen, dass die ISR lief.
wait_for_irq:
    beq   x30, x0, wait_for_irq

    addi  x31, x0, 1            # alle Tests bestanden und IRQ empfangen
    jal   x0, done
fail:
    addi  x31, x0, -1
done:
    jal   x0, done

# Machine-External-Interrupt handler fuer Timer-ID 11.
irq_handler:
    # x5/x6 sind ISR-Temporaries, x30 bleibt als Flag gesetzt.
    csrr  x5, mcause
    li    x6, 0x8000000B         # Machine-External-Interrupt, cause 11
    bne   x5, x6, irq_unexpected

    # Timer- und SoC-Interruptstatus separat ueber ihre CLEAR-Aliase quittieren.
    li    x5, 0x1B0020F8        # TIMER_INT_STATUS CLEAR
    li    x6, 1                 # Timer 0: Bit 0
    sw    x6, 0(x5)
    li    x5, 0x1B000028        # SOCCON_INT_FLAGS CLEAR
    li    x6, 0x800             # Timer-Interrupt-ID 11
    sw    x6, 0(x5)

    addi  x30, x0, 1           # IRQ nachweisen, ohne Testregister zu veraendern
    mret

irq_unexpected:
    li    x31, -1
irq_halt:
    jal   x0, irq_halt
