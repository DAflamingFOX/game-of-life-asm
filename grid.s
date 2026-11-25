.intel_syntax noprefix

.include "constants.inc"

.extern grid
.extern next_grid
.extern grid_size

.section .rodata

allocation_error:
    .asciz  "Memory allocation failed."

.section .text

.global alloc_grids
.type alloc_grids, @function
# Allocate memory for the grid and next_grid byte arrays.
# This function does NOT free memory if an error occurs.
#
# Returns:
# rax   - zero if successful, non-zero otherwise.
alloc_grids:
    push rbx
    # Stack is already 16-byte aligned.

    # Calculate ceil(grid_size^2 / 8).
    mov eax, DWORD PTR [rip + grid_size]
    imul rax, rax
    add rax, 7
    shr rax, 3

    mov rbx, rax # Store byte count to allocate.

    # calloc grid
    mov rdi, rbx
    mov esi, 1
    call calloc

    # Check allocation was successful
    test rax, rax
    jz .Lerr

    # Store pointer
    mov [rip + grid], rax

    # calloc next_grid
    mov rdi, rbx
    mov rsi, 1
    call calloc

    # Check allocation was successful
    test rax, rax
    jz .Lerr

    # Store pointer
    mov [rip + next_grid], rax

    xor eax, eax # return zero to indicate successful allocation.
    jmp .Ldone

.Lerr:
    # Print error message.
    lea rdi, [rip + allocation_error]
    call puts

    mov eax, EXIT_ALLOC_ERROR # Non-zero exit code to indicate unsuccessful allocation.

.Ldone:
    # Stack is already 16-byte aligned.
    pop rbx
    ret
.size alloc_grids, .-alloc_grids

.global get_cell
.type get_cell, @function
# Retrieve the state of a target cell from the grid.
#
# Parameters:
# rdi   - column (x) index
# rsi   - row (y) index
#
# Returns:
# eax   - cell state, zero for dead, one for alive.
get_cell:
    mov eax, DWORD PTR [rip + grid_size]
    imul rax, rsi
    add rax, rdi

    # Calculate byte index and bit offset
    mov rcx, rax
    shr rax, 3
    and ecx, 7

    # Read byte
    mov rdx, [rip + grid]
    movzx eax, BYTE PTR [rdx + rax]

    # Extract bit
    bt eax, ecx
    setc al
    movzx eax, al

    ret

.size get_cell, .-get_cell

.global set_cell
.type set_cell, @function
# Set a target cell's state for a specified grid.
#
# Parameters:
# rdi   - column (x) index
# rsi   - row (y) index
# edx   - cell state (0 or 1)
# rcx   - destined grid pointer
set_cell:
    mov r8, rcx

    mov eax, DWORD PTR [rip + grid_size]
    imul rax, rsi
    add rax, rdi

    # Calculate byte index and bit offset
    mov rcx, rax
    shr rax, 3
    and ecx, 7

    # Create bit mask
    mov r9d, 1
    shl r9d, cl

    # Check desired value
    test edx, edx
    jz .Ldead

    # Set bit to 1
    or BYTE PTR [r8 + rax], r9b
    ret

.Ldead:
    # Invert mask and clear bit
    not r9b
    and BYTE PTR [r8 + rax], r9b

    ret

.size set_cell, .-set_cell

.section .note.GNU-stack,"",@progbits
