.intel_syntax noprefix

.extern grid_size
.extern get_cell
.extern set_cell
.extern grid
.extern next_grid

.section .text

.global compute_generation
.type compute_generation, @function
# Compute and update the grid with the next generation.
#
# Registers Used:
# ebx   - Column index (x)
# r12d  - Row index (y)
compute_generation:
    push rbx
    push r12
    sub rsp, 8

    mov ebx, DWORD PTR [rip + grid_size]

.Lcol_loop:
    test ebx, ebx
    jz .Ldone # Column loop done, exit loop.
    dec ebx

    mov r12d, DWORD PTR [rip + grid_size]

.Lrow_loop:
    test r12d, r12d
    jz .Lcol_loop # Row loop done, continue column loop.
    dec r12d

    # Store the number of alive neighbors for (ebx, r12d) in eax.
    mov edi, ebx
    mov esi, r12d
    call count_neighbors

    # Apply Conway's GoL rules.
    cmp eax, 3 # Dead cell with 3 neighbors is born, alive cell with 3 neighbors survives.
    je .Lalive

    cmp eax, 2 # Less than 2 or more than 3 dies.
    jne .Ldead

    # Exactly 2 neighbors will retain its current state
    mov edi, ebx
    mov esi, r12d
    call get_cell # eax now (ebx, r12d) cell state, not neighbor count.
    mov edx, eax # Set the next gen's cell value to this gen's.
    jmp .Lset_cell

.Lalive:
    # Set next gen's cell to be alive
    mov edx, 1
    jmp .Lset_cell # Continue row loop.

.Ldead:
    # Set next gen's cell to be dead.
    xor edx, edx
    jmp .Lset_cell # Continue row loop.

.Lset_cell:
    # Actually set the cell for next gen
    mov edi, ebx
    mov esi, r12d
    # edx is set by the above conditions.
    mov rcx, [rip + next_grid]
    call set_cell
    jmp .Lrow_loop # Continue row loop.

.Ldone:
    # Now that the next generation is computed, swap the grids (i.e. swap their pointers).
    mov rax, [rip + grid]
    mov rdx, [rip + next_grid]

    mov [rip + grid], rdx
    mov [rip + next_grid], rax

    add rsp, 8
    pop r12
    pop rbx
    ret

.size compute_generation, .-compute_generation

.type count_neighbors, @function
# Count the number of alive neighbors for a given cell
#
# Parameters:
# edi   - column index (x)
# esi   - row index (y)
#
# Used Registers:
# ebx   - center column index (x)
# r12d  - center row index (y)
# r13d  - neighbor x-offset
# r14d  - neighbor y-offset
# r15d  - alive neighbor count
#
# Return:
# eax   - alive neighbor count
count_neighbors:
    push rbx
    push r12
    push r13
    push r14
    push r15
    # Stack is already 16-byte aligned.

    # Preserve center coordinates
    mov ebx, edi
    mov r12d, esi

    xor r15d, r15d # Clear neighbor count.

    mov r13d, 2 # Set to 2 since it is decremented before using.

.Ln_col_loop:
    # while(r13d > -1)
    cmp r13d, -1
    je .Ln_done # Column loop done, exit loop.
    dec r13d

    mov r14d, 2 # Set to 2 since it is decremented before using.

.Ln_row_loop:
    # while (r14d > -1)
    cmp r14d, -1
    je .Ln_col_loop # Row loop done, continue column loop.
    dec r14d

    # Skip the center (0, 0)
    mov eax, r13d # copy x-offset to scratch register
    or eax, r14d # or x-offset with y-offset
    jz .Ln_row_loop # if both x-offset and y-offset are 0, then continue row loop.

    # Prepare (edi, esi) as target (x, y) coordinate.
    # Use lea as a combined mov + add
    lea edi, [rbx + r13]
    lea esi, [r12 + r14]

    # Check the bounds on target coordinate.

    # Load grid_size for comparisons
    mov eax, DWORD PTR [rip + grid_size]

    # jae - jump above or equal
    # since negative would be a very large unsigned, it will be above grid_size.

    # x < 0 || x >= grid_size
    cmp edi, eax
    jae .Ln_row_loop # Target coordinate OOB, continue row loop.

    # y < 0 || y >= grid_size
    cmp esi, eax
    jae .Ln_row_loop # Target coordinate OOB, continue row loop.

    # Target cell is valid, retrieve it's value.
    call get_cell
    add r15d, eax # Add neighbor value to count.

    jmp .Ln_row_loop # Continue row loop.

.Ln_done:
    # Store the total neighbor count in the accumulator for return value.
    mov eax, r15d

    # Stack is already 16-byte aligned.
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.size count_neighbors, .-count_neighbors

.section .note.GNU-stack,"",@progbits
