.text
vec_table:
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr
    j isr

isr:
    addi t6, t6, 1             # x31 (t6) zaehlt die Interrupts hoch

    # 1) Zuerst Timer-Status von Timer 0 loeschen (TIMER_INT_STATUS, CLEAR)
    li   t5, 0x1B0020F8
    li   t4, 1
    sw   t4, 0(t5)

    # 2) Danach Interrupt-Flag 11 im SoC loeschen (SOCCON_INT_FLAGS, CLEAR)
    li   t5, 0x1B000028
    li   t4, 0x800
    sw   t4, 0(t5)

    mret                       # Ruecksprung aus der ISR ins Hauptprogramm
