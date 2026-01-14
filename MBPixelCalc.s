.section .data
    limit: .double 4.0
    two:   .double 2.0

.section .text
.globl MBPixelCalc

MBPixelCalc:
    pushq %rbp
    movq  %rsp, %rbp
    
    subq  $48, %rsp

    movsd %xmm0, -8(%rbp)
    movsd %xmm1, -16(%rbp)

    movq $0, -24(%rbp)
    movq $0, -32(%rbp)

    movl $0, %eax
    movl $1000, %ecx

    finit

loop_start:

    fldl -24(%rbp)
    fmul %st(0), %st(0)
    fstpl -40(%rbp)

    fldl -32(%rbp)
    fmul %st(0), %st(0)
    fstpl -48(%rbp)

    fldl -40(%rbp)
    faddl -48(%rbp)
    fldl limit
    
    fcomip %st(1)
    
    fstp %st(0)

    jc done

    cmpl %ecx, %eax
    je done

    fldl two
    fmull -24(%rbp)
    fmull -32(%rbp)
    faddl -16(%rbp)

    fstpl -32(%rbp)

    fldl -40(%rbp)
    fsubl -48(%rbp)
    faddl -8(%rbp)
    fstpl -24(%rbp)

    incl %eax
    jmp loop_start

done:

    movq %rbp, %rsp
    popq %rbp
    ret
