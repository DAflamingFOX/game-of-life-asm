
# Tell GCC we're using intel syntax
.intel_syntax noprefix

# Exit status codes.
.equ EXIT_SUCCESS, 0
.equ EXIT_INPUT_ERROR, 1
.equ EXIT_ALLOC_ERROR, 2

# Read-Only data for strings.
.section .rodata
    intro:              .asciz  "Conway's Game of Life!"
    grid_size_prompt:   .asciz  "Grid size:"
    generations_prompt: .asciz  "Number of generations:"
    seed_prompt:        .asciz  "Random seed:"
    input_fmt:          .asciz  "%d"
    invalid_inp_msg:    .asciz  "Invalid input, please try again."
    alloc_err_msg:      .asciz  "Memory allocation failed."
    generation_header:  .asciz  "\nGeneration %d:"

# Zero-initialized variables.
.section .bss
    grid:
        .skip   8
    next_grid:
        .skip   8
    grid_size:
        .skip   4
    generations:
        .skip   4
    seed:
        .skip   4

.section .text
.global main

# Program entry point
#
# Used Registers:
# ebx   - generation iteration counter
#       - exit status during cleanup
# Returns:
# eax   - zero on success, non-zero otherwise.
main:
    push rbx
    # Stack is already 16-byte aligned.

    # Print the intro
    lea rdi, [rip + intro]
    call puts

    # Get variables from stdin.
    call .prompt_inputs
    test eax, eax
    jnz .main_cleanup

    # Allocate memory for grids.
    call .alloc_grids
    test eax, eax
    jnz .main_cleanup

    # Fill grid with generation zero.
    call .prefill_grid

    # Clear iteration counter.
    xor ebx, ebx

.main_loop:

    # Print the generation number & it's grid.
    lea rdi, [rip + generation_header]
    mov esi, ebx
    xor eax, eax
    call printf

    call .print_grid

    # Incremenet iteration count, compare it to desired generations
    inc ebx
    cmp ebx, DWORD PTR [rip + generations]
    je .main_success # Exit successfully since the desired generations has been reached.

    # Not at desired generation count, compute another, and continue the loop.
    call .compute_generation
    jmp .main_loop

.main_success:
    mov eax, EXIT_SUCCESS # Return zero to show successful completion.

.main_cleanup:
    mov ebx, eax # Store the return value

    # Free dynamically allocated memory
    mov rdi, [rip + grid]
    call free

    mov rdi, [rip + next_grid]
    call free

    mov eax, ebx # Set the return value.

    # Stack is already 16-byte aligned.
    pop rbx
    ret

# Prompt and retrieve inputs from user.
#
# Returns:
# eax   - Zero if successful, non-zero otherwise.
.prompt_inputs:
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
    jne .prompt_inputs_err

    # Reject 0 or negative size
    mov eax, DWORD PTR [rip + grid_size]
    test eax, eax
    jle .prompt_inputs_err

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
    jne .prompt_inputs_err

    # Reject 0 or negative generations
    mov eax, DWORD PTR [rip + generations]
    test eax, eax
    jle .prompt_inputs_err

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
    jne .prompt_inputs_err

    # Make sure seed isn't 0
    mov eax, DWORD PTR [rip + seed]
    test eax, eax
    jz .prompt_inputs_err

    xor eax, eax # Return zero for good for successful inputs.
    jmp .prompt_inputs_done

.prompt_inputs_err:
    # Print error message.
    lea rdi, [rip + invalid_inp_msg]
    call puts

    mov eax, EXIT_INPUT_ERROR # Return non-zero for unsuccessful inputs.

.prompt_inputs_done:
    add rsp, 8
    ret

# Allocate memory for the grid and next_grid byte arrays.
# This function does NOT free memory if an error occurs.
#
# Returns:
# rax   - zero if successful, non-zero otherwise.
.alloc_grids:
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
    jz .alloc_grids_err

    # Store pointer
    mov [rip + grid], rax

    # calloc next_grid
    mov rdi, rbx
    mov rsi, 1
    call calloc

    # Check allocation was successful
    test rax, rax
    jz .alloc_grids_err

    # Store pointer
    mov [rip + next_grid], rax

    xor eax, eax # return zero to indicate successful allocation.
    jmp .alloc_grids_done

.alloc_grids_err:
    # Print error message.
    lea rdi, [rip + alloc_err_msg]
    call puts

    mov eax, EXIT_ALLOC_ERROR # Non-zero exit code to indicate unsuccessful allocation.

.alloc_grids_done:
    # Stack is already 16-byte aligned.
    pop rbx
    ret


# Print the current generation's grid.
#
# Used Registers:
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
    mov edi, '\n'
    call putchar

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
    mov edi, '.' # Load the dead cell value.
    test eax, eax
    mov eax, 'O' # Load scratch register with live cell value since cmove can't load the value directly.
    cmovnz edi, eax # If the cell is alive, load the alive cell value.
    call putchar # Print the loaded cell value.

    jmp .print_grid_row_loop # Continue row loop

.print_grid_done:

    # Print a final new line.
    mov edi, '\n'
    call putchar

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
.count_neighbors:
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

.count_neigh_col:
    # while(r13d > -1)
    cmp r13d, -1
    je .count_neigh_done # Column loop done, exit loop.
    dec r13d

    mov r14d, 2 # Set to 2 since it is decremented before using.

.count_neigh_row:
    # while (r14d > -1)
    cmp r14d, -1
    je .count_neigh_col # Row loop done, continue column loop.
    dec r14d

    # Skip the center (0, 0)
    mov eax, r13d # copy x-offset to scratch register
    or eax, r14d # or x-offset with y-offset
    jz .count_neigh_row # if both x-offset and y-offset are 0, then continue row loop.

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
    jae .count_neigh_row # Target coordinate OOB, continue row loop.

    # y < 0 || y >= grid_size
    cmp esi, eax
    jae .count_neigh_row # Target coordinate OOB, continue row loop.

    # Target cell is valid, retrieve it's value.
    call .get_cell
    add r15d, eax # Add neighbor value to count.

    jmp .count_neigh_row # Continue row loop.

.count_neigh_done:
    # Store the total neighbor count in the accumulator for return value.
    mov eax, r15d

    # Stack is already 16-byte aligned.
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
