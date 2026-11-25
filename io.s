.intel_syntax noprefix

.include "constants.inc"

.extern get_cell
.extern grid_size
.extern generations
.extern seed

.section .rodata

grid_size_prompt:
    .asciz  "Grid size:"
generations_prompt:
    .asciz  "Number of generations:"
seed_prompt:
    .asciz  "Random seed:"
input_fmt:
    .asciz  "%d"
invalid_input_error:
    .asciz  "Invalid input, please try again."

.section .text

.global get_inputs
.type get_inputs, @function
# Prompt and retrieve inputs from user.
#
# Returns:
# eax   - Zero if successful, non-zero otherwise.
get_inputs:
    sub rsp, 8

    # Print grid size prompt
    lea rdi, [rip + grid_size_prompt]
    call puts

    # Read the grid size from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + grid_size]
    xor eax, eax
    call scanf

    # Check whether scanf successfully read one integer
    cmp eax, 1
    jne .Linp_err

    # Reject 0 or negative size
    mov eax, DWORD PTR [rip + grid_size]
    test eax, eax
    jle .Linp_err

    # Print generations prompt
    lea rdi, [rip + generations_prompt]
    call puts

    # Read generations from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + generations]
    xor eax, eax
    call scanf

    # Check whether scanf successfully read one integer
    cmp eax, 1
    jne .Linp_err

    # Reject 0 or negative generations
    mov eax, DWORD PTR [rip + generations]
    test eax, eax
    jle .Linp_err

    # Print seed prompt
    lea rdi, [rip + seed_prompt]
    call puts

    # Read seed from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + seed]
    xor eax, eax
    call scanf

    # Check whether scanf successfully read one integer
    cmp eax, 1
    jne .Linp_err

    # Make sure seed isn't 0
    mov eax, DWORD PTR [rip + seed]
    test eax, eax
    jz .Linp_err

    xor eax, eax # Return zero for good for successful inputs.
    jmp .Linp_done

.Linp_err:
    # Print error message.
    lea rdi, [rip + invalid_input_error]
    call puts

    mov eax, EXIT_INPUT_ERROR # Return non-zero for unsuccessful inputs.

.Linp_done:
    add rsp, 8
    ret

.size get_inputs, .-get_inputs

.global print_grid
.type print_grid, @function
# Print the current generation's grid.
#
# Used Registers:
# ebx   - column index (x)
# r12d  - row index (y)
print_grid:
    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.Lcol_loop:
    # while (ebx > 0)
    test ebx, ebx
    jz .Lprint_done # Column loop over, exit loop.
    dec ebx

    # Print a new line for each column
    mov edi, '\n'
    call putchar

    mov r12d, DWORD PTR [rip + grid_size]

.Lrow_loop:
    # while (r12d > 0)
    test r12d, r12d
    jz .Lcol_loop # Row loop over, continue column loop.
    dec r12d

    # Get the cell value
    mov edi, ebx
    mov esi, r12d
    call get_cell

    # Check the cell's value
    mov edi, '.' # Load the dead cell value.
    test eax, eax
    mov eax, 'O' # Load scratch register with live cell value since cmove can't load the value directly.
    cmovnz edi, eax # If the cell is alive, load the alive cell value.
    call putchar # Print the loaded cell value.

    jmp .Lrow_loop # Continue row loop

.Lprint_done:
    # Print a final new line.
    mov edi, '\n'
    call putchar

    add rsp, 8
    pop r12
    pop rbx
    ret

.size print_grid, .-print_grid


.section .note.GNU-stack,"",@progbits
