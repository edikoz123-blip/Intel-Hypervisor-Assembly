; ==============================================================================
; UNIVERSAL FLAT SCALAR SHA-256 ENGINE (NO STACK, NO SHA-NI REQUIRED)
; Compatibility: Runs on ALL x86-64 CPUs (including Intel Gen 6-9 Skylake/Coffee Lake)
;
; Inputs:
;   RSI = Pointer to Input Data Buffer
;   RCX = Input Length in Bytes
;   RDI = Pointer to 32-Byte Output Digest Buffer
;   RBP = Flat Return Address (JMP RBP convention)
;
; Scratch Memory Layout (512 Bytes at SHA256_SCRATCH_BASE = 0x0002D700):
;   +0x000..+0x0FF : W[0..63] Expanded Message Schedule (256 Bytes)
;   +0x100..+0x11F : H[0..7]  Current SHA-256 Hash State (32 Bytes)
;   +0x120..+0x15F : 64-Byte  Current 512-Bit Processing Block
;   +0x160..+0x18F : Saved Pointers & Loop State Variables
; ==============================================================================

SHA256_SCRATCH_BASE     EQU 0x0002D700
SHA256_W_ARRAY          EQU (SHA256_SCRATCH_BASE + 0x000)
SHA256_H_STATE          EQU (SHA256_SCRATCH_BASE + 0x100)
SHA256_BLOCK_BUF        EQU (SHA256_SCRATCH_BASE + 0x120)
SHA256_SAVE_OUT_PTR     EQU (SHA256_SCRATCH_BASE + 0x160)
SHA256_SAVE_RET_RIP     EQU (SHA256_SCRATCH_BASE + 0x168)
SHA256_ORIG_LEN_BYTES   EQU (SHA256_SCRATCH_BASE + 0x170)
SHA256_SAVE_REGS        EQU (SHA256_SCRATCH_BASE + 0x178)

sha256_compute_flat:
    mov r14, rsi                            ; R14 = Current input read pointer
    mov r15, rcx                            ; R15 = Remaining bytes to read
    mov [SHA256_SAVE_OUT_PTR], rdi          ; Save 32-byte output buffer pointer
    mov [SHA256_SAVE_RET_RIP], rbp          ; Save flat return address
    mov [SHA256_ORIG_LEN_BYTES], rcx        ; Save original byte length for padding

    ; 1. Initialize SHA-256 State H[0..7] with Standard FIPS 180-4 IVs
    lea rsi, [rel sha256_iv_table]
    mov rdi, SHA256_H_STATE
    mov ecx, 8
    rep movsd

    xor r12d, r12d                          ; R12D = Padding state (0=data, 1=0x80 added, 2=done)

.next_chunk_loop:
    cmp r12d, 2
    je  .finalize_digest

    ; Zero-clear the 64-byte block buffer
    mov rdi, SHA256_BLOCK_BUF
    xor eax, eax
    mov ecx, 16
    rep stosd

    ; Copy up to 64 bytes into SHA256_BLOCK_BUF
    mov rdi, SHA256_BLOCK_BUF
    cmp r15, 64
    jb  .partial_block_copy
    mov rsi, r14
    mov ecx, 64
    rep movsb
    add r14, 64
    sub r15, 64
    jmp .process_512bit_block

.partial_block_copy:
    mov ecx, r15d
    test ecx, ecx
    jz  .apply_padding
    mov rsi, r14
    rep movsb
    add r14, r15
    mov ecx, r15d
    xor r15d, r15d

.apply_padding:
    test r12d, r12d
    jnz .check_length_space
    mov byte [rdi], 0x80                    ; Append mandatory 0x80 bit marker once
    mov r12d, 1
    inc ecx

.check_length_space:
    cmp ecx, 56                             ; Need 8 free bytes at end of block for 64-bit length
    ja  .process_512bit_block               ; Not enough space -> process block, write length next

    mov rax, [SHA256_ORIG_LEN_BYTES]
    shl rax, 3                              ; Convert byte length to bit length
    bswap rax                               ; Big-Endian 64-bit bit length
    mov [SHA256_BLOCK_BUF + 56], rax
    mov r12d, 2                             ; Padding complete

    ; 2. Expand 64-Byte Block into W[0..63] (Big-Endian 32-Bit Words)
.process_512bit_block:
    xor ecx, ecx
.load_w0_15:
    mov eax, [SHA256_BLOCK_BUF + rcx*4]
    bswap eax
    mov [SHA256_W_ARRAY + rcx*4], eax
    inc ecx
    cmp ecx, 16
    jb  .load_w0_15

.expand_w16_63:
    ; s0 = (W[i-15] ror 7) ^ (W[i-15] ror 18) ^ (W[i-15] shr 3)
    mov eax, [SHA256_W_ARRAY + rcx*4 - 60]
    mov ebx, eax
    mov edx, eax
    ror eax, 7
    ror ebx, 18
    shr edx, 3
    xor eax, ebx
    xor eax, edx

    ; s1 = (W[i-2] ror 17) ^ (W[i-2] ror 19) ^ (W[i-2] shr 10)
    mov ebx, [SHA256_W_ARRAY + rcx*4 - 8]
    mov edx, ebx
    mov esi, ebx
    ror ebx, 17
    ror edx, 19
    shr esi, 10
    xor ebx, edx
    xor ebx, esi

    ; W[i] = W[i-16] + s0 + W[i-7] + s1
    add eax, [SHA256_W_ARRAY + rcx*4 - 64]
    add eax, [SHA256_W_ARRAY + rcx*4 - 28]
    add eax, ebx
    mov [SHA256_W_ARRAY + rcx*4], eax
    inc ecx
    cmp ecx, 64
    jb  .expand_w16_63

    ; 3. Register-Pinned 64-Round Compression Loop (a..h stay in R8D..R15D)
    mov [SHA256_SAVE_REGS + 0], r12
    mov [SHA256_SAVE_REGS + 8], r14
    mov [SHA256_SAVE_REGS + 16], r15

    mov r8d,  [SHA256_H_STATE + 0]          ; a
    mov r9d,  [SHA256_H_STATE + 4]          ; b
    mov r10d, [SHA256_H_STATE + 8]          ; c
    mov r11d, [SHA256_H_STATE + 12]         ; d
    mov r12d, [SHA256_H_STATE + 16]         ; e
    mov r13d, [SHA256_H_STATE + 20]         ; f
    mov r14d, [SHA256_H_STATE + 24]         ; g
    mov r15d, [SHA256_H_STATE + 28]         ; h

    xor esi, esi                            ; Round index i = 0..63
    lea rdi, [rel sha256_k_table]
.round_loop:
    ; S1 = (e ror 6) ^ (e ror 11) ^ (e ror 25)
    mov eax, r12d
    mov ebx, r12d
    mov ecx, r12d
    ror eax, 6
    ror ebx, 11
    ror ecx, 25
    xor eax, ebx
    xor eax, ecx

    ; ch = (e & f) ^ ((~e) & g)
    mov ebx, r12d
    and ebx, r13d
    mov ecx, r12d
    not ecx
    and ecx, r14d
    xor ebx, ecx

    ; temp1 = h + S1 + ch + K[i] + W[i] -> accumulated directly in R15D
    add r15d, eax
    add r15d, ebx
    add r15d, [rdi + rsi*4]
    add r15d, [SHA256_W_ARRAY + rsi*4]

    ; S0 = (a ror 2) ^ (a ror 13) ^ (a ror 22)
    mov eax, r8d
    mov ebx, r8d
    mov ecx, r8d
    ror eax, 2
    ror ebx, 13
    ror ecx, 22
    xor eax, ebx
    xor eax, ecx

    ; maj = (a & b) ^ (a & c) ^ (b & c)
    mov ebx, r8d
    and ebx, r9d
    mov ecx, r8d
    and ecx, r10d
    xor ebx, ecx
    mov ecx, r9d
    and ecx, r10d
    xor ebx, ecx

    ; temp2 = S0 + maj -> EAX
    add eax, ebx

    ; Advance state registers: new_e = d + temp1; new_a = temp1 + temp2
    add r11d, r15d
    add eax, r15d

    mov r15d, r14d                          ; h = g
    mov r14d, r13d                          ; g = f
    mov r13d, r12d                          ; f = e
    mov r12d, r11d                          ; e = d + temp1
    mov r11d, r10d                          ; d = c
    mov r10d, r9d                           ; c = b
    mov r9d,  r8d                           ; b = a
    mov r8d,  eax                           ; a = temp1 + temp2

    inc esi
    cmp esi, 64
    jb  .round_loop

    ; Add compressed chunk back to H[0..7]
    add [SHA256_H_STATE + 0], r8d
    add [SHA256_H_STATE + 4], r9d
    add [SHA256_H_STATE + 8], r10d
    add [SHA256_H_STATE + 12], r11d
    add [SHA256_H_STATE + 16], r12d
    add [SHA256_H_STATE + 20], r13d
    add [SHA256_H_STATE + 24], r14d
    add [SHA256_H_STATE + 28], r15d

    ; Restore outer loop state registers
    mov r12, [SHA256_SAVE_REGS + 0]
    mov r14, [SHA256_SAVE_REGS + 8]
    mov r15, [SHA256_SAVE_REGS + 16]
    jmp .next_chunk_loop

    ; 4. Output Final 32-Byte Digest (Big-Endian Byte Order)
.finalize_digest:
    mov rdi, [SHA256_SAVE_OUT_PTR]
    xor ecx, ecx
.out_loop:
    mov eax, [SHA256_H_STATE + rcx*4]
    bswap eax
    mov [rdi + rcx*4], eax
    inc ecx
    cmp ecx, 8
    jb  .out_loop

    mov rbp, [SHA256_SAVE_RET_RIP]
    jmp rbp

; ==============================================================================
; FIPS 180-4 SHA-256 INITIAL VECTOR (H0..H7) & 64 ROUND CONSTANTS (K0..K63)
; ==============================================================================
sha256_iv_table:
    dd 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    dd 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

sha256_k_table:
    dd 1116352408, 1899447441, 3049323471, 3921009573,  961987163, 1508970993, 2453635748, 2870763221
    dd 3624381080,  310598401,  607225278, 1426881987, 1925078388, 2162078206, 2614888103, 3248222580
    dd 3835390401, 4022224774,  264347078,  604807628,  770255983, 1249150122, 1555081692, 1996064986
    dd 2554220882, 2821834349, 2952996808, 3210313671, 3336571891, 3584528711,  113926993,  338241895
    dd  666307205,  773529912, 1294757372, 1396182291, 1695183700, 1986661051, 2177026350, 2456956037
    dd 2730485921, 2820302411, 3259730800, 3345764771, 3516065817, 3600352804, 4094571909,  275423344
    dd  430227734,  506948616,  659060556,  883997877,  958139571, 1322822218, 1537002063, 1747873779
    dd 1955562222, 2024104815, 2227730452, 2361852424, 2428436474, 2756734187, 3204031479, 3329325298
