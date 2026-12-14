
main:
    # Register absichtlich mit random werten belegen, mult darf sich auf nichts verlassen
    li   t0, 0xDEFFBAEE
    li   t1, 0x12345678
    li   t2, 0xDDEFEFBA
    li   t3, 0xF00DBFAA
    addi a3, x0, 1          # Test 1
    li   a1, 7
    li   a2, 3
    jal  ra, mult
    li   t3, 21
    bne  a0, t3, fail
    addi a3, x0, 2          # Test 2
    li   a1, -7
    li   a2, 3
    jal  ra, mult
    li   t3, -21
    bne  a0, t3, fail
    addi a3, x0, 3          # Test 3
    li   a1, 7
    li   a2, -3
    jal  ra, mult
    li   t3, -21
    bne  a0, t3, fail
    addi a3, x0, 4          # Test 4
    li   a1, -7
    li   a2, -3
    jal  ra, mult
    li   t3, 21
    bne  a0, t3, fail
    addi a3, x0, 5          # Test 5
    li   a1, 0
    li   a2, 12345
    jal  ra, mult
    li   t3, 0
    bne  a0, t3, fail


    addi a3, x0, 6          # Test 6
    li   a1, 0x100          # mult_loop 7 befehle laeuft 9 Runden
    li   a2, 0x100          # -> ab Runde 2 nur noch Hits
    jal  ra, mult
    li   t3, 0x10000        # 0x100 * 0x100 = 0x10000
    bne  a0, t3, fail

    addi a3, x0, 7          # Test 7
    addi s0, x0, 0          # Zaehler = 0
    addi s1, x0, 0          # Summe   = 0
    addi s2, x0, 0x10       # 0x10 Durchlaeufe
call_loop:                  # Summe += mult(0x10, 0x10) = 0x100
    addi s0, s0, 1
    li   a1, 0x10
    li   a2, 0x10
    jal  ra, mult           
    add  s1, s1, a0
    bne  s0, s2, call_loop
    li   t3, 0x1000         # 0x10 * 0x100 = 0x1000
    bne  s1, t3, fail

    addi a3, x0, 8          # Test 8
    addi s0, x0, 0
    addi s2, x0, 0x20
short_loop:
    addi s0, s0, 1
    bne  s0, s2, short_loop
    li   t3, 0x20           # Zaehler muss bei 0x20 stehen
    bne  s0, t3, fail

    addi a3, x0, 9          # Test 9
    addi s0, x0, 0          # groesser als ein Cache mit 16 Lines
    addi s1, x0, 0          
    addi s2, x0, 4          # 4 Durchlaeufe
long_loop:
    addi s0, s0, 1
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    addi s1, s1, 0x100
    bne  s0, s2, long_loop
    li   t3, 0x4000         # 4 Runden * 16 * 0x100 = 0x4000
    bne  s1, t3, fail
    
pass:
    addi t6, x0, 1          # x31 = 1  -> alle Tests bestanden 
    jal  x0, pass
fail:
    addi t6, x0, -1         # x31 = -1 -> Fehler, a3 (x13) = Nummer des fehlgeschlagenen Tests
    jal  x0, fail


mult:
    addi a0, x0, 0          # Ergebnis = 0 Register sind NICHT initialisiert
    xor  t0, a1, a2         # Bit 31 von t0 = Vorzeichen des Ergebnisses
    addi t1, a1, 0
    bge  t1, x0, mult_a1_pos
    sub  t1, x0, t1         # t1 = |a1|
mult_a1_pos:
    addi t2, a2, 0
    bge  t2, x0, mult_a2_pos
    sub  t2, x0, t2         # t2 = |a2|
mult_a2_pos:
    bgeu t1, t2, mult_loop  # Multiplikator t2 soll die kleinere Zahl sein -> weniger Runden
    addi t3, t1, 0
    addi t1, t2, 0
    addi t2, t3, 0
mult_loop:
    beq  t2, x0, mult_sign  # Multiplikator verbraucht -> fertig
    andi t3, t2, 1          # niedrigstes Bit des Multiplikators
    beq  t3, x0, mult_skip
    add  a0, a0, t1         # Bit gesetzt: Multiplikand aufaddieren
mult_skip:
    slli t1, t1, 1          # Multiplikand * 2
    srli t2, t2, 1          # logisches Schieben: nach hoechstens 32 Runden ist t2 = 0
    jal  x0, mult_loop
mult_sign:
    bge  t0, x0, mult_done  # Ergebnis positiv -> fertig
    sub  a0, x0, a0         # sonst Ergebnis negieren
mult_done:
    jalr x0, ra, 0          # return
