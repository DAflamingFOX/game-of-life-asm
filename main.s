
# Tell GCC we're using intel syntax
.intel_syntax noprefix

# Read-Only data for strings
.section .rodata
    intro:              .asciz  "Conway's Game of Life!"
    grid_size_prompt:   .asciz  "Grid size:"
    generations_prompt: .asciz  "Number of generations:"
    seed_prompt:        .asciz  "Random seed:"
    input_fmt:          .asciz  "%d"
    invalid_inp_msg:    .asciz  "Invalid input, please try again."
    alloc_err_msg:      .asciz  "Memory allocation failed."
    generation_header:  .asciz  "\nGeneration %d:"
    alive_cell:         .asciz  "O"
    dead_cell:          .asciz  "."
    newline:            .asciz  "\n"
    cell_fmt:           .asciz  "%s"

# zero-initialized variables
.section .bss
    grid_size:
        .skip   4
    generations:
        .skip   4
    seed:
        .skip   4
    grid:
        .skip   8
    next_grid:
        .skip   8

.section .text
.global main

main:
    push rbp
    push rbx
    sub rsp, 8

    # Print the intro
    lea rdi, [rip + intro]
    call puts

    xor rax, rax
    call .prompt_inputs
    test eax, eax
    jnz .cleanup

    call .alloc_grids
    # Check return value
    test eax, eax
    jnz .alloc_error

    call .prefill_grid

    xor ebx, ebx

.main_loop:

    lea rdi, [rip + generation_header]
    mov esi, ebx
    xor rax, rax
    call printf

    call .print_grid

    call .compute_generation

    inc ebx
    cmp ebx, DWORD PTR [rip + generations]
    jne .main_loop

    jmp .cleanup # Exit cleanly

.prompt_inputs:
    push rbp

    # Print grid size prompt
    lea rdi, [rip + grid_size_prompt]
    call puts

    # Read the grid size from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + grid_size]
    xor rax, rax
    call scanf

    # Check whether scanf successfully read one integer
    cmp rax, 1
    jne .input_error

    # Reject 0 or negative size
    mov eax, DWORD PTR [rip + grid_size]
    test eax, eax
    jle .input_error

    # Print generations prompt
    lea rdi, [rip + generations_prompt]
    call puts

    # Read generations from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + generations]
    xor rax, rax
    call scanf

    # Check whether scanf successfully read one integer
    cmp rax, 1
    jne .input_error

    # Reject 0 or negative generations
    mov eax, DWORD PTR [rip + generations]
    test eax, eax
    jle .input_error

    # Print seed prompt
    lea rdi, [rip + seed_prompt]
    call puts

    # Read seed from stdin
    lea rdi, [rip + input_fmt]
    lea rsi, [rip + seed]
    xor rax, rax
    call scanf

    # Check whether scanf successfully read one integer
    cmp rax, 1
    jne .input_error

    # Make sure seed isn't 0
    mov eax, DWORD PTR [rip + seed]
    test eax, eax
    jz .input_error

    pop rbp
    xor rax, rax
    ret

.alloc_grids:

    push rbx # Save rbx since it's callee-saved

    mov eax, DWORD PTR [rip + grid_size] # Retreive grid_size from memory
    mul rax # multiply rax by itself since we're using a square grid
    mov rcx, rax # Copy the value to rcx
    shr rax, 3 # Divide by 8
    and rcx, 7 # Check rcx for a remainder
    jz .grid_size_ready # There was no remainder
    inc rax # Round up because of a remainder

.grid_size_ready:

    mov rbx, rax # Store allocated byte count

    # calloc grid
    # calloc(num_bytes, 1)
    mov rdi, rbx
    mov rsi, 1
    call calloc

    # Check allocation was successful
    test rax, rax
    jz .alloc_failed

    # Store pointer to allocation
    mov [rip + grid], rax

    # calloc next_grid
    # calloc(num_bytes, 1)
    mov rdi, rbx
    mov rsi, 1
    call calloc

    # Check allocation was successful
    test rax, rax
    jz .alloc_failed

    # Store pointer to allocation
    mov [rip + next_grid], rax

    # return 0 since both allocations succeeded.
    xor rax, rax
    jmp .alloc_done

.alloc_failed:

    # Free any allocation that succeded
    mov rdi, [rip + grid]
    call free

    mov rdi, [rip + next_grid]
    call free

    # Clear pointers
    mov QWORD PTR [rip + grid], 0
    mov QWORD PTR [rip + next_grid], 0

    mov eax, 1

.alloc_done:
    # Restore rbx
    pop rbx
    ret

.cleanup:

    # Free dynamically allocated memory

    # free grid
    mov rdi, [rip + grid]
    call free

    # free next_grid
    mov rdi, [rip + next_grid]
    call free

    xor eax, eax
    add rsp, 8
    pop rbx
    pop rbp
    ret

.alloc_error:
    lea rdi, [rip + alloc_err_msg]
    call puts

    mov eax, 1

    add rsp, 8
    pop rbx
    pop rbp
    ret

.input_error:

    lea rdi, [rip + invalid_inp_msg]
    call puts

    mov eax, 1
    pop rbp
    ret

# Print the current generation's grid.
# ebx   - column index (x)
# r12d  - row index (y)

.print_grid:
    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.print_grid_col_loop:
    # while (ebx > 0)
    test ebx, ebx
    jz .print_grid_done # Column loop over, exit loop.
    dec ebx

    # Print a new line for each column
    lea rdi, [rip + newline]
    xor eax, eax
    call printf

    mov r12d, DWORD PTR [rip + grid_size]

.print_grid_row_loop:
    # while (r12d > 0)
    test r12d, r12d
    jz .print_grid_col_loop # Row loop over, continue column loop.
    dec r12d

    # Get the cell value
    mov edi, ebx
    mov esi, r12d
    call .get_cell

    # Check the cell's value
    test eax, eax
    jnz .print_grid_alive
    lea rsi, [rip + dead_cell] # Load the dead cell format value.
    jmp .print_grid_cell

.print_grid_alive:
    lea rsi, [rip + alive_cell] # Load the alive cell format value

.print_grid_cell:
    lea rdi, [rip + cell_fmt] # Load cell format template
    xor eax, eax
    call printf

    jmp .print_grid_row_loop # Continue row loop

.print_grid_done:

    # Print a final new line.
    lea rdi, [rip + newline]
    xor eax, eax
    call printf

    add rsp, 8
    pop r12
    pop rbx
    ret


.get_cell:
    # rdi - column (x)
    # rsi - row (y)
    # rax - return value (0 or 1)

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

.set_cell:
    # rdi - column (x)
    # rsi - row (y)
    # rdx - value (0 or 1)
    # rcx - destination grid pointer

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
    jz .set_cell_dead

    # Set bit to 1
    or BYTE PTR [r8 + rax], r9b
    ret

.set_cell_dead:
    # Invert mask and clear bit
    not r9b
    and BYTE PTR [r8 + rax], r9b
    ret


.xor_shift_random:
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

# Fill the grid with a random pattern.
#
# ebx   - Column index (x)
# r12d  - Row index (y)
.prefill_grid:
    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.prefill_grid_col_loop:
    # while (ebx > 0)
    test ebx, ebx
    jz .prefill_grid_done # Column loop over, exit loop.
    dec ebx

    mov r12d, DWORD PTR [rip + grid_size]

.prefill_grid_row_loop:
    # while (r12d > 0)
    test r12d, r12d
    jz .prefill_grid_col_loop # Row loop over, continue column loop.
    dec r12d

    # Fill eax with a 'random' value.
    call .xor_shift_random
    and eax, 1 # Reduce eax to 0 or 1.

    # Set the current cell (ebx, r12d) to the 'random' value in eax.
    mov edi, ebx
    mov esi, r12d
    mov edx, eax
    mov rcx, [rip + grid]
    call .set_cell

    jmp .prefill_grid_row_loop # Continue row loop.

.prefill_grid_done:

    add rsp, 8
    pop r12
    pop rbx
    ret

# Compute and update the grid with the next generation.
#
# ebx   - column index (x)
# r12d  - row index (y)
#
.compute_generation:

    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.compute_gen_col_loop:
    test ebx, ebx
    jz .compute_gen_done # Column loop done, exit loop.
    dec ebx

    mov r12d, DWORD PTR [rip + grid_size]

.compute_gen_row_loop:
    test r12d, r12d
    jz .compute_gen_col_loop # Row loop done, continue column loop.
    dec r12d

    # Store the number of alive neighbors for (ebx, r12d) in eax.
    mov edi, ebx
    mov esi, r12d
    call .count_neighbors

    # Apply Conway's GoL rules.
    cmp eax, 3 # Dead cell with 3 neighbors is born, alive cell with 3 neighbors survives.
    je .compute_gen_cell_alive

    cmp eax, 2 # Less than 2 or more than 3 dies.
    jne .compute_gen_cell_dies

    # Exactly 2 neighbors will retain its current state
    mov edi, ebx
    mov esi, r12d
    call .get_cell # eax now (ebx, r12d) cell state, not neighbor count.
    mov edx, eax # Set the next gen's cell value to this gen's.
    jmp .compute_gen_set_cell

.compute_gen_cell_alive:
    # Set next gen's cell to be alive
    mov edx, 1
    jmp .compute_gen_set_cell # Continue row loop.

.compute_gen_cell_dies:
    # Set next gen's cell to be dead.
    xor edx, edx
    jmp .compute_gen_set_cell # Continue row loop.

.compute_gen_set_cell:
    # Actually set the cell for next gen
    mov edi, ebx
    mov esi, r12d
    # edx is set by the above conditions.
    mov rcx, [rip + next_grid]
    call .set_cell
    jmp .compute_gen_row_loop # Continue row loop.

.compute_gen_done:
    # Now that the next generation is computed, swap the grids (i.e. swap their pointers).
    mov rax, [rip + grid]
    mov rdx, [rip + next_grid]

    mov [rip + grid], rdx
    mov [rip + next_grid], rax

    add rsp, 8
    pop r12
    pop rbx
    ret


.count_neighbors:
    # rdi - column (x)
    # rsi - row (y)
    # rax - return

    push rbx # Save rbx since we'll be using it

    xor r10, r10 # Stores neighbor count.
    mov rbx, 2 # set to 2 since we dec before using.

.count_neigh_col:
    cmp rbx, -1
    je .count_neigh_done
    dec rbx

    mov rcx, 2 # Same reason as above

.count_neigh_row:
    cmp rcx, -1
    je .count_neigh_col
    dec rcx

    # Preserve original coordinates
    push rdi
    push rsi

    # Skip the center (0, 0)
    test rbx, rbx
    jnz .count_neigh_check
    test rcx, rcx
    jz .count_neigh_post_get

.count_neigh_check:
    # Get absolute (x, y)
    add rdi, rbx
    add rsi, rcx

    # Check bounds on rdi and rsi.

    # x < 0
    cmp rdi, 0
    jl .count_neigh_post_get

    # y < 0
    cmp rsi, 0
    jl .count_neigh_post_get

    # Load grid_size for comparisons
    mov eax, DWORD PTR [rip + grid_size]

    # x >= grid_size
    cmp rdi, rax
    jge .count_neigh_post_get

    # y >= grid_size
    cmp rsi, rax
    jge .count_neigh_post_get

    # Preserve inner counter & align stack.
    push rcx
    sub rsp, 8

    call .get_cell
    add r10, rax

    add rsp, 8
    pop rcx

.count_neigh_post_get:
    pop rsi
    pop rdi

    jmp .count_neigh_row

.count_neigh_done:

    mov rax, r10

    pop rbx
    ret


