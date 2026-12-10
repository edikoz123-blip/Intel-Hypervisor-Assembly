; ==============================================================================
;        STERILE BARE-METAL TYPE-1 HYPERVISOR BOOTLOADER (PURE FLAT ASM)
; ==============================================================================
; Tailored 100% to System Physical Memory Map:
; - Hypervisor Payload Loaded & Entered at 0x00005000 ([org 0x5000])
; - Temporary Boot Page Tables placed cleanly at 0x30000 - 0x35FFF (Zero Overlap)
; ==============================================================================

[bits 16]
[org 0x7C00]

; ------------------------------------------------------------------------------
; HARDCODED STERILE MEMORY MAP (ZERO COLLISION WITH HYPERVISOR MAP)
; ------------------------------------------------------------------------------
HYP_LOAD_SEG        EQU 0x0500      ; Segment 0x0500 -> Physical 0x00005000
HYP_ENTRY_ADDR      EQU 0x00005000  ; Matches MEM_HYPERVISOR_CODE_BASE
HYP_SECTORS         EQU 8           ; Load 24 Sectors (12KB: 0x5000 - 0x7FFF)

PML4_BASE           EQU 0x30000     ; 4KB - Root PML4
PDPT_BASE           EQU 0x31000     ; 4KB - PDPT
PD_LOW_BASE         EQU 0x32000     ; 4KB - PD (0 - 1GB)
PT_LOW_BASE         EQU 0x33000     ; 4KB - PT (Maps 0x000000 - 0x1FFFFF)
PT_IOMMU_BASE       EQU 0x34000     ; 4KB - PT (Maps 0xFED00000 VT-d)
PD_IOMMU_BASE       EQU 0x35000     ; 4KB - PD (3GB - 4GB)

; ==============================================================================
; STAGE 1: 16-BIT REAL MODE BOOTSTRAP
; ==============================================================================
start_16:
    cli
    cld
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov sp, 0x7C00                  ; Temporary BIOS INT 13h stack below MBR

    ; Load 12KB Hypervisor Core directly to Physical 0x00005000
    mov ax, HYP_LOAD_SEG
    mov es, ax
    xor bx, bx
    mov ah, 0x02                    ; BIOS Read Sectors
    mov al, HYP_SECTORS             ; 24 Sectors (12KB: 0x5000 - 0x7FFF)
    mov ch, 0                       ; Cylinder 0
    mov dh, 0                       ; Head 0
    mov cl, 2                       ; Sector 2
    int 0x13

    xor ax, ax
    mov es, ax

    ; Enable Fast A20 Gate
    in  al, 0x92
    or  al, 0x02
    out 0x92, al

    ; Load GDT and switch to 32-Bit Protected Mode
    lgdt [gdtr]
    mov eax, cr0
    or  eax, 0x01
    mov cr0, eax
    jmp 0x08:start_32

; ==============================================================================
; STAGE 2: 32-BIT PROTECTED MODE & STERILE 4KB PAGING
; ==============================================================================
[bits 32]
start_32:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    xor ax, ax
    mov fs, ax
    mov gs, ax

    ; Zero out Boot Page Table zones (0x30000 to 0x36000 = 24KB = 6144 DWORDs)
    mov edi, PML4_BASE
    mov ecx, 6144
    xor eax, eax
    rep stosd

    ; Link PML4 -> PDPT -> PD_LOW -> PT_LOW (Present + R/W = 0x03)
    mov dword [PML4_BASE],   PDPT_BASE   | 0x03
    mov dword [PDPT_BASE],   PD_LOW_BASE | 0x03
    mov dword [PD_LOW_BASE], PT_LOW_BASE | 0x03

    ; Map First 2MB (512 x 4KB Pages: 0x000000 - 0x1FFFFF)
    mov edi, PT_LOW_BASE
    mov eax, 0x00000003             ; Physical 0x0 + Present + R/W
    mov ecx, 512
.map_low_4k:
    mov [edi], eax
    add edi, 8
    add eax, 0x1000
    dec ecx
    jnz .map_low_4k

    ; Map VT-d IOMMU Region (0xFED00000) in strict 4KB pages
    mov dword [PDPT_BASE + (3 * 8)],     PD_IOMMU_BASE | 0x03
    mov dword [PD_IOMMU_BASE + (502 * 8)], PT_IOMMU_BASE | 0x03

    mov edi, PT_IOMMU_BASE
    mov eax, 0xFED00013             ; Physical 0xFED00000 + Present + R/W + PCD
    mov ecx, 512
.map_iommu_4k:
    mov [edi], eax
    add edi, 8
    add eax, 0x1000
    dec ecx
    jnz .map_iommu_4k

    ; Activate 64-Bit Long Mode (CR3 -> PAE -> EFER.LME -> CR0.PG)
    mov eax, PML4_BASE
    mov cr3, eax

    mov eax, cr4
    or  eax, (1 << 5)               ; CR4.PAE
    mov cr4, eax

    mov ecx, 0xC0000080             ; IA32_EFER
    rdmsr
    or  eax, (1 << 8)               ; EFER.LME
    wrmsr

    mov eax, cr0
    or  eax, (1 << 31)              ; CR0.PG
    mov cr0, eax

    jmp 0x18:start_64

; ==============================================================================
; STAGE 3: 64-BIT LONG MODE HANDOFF (ZERO STACK / ZERO NOISE)
; ==============================================================================
[bits 64]
start_64:
    xor eax, eax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    xor rsp, rsp                    ; Hardware guard: Zero stack pointer
    xor rbp, rbp
    xor rbx, rbx
    xor rcx, rcx
    xor rdx, rdx
    xor rsi, rsi
    xor rdi, rdi

    mov rax, HYP_ENTRY_ADDR         ; Jump cleanly to 0x00005000 ([org 0x5000])
    jmp rax

; ==============================================================================
; MINIMAL GDT (32-BIT TRANSITION + 64-BIT CODE)
; ==============================================================================
align 8
gdt:
    dq 0x0000000000000000           ; 0x00: Null
    dq 0x00CF9A000000FFFF           ; 0x08: 32-Bit Code
    dq 0x00CF92000000FFFF           ; 0x10: 32-Bit Data
    dq 0x0020980000000000           ; 0x18: 64-Bit Code (L-Bit only)
gdt_end:

gdtr:
    dw gdt_end - gdt - 1
    dd gdt

times 510 - ($ - $$) db 0
dw 0xAA55
