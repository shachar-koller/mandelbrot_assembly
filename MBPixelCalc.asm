.section .data
    limit: .double 4.0      // The escape threshold (2^2)
    two:   .double 2.0      // Constant for calculating 2xy

.section .text
.globl MBPixelCalc

MBPixelCalc:

    // 1. Setup Stack Frame
    pushq %rbp
    movq  %rsp, %rbp
    
    // Allocate space for local variables
    // We need space for: x0, y0, cur_x, cur_y, x_sq, y_sq
    // 6 doubles * 8 bytes = 48 bytes.
    // Stack is 16-byte aligned here, subtracting 48 keeps 16-byte alignment.
    subq  $48, %rsp

    // --------------------------------------------------------
    // 2. Variable Initialization
    // --------------------------------------------------------
    
    // Store arguments (passed in XMM0, XMM1) to stack
    // rbp-8:  x0
    // rbp-16: y0
    movsd %xmm0, -8(%rbp)
    movsd %xmm1, -16(%rbp)

    // Initialize cur_x and cur_y to 0.0
    // rbp-24: cur_x
    // rbp-32: cur_y
    movq $0, -24(%rbp)      // integer 0 fits into double 0.0 representation
    movq $0, -32(%rbp)

    // Initialize Loop Counter
    movl $0, %eax           // eax = iteration count
    movl $1000, %ecx        // ecx = max_iterations (using 1000 as standard)

    // Initialize FPU
    finit

loop_start:
    // --------------------------------------------------------
    // 3. Math: Calculate x^2 and y^2
    // --------------------------------------------------------
    
    // Calculate x^2
    fldl -24(%rbp)          // Load cur_x
    fmul %st(0), %st(0)     // st(0) = cur_x * cur_x
    fstpl -40(%rbp)         // Store to x_sq, pop stack

    // Calculate y^2
    fldl -32(%rbp)          // Load cur_y
    fmul %st(0), %st(0)     // st(0) = cur_y * cur_y
    fstpl -48(%rbp)         // Store to y_sq, pop stack

    // --------------------------------------------------------
    // 4. Check Escape Condition: x^2 + y^2 > 4.0
    // --------------------------------------------------------
    fldl -40(%rbp)          // Load x_sq
    faddl -48(%rbp)         // Add y_sq
    fldl limit              // Load limit (4.0)
    
    // Compare limit (st0) vs sum (st1)
    // We use fcomip to compare and POP the limit off the stack
    fcomip %st(1)           
    
    // Now st(0) contains the sum (garbage for us now). 
    // We must clean it up.
    fstp %st(0)             // Pop the sum off. Stack is now empty.

    // fcomip sets CPU flags (ZF, PF, CF).
    // If limit < sum (meaning sum > 4.0), we escape.
    // This manifests as Carry Flag (CF) = 1 (since st0 < st1 is treated like "borrow")
    jc done                 // Jump if Carry (Limit < Sum)

    // Check Max Iterations
    cmpl %ecx, %eax
    je done

    // --------------------------------------------------------
    // 5. Calculate Iteration Values
    // New Y = 2 * x * y + y0
    // New X = x^2 - y^2 + x0
    // --------------------------------------------------------

    // --- Update Y ---
    fldl two                // Load 2.0
    fmull -24(%rbp)         // * cur_x
    fmull -32(%rbp)         // * cur_y
    faddl -16(%rbp)         // + y0
    // Note: We cannot store to cur_y yet if we needed the old cur_y for X calculation.
    // However, X calculation uses x^2 and y^2 (which are already saved).
    // So we can update cur_y safely.
    fstpl -32(%rbp)         // Store new Y, pop

    // --- Update X ---
    fldl -40(%rbp)          // Load x_sq
    fsubl -48(%rbp)         // - y_sq
    faddl -8(%rbp)          // + x0
    fstpl -24(%rbp)         // Store new X, pop

    // --------------------------------------------------------
    // 6. Loop Maintenance
    // --------------------------------------------------------
    incl %eax               // Increment iteration counter
    jmp loop_start

done:
    // Return value is already in %eax
    
    // Clean Stack
    movq %rbp, %rsp
    popq %rbp
    ret
