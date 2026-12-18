    .section .text.init
    .globl _start

# Origo self-test firmware.
# Memory map used here:
#   0x1000_0000  GPIO LEDs (8-bit)
#   0x1000_0004  UART TX data / ready bit 0
#   0x0000_0700  scratch data (data RAM)
#   0x0000_2C00  stack top
_start:
    li      sp, 0x2C00
    addi    x20, x0, 0x700          # scratch data base
    lui     x19, 0x10000            # MMIO base = 0x1000_0000

    # ---- ALU: register-register ops -------------------------------------
    addi    x5, x0, 5
    addi    x6, x0, -1
    add     x7, x5, x6
    li      x8, 4
    bne     x7, x8, fail

    sub     x7, x5, x6
    li      x8, 6
    bne     x7, x8, fail

    addi    x5, x0, 5
    addi    x6, x0, 3
    and     x7, x5, x6
    li      x8, 1
    bne     x7, x8, fail
    or      x7, x5, x6
    li      x8, 7
    bne     x7, x8, fail
    xor     x7, x5, x6
    li      x8, 6
    bne     x7, x8, fail

    slli    x7, x5, 3
    li      x8, 40
    bne     x7, x8, fail
    srli    x7, x6, 1
    li      x8, 1
    bne     x7, x8, fail

    addi    x5, x0, -1
    addi    x6, x0, 1
    slt     x7, x5, x6
    li      x8, 1
    bne     x7, x8, fail
    sltu    x7, x5, x6
    bne     x7, x0, fail

    # ---- ALU: immediate ops ---------------------------------------------
    addi    x5, x0, 5
    andi    x7, x5, 3
    li      x8, 1
    bne     x7, x8, fail
    ori     x7, x5, 8
    li      x8, 13
    bne     x7, x8, fail
    xori    x7, x5, 7
    li      x8, 2
    bne     x7, x8, fail
    slli    x7, x5, 2
    li      x8, 20
    bne     x7, x8, fail
    srli    x7, x7, 1
    li      x8, 10
    bne     x7, x8, fail
    addi    x5, x0, -8
    srai    x7, x5, 1
    li      x8, -4
    bne     x7, x8, fail
    slti    x7, x5, 0
    li      x8, 1
    bne     x7, x8, fail
    sltiu   x7, x5, 1
    bne     x7, x0, fail

    # ---- LUI / AUIPC ----------------------------------------------------
    lui     x5, 0x12345
    srli    x6, x5, 12
    li      x7, 0x12345
    bne     x6, x7, fail
    auipc   x5, 0
    auipc   x6, 0
    sub     x7, x6, x5
    li      x8, 4
    bne     x7, x8, fail

    # ---- Branches -------------------------------------------------------
    addi    x5, x0, 5
    addi    x6, x0, 5
    beq     x5, x6, 1f
    j       fail
1:
    bne     x5, x6, fail
    addi    x6, x0, 6
    blt     x5, x6, 1f
    j       fail
1:
    bge     x5, x6, fail
    bgeu    x5, x6, fail
    bltu    x6, x5, fail
    bltu    x5, x6, 1f
    j       fail
1:
    addi    x5, x0, -1
    addi    x6, x0, 1
    blt     x5, x6, 1f
    j       fail
1:
    bltu    x5, x6, fail
    bge     x6, x5, 1f
    j       fail
1:
    bgeu    x6, x5, fail

    # ---- JAL / JALR -----------------------------------------------------
    jal     ra, func_add
    li      x8, 42
    bne     a0, x8, fail

    la      x5, func_ret
    jalr    ra, 0(x5)
    li      x8, 0x5A
    bne     a0, x8, fail

    # ---- Loads / stores -------------------------------------------------
    li      x5, 0x11223344
    sw      x5, 0(x20)
    lw      x6, 0(x20)
    bne     x5, x6, fail

    lbu     x6, 0(x20)
    li      x7, 0x44
    bne     x6, x7, fail
    lb      x6, 1(x20)
    li      x7, 0x33
    bne     x6, x7, fail
    lb      x6, 3(x20)
    li      x7, 0x11
    bne     x6, x7, fail

    li      x5, 0x80
    sb      x5, 4(x20)
    lb      x6, 4(x20)
    li      x7, -128
    bne     x6, x7, fail
    lbu     x6, 4(x20)
    li      x7, 128
    bne     x6, x7, fail

    li      x5, 0x1234
    sh      x5, 8(x20)
    lh      x6, 8(x20)
    bne     x5, x6, fail
    lhu     x6, 8(x20)
    bne     x5, x6, fail

    li      x5, 0x8000
    sh      x5, 10(x20)
    lh      x6, 10(x20)
    li      x7, -32768
    bne     x6, x7, fail
    lhu     x6, 10(x20)
    li      x7, 32768
    bne     x6, x7, fail

    # load-use hazard check
    lw      x9, 0(x20)
    addi    x10, x9, 1
    li      x11, 0x11223345
    bne     x10, x11, fail

    # ---- CSR read/write -------------------------------------------------
    li      x5, 0x123
    csrw    mscratch, x5
    csrr    x6, mscratch
    bne     x6, x5, fail

    li      x8, 0x456
    csrrw   x7, mscratch, x8
    bne     x7, x5, fail
    csrr    x6, mscratch
    bne     x6, x8, fail

    csrrwi  x7, mscratch, 7
    bne     x7, x8, fail
    csrr    x6, mscratch
    li      x9, 7
    bne     x6, x9, fail

    # ---- Timer interrupt ------------------------------------------------
    la      x5, timer_handler
    csrw    mtvec, x5
    li      x5, (1 << 11)
    csrw    mie, x5
    li      x5, 8
    csrw    mstatus, x5
    li      x21, 0
wait_irq:
    beq     x21, x0, wait_irq
    csrw    mstatus, x0             # disable interrupts after the test
    csrw    mie, x0

    # ---- UART output and success LED -----------------------------------
    li      a0, 'O'
    jal     ra, putc
    li      a0, 'K'
    jal     ra, putc
    li      a0, 10
    jal     ra, putc

    li      x5, 0xA5
    sw      x5, 0(x19)
halt_ok:
    j       halt_ok

fail:
    li      a0, 'F'
    jal     ra, putc
    li      a0, 'A'
    jal     ra, putc
    li      a0, 'I'
    jal     ra, putc
    li      a0, 'L'
    jal     ra, putc
    li      a0, 10
    jal     ra, putc
    li      x5, 0xEE
    sw      x5, 0(x19)
halt_fail:
    j       halt_fail

# ---- Small helper routines ----------------------------------------------
func_add:
    addi    a0, x0, 42
    ret

func_ret:
    addi    a0, x0, 0x5A
    ret

# a0 = character; polls UART TX ready bit at 0x1000_0004.
putc:
    lw      x6, 4(x19)
    andi    x6, x6, 1
    beq     x6, x0, putc
    sw      a0, 4(x19)
    ret

timer_handler:
    li      x21, 1
    mret

    .section .data
    .align 2
data_word:
    .word 0xDEADBEEF
