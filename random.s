.intel_syntax noprefix

.extern grid_size
.extern grid
.extern seed
.extern set_cell

.section .text

.global prefill_grid
.type prefill_grid, @function
# Fill the grid with a random pattern.
#
# Registers Used:
# ebx   - Column index (x)
# r12d  - Row index (y)
prefill_grid:
    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.Lcol_loop:
    # while (ebx > 0)
    test ebx, ebx
    jz .Ldone # Column loop over, exit loop.
    dec ebx

    mov r12d, DWORD PTR [rip + grid_size]

.Lrow_loop:
    # while (r12d > 0)
    test r12d, r12d
    jz .Lcol_loop # Row loop over, continue column loop.
    dec r12d

    # Fill eax with a 'random' value.
    call xor_shift_random
    and eax, 1 # Reduce eax to 0 or 1.

    # Set the current cell (ebx, r12d) to the 'random' value in eax.
    mov edi, ebx
    mov esi, r12d
    mov edx, eax
    mov rcx, [rip + grid]
    call set_cell

    jmp .Lrow_loop # Continue row loop.

.Ldone:
    add rsp, 8
    pop r12
    pop rbx
    ret

.size prefill_grid, .-prefill_grid

.type xor_shift_random, @function
# Uses XOR shift 32 algorithm to create a PRNG.
# https://en.wikipedia.org/wiki/Xorshift
#
# Returns:
# eax   - 32-bit pseudo-random value
xor_shift_random:
    # rax - return

    # load static random value
    mov eax, [rip + seed]

    mov ecx, eax
    shl ecx, 13
    xor eax, ecx

    mov ecx, eax
    shr ecx, 17
    xor eax, ecx

    mov ecx, eax
    shl ecx, 5
    xor eax, ecx

    # Save state for next call.
    mov [rip + seed], eax

    ret
.size xor_shift_random, .-xor_shift_random

.section .note.GNU-stack,"",@progbits
