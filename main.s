.intel_syntax noprefix

.include "constants.inc"

.extern alloc_grids
.extern prefill_grid
.extern compute_generation
.extern get_inputs
.extern print_grid

.section .rodata

intro:
    .asciz  "Conway's Game of Life!"

generation_header:
    .asciz  "\nGeneration %d:"

.section .bss

.balign 8

.global grid
.type grid, @object
grid:
    .skip   8
.size grid, .-grid

.global next_grid
.type next_grid, @object
next_grid:
    .skip   8
.size next_grid, .-next_grid

.global grid_size
.type grid_size, @object
grid_size:
    .skip   4
.size grid_size, .-grid_size

.global generations
.type generations, @object
generations:
    .skip   4
.size generations, .-generations

.global seed
.type seed, @object
seed:
    .skip   4
.size seed, .-seed

.section .text

.global main
.type main, @function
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
    call get_inputs
    test eax, eax
    jnz .Lcleanup

    # Allocate memory for grids.
    call alloc_grids
    test eax, eax
    jnz .Lcleanup

    # Fill grid with generation zero.
    call prefill_grid

    # Clear iteration counter.
    xor ebx, ebx

.Lloop:

    # Print the generation number & it's grid.
    lea rdi, [rip + generation_header]
    mov esi, ebx
    xor eax, eax
    call printf

    call print_grid

    # Incremenet iteration count, compare it to desired generations
    inc ebx
    cmp ebx, DWORD PTR [rip + generations]
    je .Lsuccess # Exit successfully since the desired generations has been reached.

    # Not at desired generation count, compute another, and continue the loop.
    call compute_generation
    jmp .Lloop

.Lsuccess:
    mov eax, EXIT_SUCCESS # Return zero to show successful completion.

.Lcleanup:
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

.size main, .-main

.section .note.GNU-stack,"",@progbits
