[bits 64]
[org 0x5000]  ;that document is the first so he the only one who have it! (for now Im going to put also MSR document)
;-------------------------------------------------------------------------------------------------------------------------
;           System Physical Memory Map (4KB Aligned Bare-Metal Layout)
;-------------------------------------------------------------------------------------------------------------------------
;Memory Structure:
MEM_HYPERVISOR_CODE_BASE                        EQU 0x00005000 ; 12KB: Hypervisor Core Code ([org 0x5000])
MEM_VMXON_REGION_BASE                           EQU 0x00008000 ; 4KB:  VMXON Hardware Control Region
MEM_VMCS_REGION_BASE                            EQU 0x00009000 ; 4KB:  Active Guest VMCS Region
MEM_VMCS_SHADOW_BASE                            EQU 0x0000A000 ; 4KB:  Shadow VMCS Region (Nested VMX)
MEM_GDT_TSS_BASE                                EQU 0x0000B000 ; 4KB:  Host GDT, TSS & Descriptor Pointers
MEM_IDT_FRED_BASE                               EQU 0x0000C000 ; 4KB:  Host IDT / FRED Event Delivery Page
MEM_MSR_BITMAP_BASE                             EQU 0x0000D000 ; 4KB:  MSR Permission Bitmap (Read/Write Traps)
MEM_IO_BITMAP_A_BASE                            EQU 0x0000E000 ; 4KB:  I/O Port Bitmap A (Ports 0x0000 - 0x7FFF)
MEM_IO_BITMAP_B_BASE                            EQU 0x0000F000 ; 4KB:  I/O Port Bitmap B (Ports 0x8000 - 0xFFFF)
MEM_EPT_TABLES_BASE                             EQU 0x00011000 ; 60KB: EPT PML4, PDPT, and 10x PD Array
MEM_GPT_TABLES_BASE                             EQU 0x00021000 ; 20KB: Guest Page Tables (PML4, PDPT, PD, PT)
MEM_IOMMU_APIC_BASE                             EQU 0x00095000 ; 20KB: VT-d Root/Context + Virtual-APIC Page
;-------------------------------------------------------------------------------------------------------------------------
; Unified Architecture File — Consolidated into modular blocks for maximum clarity, strict alignment, and easy navigation.
; Enjoy exploring the codebase — built to be as clean and resilient as possible.
; ------------------------------------------------------------------------------------------------------------------------


;-------------------------------------------------------------------------------------------------------------------------
;           VMXON & VMCS Regions (Hypervisor Core Control Structures)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
VMXON_REGION_BASE_ADDRESS                       EQU 0x00008000 ; 4KB Aligned: VMXON Region Physical Address
VMCS_REGION_BASE_ADDRESS                        EQU 0x00009000 ; 4KB Aligned: Active VMCS Region Physical Address
VMCS_SHADOW_REGION_BASE_ADDRESS                 EQU 0x0000A000 ; 4KB Aligned: Shadow VMCS Region (Nested VMX)

VMX_REGION_REVISION_ID_OFFSET                   EQU 0x00000000 ; Offset 0x00: 31-Bit VMCS Revision Identifier
VMX_REGION_ABORT_INDICATOR_OFFSET               EQU 0x00000004 ; Offset 0x04: 32-Bit VMX-Abort Indicator
VMX_REGION_DATA_OFFSET                          EQU 0x00000008 ; Offset 0x08: Architecture-Specific VMCS Data

MSR_IA32_FEATURE_CONTROL                        EQU 0x0000003A ; BIOS Lock & VMX Outside SMX Enable MSR
FEATURE_CONTROL_LOCK_BIT                        EQU (1 << 0)   ; Bit 0: Lock MSR Against Further Writes
FEATURE_CONTROL_VMXON_OUTSIDE_SMX               EQU (1 << 2)   ; Bit 2: Enable VMXON Outside SMX Operation

MSR_IA32_VMX_BASIC                              EQU 0x00000480 ; Basic VMX Capabilities & Revision ID MSR
VMX_BASIC_REVISION_MASK                         EQU 0x7FFFFFFF ; Bits 30:0: VMCS Revision ID Mask
VMX_BASIC_SHADOW_VMCS_BIT                       EQU (1 << 55)  ; Bit 55: Hardware Supports VMCS Shadowing

; --- CR0 Security & VMX Hardening Bits ---
CR0_PE_BIT                                      EQU (1 << 0)   ; Bit 0:  Protection Enable
CR0_MP_BIT                                      EQU (1 << 1)   ; Bit 1:  Monitor Coprocessor
CR0_NE_BIT                                      EQU (1 << 5)   ; Bit 5:  Numeric Error (Mandatory for VMXON)
CR0_WP_BIT                                      EQU (1 << 16)  ; Bit 16: Write Protect (Blocks Ring 0 Write to Read-Only Pages)
CR0_PG_BIT                                      EQU (1 << 31)  ; Bit 31: Paging Enable

; --- CR4 Security & VMX Hardening Bits ---
CR4_PAE_BIT                                     EQU (1 << 5)   ; Bit 5:  Physical Address Extension (Mandatory for 64-Bit)
CR4_PGE_BIT                                     EQU (1 << 7)   ; Bit 7:  Page Global Enable (TLB Performance)
CR4_OSFXSR_BIT                                  EQU (1 << 9)   ; Bit 9:  OS Support for FXSAVE/FXRSTOR (SSE/XMM)
CR4_OSXMMEXCPT_BIT                              EQU (1 << 10)  ; Bit 10: OS Support for Unmasked SIMD Exceptions
CR4_VMXE_BIT                                    EQU (1 << 13)  ; Bit 13: VMX Enable Bit (Mandatory for VMXON)
CR4_SMEP_BIT                                    EQU (1 << 20)  ; Bit 20: Supervisor Mode Execution Prevention (Blocks Ring 0 Exec of User Pages)
CR4_SMAP_BIT                                    EQU (1 << 21)  ; Bit 21: Supervisor Mode Access Prevention (Blocks Ring 0 Read/Write of User Pages)
CR4_CET_BIT                                     EQU (1 << 23)  ; Bit 23: Control-Flow Enforcement Technology Enable
CR4_FRED_BIT                                    EQU (1 << 32)  ; Bit 32: Flexible Return and Event Delivery Enable

;Only if you want you can use them I dont use them but Im keeping them here whether you need them
; --- VMX Fixed Control Register Constraints MSRs ---
MSR_IA32_VMX_CR0_FIXED0                         EQU 0x00000486 ; Bits Allowed to be 0 in CR0 (Must be 1 if set here)
MSR_IA32_VMX_CR0_FIXED1                         EQU 0x00000487 ; Bits Allowed to be 1 in CR0 (Must be 0 if clear here)
MSR_IA32_VMX_CR4_FIXED0                         EQU 0x00000488 ; Bits Allowed to be 0 in CR4 (Must be 1 if set here)
MSR_IA32_VMX_CR4_FIXED1                         EQU 0x00000489 ; Bits Allowed to be 1 in CR4 (Must be 0 if clear here)

;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field & Lower 32 bits MSR
; rbx = The bits into the Field
; rcx = counter & MSRS field
; rdx = data & upper 32 bits MSR
;-------------------------------------------------------------------------------------------------------------------------
; 0. Hardware VMX Activation (CR4.VMXE -> VMXON -> VMCLEAR -> VMPTRLD)
;   Note: Assumes R11 = 4KB-Aligned VMXON Region (Revision ID stamped)
;    Assumes R12 = 4KB-Aligned Guest VMCS Region (Revision ID stamped)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:


Start_VMX_Activation:
    cli

    ; 1. Enable Protection & VMX Bits in CR0 & CR4
    mov rsp, 0x200000
    mov rax, cr0
    or  rax, (CR0_PE_BIT | CR0_MP_BIT | CR0_NE_BIT | CR0_WP_BIT | CR0_PG_BIT)
    mov cr0, rax

    mov rax, cr4
    or  rax, (CR4_PAE_BIT | CR4_PGE_BIT | CR4_OSFXSR_BIT | CR4_OSXMMEXCPT_BIT | CR4_VMXE_BIT | CR4_SMEP_BIT | CR4_SMAP_BIT | CR4_CET_BIT)
    mov cr4, rax

    ; 2. Zero-Out 4KB VMXON & VMCS Regions
    cld
    xor eax, eax
    mov rdi, VMXON_REGION_BASE_ADDRESS
    mov rcx, 512
    rep stosq

    mov rdi, VMCS_REGION_BASE_ADDRESS
    mov rcx, 512
    rep stosq

    ; 3. Ensure IA32_FEATURE_CONTROL is Enabled & Locked (Skip WRMSR only if already locked to avoid #GP)
    mov ecx, MSR_IA32_FEATURE_CONTROL
    rdmsr
    test eax, FEATURE_CONTROL_LOCK_BIT
    jnz .Read_Revision_ID                           ; Already locked by BIOS/QEMU -> Safe to proceed
    ; if you not going to do this you going to get #GP and Triple Fault unless the BIOS not write on it
    or  eax, (FEATURE_CONTROL_LOCK_BIT | FEATURE_CONTROL_VMXON_OUTSIDE_SMX)
    wrmsr                                           ; Not locked yet -> Enable VMXON and lock MSR

    ; 4. Read Revision ID & Stamp Regions (R11 & R12)
    .Read_Revision_ID:
    mov ecx, MSR_IA32_VMX_BASIC
    rdmsr
    and eax, VMX_BASIC_REVISION_MASK

    mov r11, VMXON_REGION_BASE_ADDRESS
    mov [r11 + VMX_REGION_REVISION_ID_OFFSET], eax

    mov r12, VMCS_REGION_BASE_ADDRESS
    mov [r12 + VMX_REGION_REVISION_ID_OFFSET], eax

    ; 5. Execute VMXON -> VMCLEAR -> VMPTRLD 
    push r11                                        ; Push 0x00008000 onto stack ([rsp] points to it)
    vmxon [rsp]                                     ; CPU reads 0x00008000 directly from stack
    add rsp, 8                                      ; Clean stack

    push r12                                        ; Push 0x00009000 onto stack ([rsp] points to it)
    vmclear [rsp]                                   ; CPU reads 0x00009000 directly from stack
    vmptrld [rsp]                                   ; CPU loads 0x00009000 as active VMCS
    add rsp, 8                                      ; Clean stack

    ; 6. Clean Stack Footprint Below 0x200000 (Wipes Pushed Physical Pointers)
    cld
    xor eax, eax
    mov edi, 0x1FFF00                               ; Start 256 bytes below Stack Top (0x200000)
    mov ecx, 50                                     ; 32 QWORDs = 256 Bytes (0x1FFF00 -> 0x1FFFFF)
    rep stosq

