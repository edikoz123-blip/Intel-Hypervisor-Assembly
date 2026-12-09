[bits 64]
[org 0x5000]  ;that document is the first so he the only one who have it!
; ==============================================================================
; HOST-STATE AREA VMCS FIELD ENCODINGS (Hostmode-Intel.asm)
; Ordered Strictly by Field Width: 16-Bit -> 32-Bit -> 64-Bit -> Natural-Width
; ==============================================================================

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


; ------------------------------------------------------------------------------
; 1. 16-Bit Host-State Fields (Segment Selectors)
; ------------------------------------------------------------------------------
VMCS_HOST_ES_SELECTOR                           EQU 0x00000C00 ; Host ES Selector
VMCS_HOST_CS_SELECTOR                           EQU 0x00000C02 ; Host CS Selector
VMCS_HOST_SS_SELECTOR                           EQU 0x00000C04 ; Host SS Selector
VMCS_HOST_DS_SELECTOR                           EQU 0x00000C06 ; Host DS Selector
VMCS_HOST_FS_SELECTOR                           EQU 0x00000C08 ; Host FS Selector
VMCS_HOST_GS_SELECTOR                           EQU 0x00000C0A ; Host GS Selector
VMCS_HOST_TR_SELECTOR                           EQU 0x00000C0C ; Host TR Selector

; ------------------------------------------------------------------------------
; 2. 32-Bit Host-State Fields (SYSENTER CS)
; ------------------------------------------------------------------------------
VMCS_HOST_SYSENTER_CS                           EQU 0x00004C00 ; Host IA32_SYSENTER_CS

; ------------------------------------------------------------------------------
; 3. 64-Bit Host-State Fields (Control MSRs)
; ------------------------------------------------------------------------------
VMCS_HOST_PAT                                   EQU 0x00002C00 ; Host IA32_PAT (Page Attribute Table)
VMCS_HOST_EFER                                  EQU 0x00002C02 ; Host IA32_EFER (Extended Feature Enable)
VMCS_HOST_IA32_PERF_GLOBAL_CTRL                 EQU 0x00002C04 ; Host IA32_PERF_GLOBAL_CTRL
VMCS_HOST_IA32_PKRS                             EQU 0x00002C06 ; Host IA32_PKRS (Supervisor Protection Keys)

; ------------------------------------------------------------------------------
; 4. Natural-Width Host-State Fields (Control Registers, Bases, RSP & RIP)
; ------------------------------------------------------------------------------
VMCS_HOST_CR0                                   EQU 0x00006C00 ; Host CR0
VMCS_HOST_CR3                                   EQU 0x00006C02 ; Host CR3 (Hypervisor PML4 Page Table)
VMCS_HOST_CR4                                   EQU 0x00006C04 ; Host CR4
VMCS_HOST_FS_BASE                               EQU 0x00006C06 ; Host FS Base Address
VMCS_HOST_GS_BASE                               EQU 0x00006C08 ; Host GS Base Address
VMCS_HOST_TR_BASE                               EQU 0x00006C0A ; Host TR (Task Register) Base Address
VMCS_HOST_GDTR_BASE                             EQU 0x00006C0C ; Host GDTR Base Address
VMCS_HOST_IDTR_BASE                             EQU 0x00006C0E ; Host IDTR Base Address
VMCS_HOST_SYSENTER_ESP                          EQU 0x00006C10 ; Host IA32_SYSENTER_ESP
VMCS_HOST_SYSENTER_EIP                          EQU 0x00006C12 ; Host IA32_SYSENTER_EIP
VMCS_HOST_RSP                                   EQU 0x00006C14 ; Host RSP (Hypervisor Stack Top)
VMCS_HOST_RIP                                   EQU 0x00006C16 ; Host RIP (Entry Point of Handler-Intel.asm)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for the Host Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter / MSR Index
; rdx = data (High 32-bits from RDMSR)
;-------------------------------------------------------------------------------------------------------------------------
setup_host_state:
    ; ==========================================================================
    ; 1. 16-Bit Host-State Fields
    ; ==========================================================================
    mov rax, VMCS_HOST_ES_SELECTOR
    mov bx, es
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CS_SELECTOR
    mov bx, cs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_SS_SELECTOR
    mov bx, ss
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_DS_SELECTOR
    mov bx, ds
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_FS_SELECTOR
    mov bx, fs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_GS_SELECTOR
    mov bx, gs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_TR_SELECTOR
    mov rbx, 0x0018                                 ; 64-Bit TSS Selector (GDT Entry 3)
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 32-Bit Host-State Fields
    ; ==========================================================================
    mov ecx, 0x00000174                             ; MSR_IA32_SYSENTER_CS
    rdmsr
    mov rax, VMCS_HOST_SYSENTER_CS
    mov ebx, eax
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit Host-State Fields
    ; ==========================================================================
    mov ecx, 0x00000277                             ; MSR_IA32_PAT
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_PAT
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000080                             ; MSR_IA32_EFER
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_EFER
    mov rbx, rdx
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width Host-State Fields
    ; ==========================================================================
    mov rax, VMCS_HOST_CR0
    mov rbx, cr0
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CR3
    mov rbx, cr3
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CR4
    mov rbx, cr4
    vmwrite rax, rbx

    mov ecx, 0xC0000100                             ; MSR_IA32_FS_BASE
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_FS_BASE
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000101                             ; MSR_IA32_GS_BASE
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_GS_BASE
    mov rbx, rdx
    vmwrite rax, rbx

    ;                      it is going to get delete after I finish the fist test and see everything working 
    ;-------------------------------------------------------------------------------------------------------------------------

    mov rax, VMCS_HOST_TR_BASE
    mov rbx, 0x0000B100                             ; TSS_BASE_ADDRESS (From Memory Map)
    vmwrite rax, rbx

    sub rsp, 16
    sgdt [rsp]
    mov rbx, [rsp + 2]
    mov rax, VMCS_HOST_GDTR_BASE
    vmwrite rax, rbx
        
    sidt [rsp]                                      ; IDT
    mov rbx, [rsp + 2]
    mov rax, VMCS_HOST_IDTR_BASE
    vmwrite rax, rbx
    add rsp, 16

    ;-------------------------------------------------------------------------------------------------------------------------

    mov rax, VMCS_HOST_SYSENTER_ESP
    xor ebx, ebx
    vmwrite rax, rbx

    mov rax, VMCS_HOST_SYSENTER_EIP
    mov rbx, Handler_Hypervisor
    vmwrite rax, rbx

    mov rax, VMCS_HOST_RSP
    mov rbx, 0x00200000                         ; Hypervisor Clean Stack Top
    vmwrite rax, rbx

    ; VMCS_HOST_RIP (0x6C16) -> Point to Handler-Intel.asm Entry Address on file Handler-Intel.asm
