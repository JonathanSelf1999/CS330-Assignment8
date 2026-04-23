.data               # start of data section
# put any global or static variables here

# Hardcoded arrays for search problem
linear_arr:     .quad 2, 4, 6, 8, 10
binary_arr:     .quad 2, 4, 6, 8, 10

.section .rodata    # start of read-only data section
# constants here, such as strings
# modifying these during runtime causes a segmentation fault, so be cautious!

# Input / output format strings
scan_fmt:               .string "%ld"

prompt_prime:           .string "Enter a number for prime factorization: "
prompt_fib:             .string "Enter n for fibonacci: "
prompt_linear:          .string "Enter key for linear search: "
prompt_binary:          .string "Enter key for binary search: "

prime_header:           .string "Prime factors of %ld: "
fib_msg:                .string "fib(%ld) = %ld\n"
linear_found_msg:       .string "Linear search for %ld: Found at index %ld\n"
linear_not_found_msg:   .string "Linear search for %ld: Not found\n"
binary_found_msg:       .string "Binary search for %ld: Found at index %ld\n"
binary_not_found_msg:   .string "Binary search for %ld: Not found\n"

factor_first_fmt:       .string "%ld"
factor_next_fmt:        .string ", %ld"
newline_fmt:            .string "\n"
none_fmt:               .string "None\n"

.text               # start of text /code
# everything inside .text is read-only, which includes your code!
.global main        # required, tells gcc where to begin execution
.extern printf
.extern scanf

# =======================================================================
# print_factor
#
# Purpose:
#   Helper function for prime_factors. Prints one factor.
#
# Arguments:
#   %rdi = factor to print
#   %rsi = address of flag variable
#          0 means no factor has been printed
#          1 means at least one factor has already been printed
#
# Return:
#   none
#
# Registers used:
#   %rbx = stores factor value
#   %r12 = stores pointer to printed flag
# =======================================================================
print_factor:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12

    movq %rdi, %rbx         # save factor
    movq %rsi, %r12         # save address of printed flag

    cmpq $0, (%r12)
    jne .with_comma

    # First factor: print without comma
    leaq factor_first_fmt(%rip), %rdi
    movq %rbx, %rsi
    movl $0, %eax
    call printf
    movq $1, (%r12)
    jmp .pf_done

.with_comma:
    # Later factors: print with leading comma
    leaq factor_next_fmt(%rip), %rdi
    movq %rbx, %rsi
    movl $0, %eax
    call printf

.pf_done:
    popq %r12
    popq %rbx
    leave
    ret

# =======================================================================
# prime_factors
#
# Purpose:
#   Prints all prime factors of the input integer.
#
# Arguments:
#   %rdi = integer n
#
# Return:
#   none
#
# Registers used:
#   %rbx = current value of n
#   %r13 = current trial divisor i
#   %r14 = saved quotient from division
#
# Local variables:
#   -8(%rbp) = printed_any flag
#
# Algorithm:
#   1. Divide out factor 2 repeatedly
#   2. Try odd divisors starting at 3
#   3. If remaining n > 2, print it as the last factor
# =======================================================================
prime_factors:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r13
    pushq %r14
    subq $16, %rsp          # keep stack aligned, use -8(%rbp) as local flag

    movq %rdi, %rbx         # n in %rbx
    movq $0, -8(%rbp)       # printed_any = 0

    # Print header: "Prime factors of n: "
    leaq prime_header(%rip), %rdi
    movq %rbx, %rsi
    movl $0, %eax
    call printf

    # If n <= 1, print None
    cmpq $1, %rbx
    jg .check_two

    leaq none_fmt(%rip), %rdi
    movl $0, %eax
    call printf
    jmp .pf_exit

.check_two:
.two_loop:
    # while (n % 2 == 0)
    movq %rbx, %rax
    xorq %rdx, %rdx
    movq $2, %rcx
    divq %rcx               # quotient -> %rax, remainder -> %rdx
    cmpq $0, %rdx
    jne .odd_start

    movq %rax, %r14         # save quotient before function call

    # print 2
    movq $2, %rdi
    leaq -8(%rbp), %rsi
    call print_factor

    movq %r14, %rbx         # n = n / 2
    jmp .two_loop

.odd_start:
    movq $3, %r13           # i = 3

.odd_test:
    # Continue while i*i <= n
    movq %r13, %rax
    imulq %r13, %rax
    cmpq %rbx, %rax
    jg .after_odd_loop

.divide_by_i:
    # while (n % i == 0)
    movq %rbx, %rax
    xorq %rdx, %rdx
    divq %r13
    cmpq $0, %rdx
    jne .next_i

    movq %rax, %r14         # save quotient before function call

    # print i
    movq %r13, %rdi
    leaq -8(%rbp), %rsi
    call print_factor

    movq %r14, %rbx         # n = n / i
    jmp .divide_by_i

.next_i:
    addq $2, %r13           # i += 2
    jmp .odd_test

.after_odd_loop:
    # If remaining n > 2, it is prime
    cmpq $2, %rbx
    jle .print_newline

    movq %rbx, %rdi
    leaq -8(%rbp), %rsi
    call print_factor

.print_newline:
    leaq newline_fmt(%rip), %rdi
    movl $0, %eax
    call printf

.pf_exit:
    addq $16, %rsp
    popq %r14
    popq %r13
    popq %rbx
    leave
    ret

# =======================================================================
# fib
#
# Purpose:
#   Recursively computes the nth fibonacci number.
#
# Arguments:
#   %rdi = n
#
# Return:
#   %rax = fib(n)
#
# Registers used:
#   %rbx = saves original n
#   %r12 = stores fib(n-1)
#
# Base cases:
#   fib(0) = 0
#   fib(1) = 1
# =======================================================================
fib:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12

    movq %rdi, %rbx         # save n

    cmpq $1, %rdi
    jg .fib_recursive

    # base case: return n directly
    movq %rdi, %rax
    jmp .fib_done

.fib_recursive:
    # fib(n - 1)
    movq %rbx, %rdi
    subq $1, %rdi
    call fib
    movq %rax, %r12

    # fib(n - 2)
    movq %rbx, %rdi
    subq $2, %rdi
    call fib

    # fib(n) = fib(n - 1) + fib(n - 2)
    addq %r12, %rax

.fib_done:
    popq %r12
    popq %rbx
    leave
    ret

# =======================================================================
# linear_search
#
# Purpose:
#   Performs a linear search on the hardcoded array:
#   {2, 4, 6, 8, 10}
#
# Arguments:
#   %rdi = key to search for
#
# Return:
#   %rax = index if found
#   %rax = -1 if not found
#
# Registers used:
#   %rcx = current index
#   %rdx = current array element
# =======================================================================
linear_search:
    pushq %rbp
    movq %rsp, %rbp

    movq $0, %rcx           # i = 0

.ls_loop:
    cmpq $5, %rcx
    jge .ls_not_found

    movq linear_arr(,%rcx,8), %rdx
    cmpq %rdi, %rdx
    je .ls_found

    incq %rcx
    jmp .ls_loop

.ls_found:
    movq %rcx, %rax
    leave
    ret

.ls_not_found:
    movq $-1, %rax
    leave
    ret

# =======================================================================
# binary_search
#
# Purpose:
#   Performs a binary search on the sorted hardcoded array:
#   {2, 4, 6, 8, 10}
#
# Arguments:
#   %rdi = key to search for
#
# Return:
#   %rax = index if found
#   %rax = -1 if not found
#
# Registers used:
#   %r8  = low
#   %r9  = high
#   %r10 = mid
#   %r11 = array[mid]
# =======================================================================
binary_search:
    pushq %rbp
    movq %rsp, %rbp

    movq $0, %r8            # low = 0
    movq $4, %r9            # high = 4

.bs_loop:
    cmpq %r9, %r8
    jg .bs_not_found        # if low > high, key is not in array

    movq %r8, %r10
    addq %r9, %r10
    shrq $1, %r10           # mid = (low + high) / 2

    movq binary_arr(,%r10,8), %r11

    cmpq %rdi, %r11
    je .bs_found
    jl .go_right            # if array[mid] < key, search right half

    # otherwise search left half
    movq %r10, %r9
    subq $1, %r9
    jmp .bs_loop

.go_right:
    movq %r10, %r8
    addq $1, %r8
    jmp .bs_loop

.bs_found:
    movq %r10, %rax
    leave
    ret

.bs_not_found:
    movq $-1, %rax
    leave
    ret

# =======================================================================
# main
#
# Purpose:
#   Takes user input for all four problems and calls the functions.
#
# Local stack variables:
#   -8(%rbp)  = input for prime factorization
#   -16(%rbp) = input for fibonacci
#   -24(%rbp) = input for linear search
#   -32(%rbp) = input for binary search
# =======================================================================
main:
    pushq %rbp
    movq %rsp, %rbp
    subq $32, %rsp          # reserve space for 4 local long integers

    # --------------------------------------------------------------------
    # Bonus input for problem 1: Prime factorization
    # --------------------------------------------------------------------
    leaq prompt_prime(%rip), %rdi
    movl $0, %eax
    call printf

    leaq scan_fmt(%rip), %rdi
    leaq -8(%rbp), %rsi
    movl $0, %eax
    call scanf

    movq -8(%rbp), %rdi
    call prime_factors

    # --------------------------------------------------------------------
    # Bonus input for problem 2: Fibonacci
    # --------------------------------------------------------------------
    leaq prompt_fib(%rip), %rdi
    movl $0, %eax
    call printf

    leaq scan_fmt(%rip), %rdi
    leaq -16(%rbp), %rsi
    movl $0, %eax
    call scanf

    movq -16(%rbp), %rdi
    call fib

    # print fib result
    movq %rax, %rdx
    movq -16(%rbp), %rsi
    leaq fib_msg(%rip), %rdi
    movl $0, %eax
    call printf

    # --------------------------------------------------------------------
    # Bonus input for problem 3: Linear search
    # --------------------------------------------------------------------
    leaq prompt_linear(%rip), %rdi
    movl $0, %eax
    call printf

    leaq scan_fmt(%rip), %rdi
    leaq -24(%rbp), %rsi
    movl $0, %eax
    call scanf

    movq -24(%rbp), %rdi
    call linear_search

    cmpq $-1, %rax
    je .print_linear_not_found

    movq %rax, %rdx
    movq -24(%rbp), %rsi
    leaq linear_found_msg(%rip), %rdi
    movl $0, %eax
    call printf
    jmp .do_binary

.print_linear_not_found:
    movq -24(%rbp), %rsi
    leaq linear_not_found_msg(%rip), %rdi
    movl $0, %eax
    call printf

    # --------------------------------------------------------------------
    # Bonus input for problem 4: Binary Search
    # --------------------------------------------------------------------
.do_binary:
    leaq prompt_binary(%rip), %rdi
    movl $0, %eax
    call printf

    leaq scan_fmt(%rip), %rdi
    leaq -32(%rbp), %rsi
    movl $0, %eax
    call scanf

    movq -32(%rbp), %rdi
    call binary_search

    cmpq $-1, %rax
    je .print_binary_not_found

    movq %rax, %rdx
    movq -32(%rbp), %rsi
    leaq binary_found_msg(%rip), %rdi
    movl $0, %eax
    call printf
    jmp .main_done

.print_binary_not_found:
    movq -32(%rbp), %rsi
    leaq binary_not_found_msg(%rip), %rdi
    movl $0, %eax
    call printf

.main_done:
    movq $0, %rax           # place return value in rax
    leave                   # undo preamble, clean up the stack
    ret                     # return

.section .note.GNU-stack,"",@progbits
