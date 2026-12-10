[bits 64]
[org 0x5000]  ;that document is the first so he the only one who have it! (for now Im going to put also MSR document)
;-------------------------------------------------------------------------------------------------------------------------
;                   System Physical Memory Map (4KB Aligned Bare-Metal Layout)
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
;                   VMXON & VMCS Regions (Hypervisor Core Control Structures)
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




;                                             Host Mode
;-------------------------------------------------------------------------------------------------------------------------






; ==============================================================================
; HOST-STATE AREA VMCS FIELD ENCODINGS (Hostmode-Intel.asm)
; Ordered Strictly by Field Width: 16-Bit -> 32-Bit -> 64-Bit -> Natural-Width
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; 1.                    16-Bit Host-State Fields (Segment Selectors)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_ES_SELECTOR                           EQU 0x00000C00 ; Host ES Selector
VMCS_HOST_CS_SELECTOR                           EQU 0x00000C02 ; Host CS Selector
VMCS_HOST_SS_SELECTOR                           EQU 0x00000C04 ; Host SS Selector
VMCS_HOST_DS_SELECTOR                           EQU 0x00000C06 ; Host DS Selector
VMCS_HOST_FS_SELECTOR                           EQU 0x00000C08 ; Host FS Selector
VMCS_HOST_GS_SELECTOR                           EQU 0x00000C0A ; Host GS Selector
VMCS_HOST_TR_SELECTOR                           EQU 0x00000C0C ; Host TR Selector

;-------------------------------------------------------------------------------------------------------------------------
; 2.                        32-Bit Host-State Fields (SYSENTER CS)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_SYSENTER_CS                           EQU 0x00004C00 ; Host IA32_SYSENTER_CS

;-------------------------------------------------------------------------------------------------------------------------
; 3.                        64-Bit Host-State Fields (Control MSRs)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_PAT                                   EQU 0x00002C00 ; Host IA32_PAT (Page Attribute Table)
VMCS_HOST_EFER                                  EQU 0x00002C02 ; Host IA32_EFER (Extended Feature Enable)
VMCS_HOST_IA32_PERF_GLOBAL_CTRL                 EQU 0x00002C04 ; Host IA32_PERF_GLOBAL_CTRL
VMCS_HOST_IA32_PKRS                             EQU 0x00002C06 ; Host IA32_PKRS (Supervisor Protection Keys)

;-------------------------------------------------------------------------------------------------------------------------
; 4.                Natural-Width Host-State Fields (Control Registers, Bases, RSP & RIP)
;-------------------------------------------------------------------------------------------------------------------------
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






;                                           Guest Mode       
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; GUEST-STATE AREA VMCS FIELD ENCODINGS (Guestmode-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit Guest-State Fields (Selectors & Interrupt Status)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_SELECTOR                          EQU 0x00000800 ; Guest ES Selector
VMCS_GUEST_CS_SELECTOR                          EQU 0x00000802 ; Guest CS Selector
VMCS_GUEST_SS_SELECTOR                          EQU 0x00000804 ; Guest SS Selector
VMCS_GUEST_DS_SELECTOR                          EQU 0x00000806 ; Guest DS Selector
VMCS_GUEST_FS_SELECTOR                          EQU 0x00000808 ; Guest FS Selector
VMCS_GUEST_GS_SELECTOR                          EQU 0x0000080A ; Guest GS Selector
VMCS_GUEST_LDTR_SELECTOR                        EQU 0x0000080C ; Guest LDTR Selector
VMCS_GUEST_TR_SELECTOR                          EQU 0x0000080E ; Guest TR Selector
VMCS_GUEST_INTERRUPT_STATUS                     EQU 0x00000810 ; Guest Interrupt Status (RVI / SVI)

; ------------------------------------------------------------------------------
; 2. 32-Bit Guest-State Fields (Limits, Access Rights & Activity State)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_LIMIT                             EQU 0x00004800 ; Guest ES Segment Limit
VMCS_GUEST_CS_LIMIT                             EQU 0x00004802 ; Guest CS Segment Limit
VMCS_GUEST_SS_LIMIT                             EQU 0x00004804 ; Guest SS Segment Limit
VMCS_GUEST_DS_LIMIT                             EQU 0x00004806 ; Guest DS Segment Limit
VMCS_GUEST_FS_LIMIT                             EQU 0x00004808 ; Guest FS Segment Limit
VMCS_GUEST_GS_LIMIT                             EQU 0x0000480A ; Guest GS Segment Limit (Added)
VMCS_GUEST_LDTR_LIMIT                           EQU 0x0000480C ; Guest LDTR Segment Limit (Added)
VMCS_GUEST_TR_LIMIT                             EQU 0x0000480E ; Guest TR Segment Limit (Fixed from 0x481C)
VMCS_GUEST_GDTR_LIMIT                           EQU 0x00004810 ; Guest GDTR Limit (Added)
VMCS_GUEST_IDTR_LIMIT                           EQU 0x00004812 ; Guest IDTR Limit (Added)
VMCS_GUEST_ES_ACCESS_RIGHTS                     EQU 0x00004814 ; Guest ES Access Rights (Added)
VMCS_GUEST_CS_ACCESS_RIGHTS                     EQU 0x00004816 ; Guest CS Access Rights (Added)
VMCS_GUEST_SS_ACCESS_RIGHTS                     EQU 0x00004818 ; Guest SS Access Rights (Added)
VMCS_GUEST_DS_ACCESS_RIGHTS                     EQU 0x0000481A ; Guest DS Access Rights (Added)
VMCS_GUEST_FS_ACCESS_RIGHTS                     EQU 0x0000481C ; Guest FS Access Rights (Added)
VMCS_GUEST_GS_ACCESS_RIGHTS                     EQU 0x0000481E ; Guest GS Access Rights (Added)
VMCS_GUEST_LDTR_ACCESS_RIGHTS                   EQU 0x00004820 ; Guest LDTR Access Rights
VMCS_GUEST_TR_ACCESS_RIGHTS                     EQU 0x00004822 ; Guest TR Access Rights
VMCS_GUEST_INTERRUPTIBILITY_STATE               EQU 0x00004824 ; Guest Interruptibility State
VMCS_GUEST_ACTIVITY_STATE                       EQU 0x00004826 ; Guest Activity State (0 = Active)
VMCS_GUEST_SMBASE                               EQU 0x00004828 ; Guest SMBASE
VMCS_GUEST_SYSENTER_CS                          EQU 0x0000482A ; Guest IA32_SYSENTER_CS
VMCS_GUEST_VMX_PREEMPTION_TIMER_VALUE           EQU 0x0000482E ; Guest VMX-Preemption Timer Value

; ------------------------------------------------------------------------------
; 3. 64-Bit Guest-State Fields (Link Pointer, MSRs & PDPTEs)
; ------------------------------------------------------------------------------
VMCS_GUEST_VMCS_LINK_POINTER                    EQU 0x00002800 ; VMCS Link Pointer (Set to 0xFFFFFFFFFFFFFFFF)
VMCS_GUEST_DEBUGCTL                             EQU 0x00002802 ; Guest IA32_DEBUGCTL
VMCS_GUEST_PAT                                  EQU 0x00002804 ; Guest IA32_PAT
VMCS_GUEST_EFER                                 EQU 0x00002806 ; Guest IA32_EFER
VMCS_GUEST_PERF_GLOBAL_CTRL                     EQU 0x00002808 ; Guest IA32_PERF_GLOBAL_CTRL
VMCS_GUEST_PDPTE0                               EQU 0x0000280A ; Guest PDPTE0 (For PAE Paging)
VMCS_GUEST_PDPTE1                               EQU 0x0000280C ; Guest PDPTE1
VMCS_GUEST_PDPTE2                               EQU 0x0000280E ; Guest PDPTE2
VMCS_GUEST_PDPTE3                               EQU 0x00002810 ; Guest PDPTE3
VMCS_GUEST_IA32_BNDCFGS                         EQU 0x00002812 ; Guest IA32_BNDCFGS (Corrected from 0x682C)
VMCS_GUEST_IA32_RTIT_CTL                        EQU 0x00002814 ; Guest IA32_RTIT_CTL (Corrected from 0x682E)
VMCS_GUEST_IA32_LBR_CTL                         EQU 0x00002816 ; Guest IA32_LBR_CTL
VMCS_GUEST_IA32_PKRS                            EQU 0x00002818 ; Guest IA32_PKRS (Supervisor Protection Keys)

; ------------------------------------------------------------------------------
; 4. Natural-Width Guest-State Fields (Control Registers, Bases, RSP, RIP, RFLAGS)
; ------------------------------------------------------------------------------
VMCS_GUEST_CR0                                  EQU 0x00006800 ; Guest CR0
VMCS_GUEST_CR3                                  EQU 0x00006802 ; Guest CR3
VMCS_GUEST_CR4                                  EQU 0x00006804 ; Guest CR4
VMCS_GUEST_ES_BASE                              EQU 0x00006806 ; Guest ES Base Address
VMCS_GUEST_CS_BASE                              EQU 0x00006808 ; Guest CS Base Address
VMCS_GUEST_SS_BASE                              EQU 0x0000680A ; Guest SS Base Address
VMCS_GUEST_DS_BASE                              EQU 0x0000680C ; Guest DS Base Address
VMCS_GUEST_FS_BASE                              EQU 0x0000680E ; Guest FS Base Address
VMCS_GUEST_GS_BASE                              EQU 0x00006810 ; Guest GS Base Address
VMCS_GUEST_LDTR_BASE                            EQU 0x00006812 ; Guest LDTR Base Address
VMCS_GUEST_TR_BASE                              EQU 0x00006814 ; Guest TR Base Address
VMCS_GUEST_GDTR_BASE                            EQU 0x00006816 ; Guest GDTR Base Address
VMCS_GUEST_IDTR_BASE                            EQU 0x00006818 ; Guest IDTR Base Address
VMCS_GUEST_DR7                                  EQU 0x0000681A ; Guest DR7
VMCS_GUEST_RSP                                  EQU 0x0000681C ; Guest RSP
VMCS_GUEST_RIP                                  EQU 0x0000681E ; Guest RIP
VMCS_GUEST_RFLAGS                               EQU 0x00006820 ; Guest RFLAGS (Bit 1 must be 1)
VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS             EQU 0x00006822 ; Guest Pending Debug Exceptions
VMCS_GUEST_SYSENTER_ESP                         EQU 0x00006824 ; Guest IA32_SYSENTER_ESP
VMCS_GUEST_SYSENTER_EIP                         EQU 0x00006826 ; Guest IA32_SYSENTER_EIP


;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for the Guest Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter / MSR Index
; rdx = data (High 32-bits from RDMSR)
;-------------------------------------------------------------------------------------------------------------------------
setup_guest_state:
    ; ==========================================================================
    ; 1. 16-Bit Guest-State Fields (Selectors & Interrupt Status)
    ; ==========================================================================
    mov rax, VMCS_GUEST_CS_SELECTOR
    mov rbx, 0x0008                                 ; 64-Bit Guest Code Selector
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_DS_SELECTOR
    mov rbx, 0x0010                                 ; 64-Bit Guest Data Selector
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_ES_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_SELECTOR
    vmwrite rax, rbx

    xor rbx, rbx
    mov rax, VMCS_GUEST_LDTR_SELECTOR
    vmwrite rax, rbx                                ; LDTR Unused (0)

    mov rax, VMCS_GUEST_TR_SELECTOR
    mov rbx, 0x0018                                 ; 64-Bit Guest TSS Selector (Must be non-zero)
    vmwrite rax, rbx

    xor rbx, rbx
    mov rax, VMCS_GUEST_INTERRUPT_STATUS
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 32-Bit Guest-State Fields (Limits, Access Rights & Activity State)
    ; ==========================================================================
    mov rbx, 0xFFFFFFFF                             ; Flat 4GB Limit (Ignored in 64-bit, required valid)
    mov rax, VMCS_GUEST_CS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_DS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ES_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_LIMIT
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_LDTR_LIMIT
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_TR_LIMIT
    mov rbx, 0x00000067                             ; Minimum 64-Bit TSS Limit (104 Bytes - 1)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_GDTR_LIMIT
    mov rbx, 0x0000003F
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_IDTR_LIMIT
    mov rbx, 0x00000FFF
    vmwrite rax, rbx

    ; --- Access Rights (Crucial for Intel VMLAUNCH Checks!) ---
    mov rax, VMCS_GUEST_CS_ACCESS_RIGHTS
    mov rbx, 0x0000A09B                             ; 64-Bit Code: Present, Ring 0, Exec/Read, L=1, D=0, G=1
    vmwrite rax, rbx

    mov rbx, 0x0000C093                             ; 64-Bit Data: Present, Ring 0, Read/Write, D/B=1, G=1
    mov rax, VMCS_GUEST_DS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ES_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_ACCESS_RIGHTS
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_LDTR_ACCESS_RIGHTS
    mov rbx, 0x00010000                             ; Bit 16 = 1 (Unusable LDTR - Mandatory when unused)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_TR_ACCESS_RIGHTS
    mov rbx, 0x0000008B                             ; 64-Bit Busy TSS: Present, Ring 0, Type=11 (0xB)
    vmwrite rax, rbx

    xor rbx, rbx
    mov rax, VMCS_GUEST_INTERRUPTIBILITY_STATE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ACTIVITY_STATE
    vmwrite rax, rbx                                ; 0 = Active State
    mov rax, VMCS_GUEST_SMBASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_CS
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit Guest-State Fields (Link Pointer & MSRs)
    ; ==========================================================================
    mov rax, VMCS_GUEST_VMCS_LINK_POINTER
    mov rbx, 0xFFFFFFFFFFFFFFFF                     ; Mandatory -1 when VMCS Shadowing is not linked
    vmwrite rax, rbx

    xor rbx, rbx
    mov rax, VMCS_GUEST_DEBUGCTL
    vmwrite rax, rbx

    mov ecx, 0x00000277                             ; Copy PAT from Host
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_GUEST_PAT
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000080                             ; Copy EFER (LME + LMA) from Host for 64-Bit Guest
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_GUEST_EFER
    mov rbx, rdx
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width Guest-State Fields (Control Registers, Bases, RSP, RIP, RFLAGS)
    ; ==========================================================================
    mov rax, VMCS_GUEST_CR0                         ; Yeah I absolutely dont care if the hackers going to know my CR0 or cr4 or the defenses
                                                    ; I count strong defenses by their ability that everything is already in the table
                                                    ; and it is still so hard to breach in
    mov rbx, cr0
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_CR3
    mov rbx, cr3                                    ; Temporary: Share Host Page Tables for 1st QEMU Test
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_CR4
    mov rbx, cr4
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_ES_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_CS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_DS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_LDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_TR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_IDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_ESP
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_EIP
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_DR7
    mov rbx, 0x00000400                             ; Mandatory Architectural Default for DR7
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_RFLAGS
    mov rbx, 0x00000002                             ; Bit 1 MUST be 1, IF=0 (Interrupts disabled for 1st test)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_RSP
    mov rbx, 0x00210000                             ; Dedicated Guest Stack Top (Separate from Host 0x200000)
    vmwrite rax, rbx

    ; VMCS_GUEST_RIP (0x681E) -> Point this to your Guest payload entry label!








;                                            VM-ENTRY
;-------------------------------------------------------------------------------------------------------------------------


; ==============================================================================
; VM-ENTRY CONTROL FIELDS & BITMASKS (VM-Entry-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012 ; Primary VM-Entry Controls
VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT                EQU 0x00004014 ; Number of MSRs to Load on VM-Entry
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016 ; VM-Entry Interruption-Information Field
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018 ; VM-Entry Exception Error Code
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A ; VM-Entry Instruction Length

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR                 EQU 0x0000200A ; Physical Addr of VM-Entry MSR-Load Area

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSRs for VM-Entry Controls (Allowed-0 / Allowed-1)
; ------------------------------------------------------------------------------
MSR_IA32_VMX_BASIC                              EQU 0x00000480 ; Bit 55: Indicates if TRUE_ENTRY_CTLS is supported
MSR_IA32_VMX_ENTRY_CTLS                         EQU 0x00000484 ; Legacy VM-Entry Controls Capability MSR
MSR_IA32_VMX_TRUE_ENTRY_CTLS                    EQU 0x00000490 ; True VM-Entry Controls Capability MSR (Modern CPUs)

VMX_BASIC_TRUE_CTLS_BIT                         EQU (1 << 23)  ; Bit 23 of EDX (Bit 55 of MSR_IA32_VMX_BASIC)

; ==============================================================================
; VMCS_CTRL_VMENTRY_CONTROLS (0x00004012) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_DEBUG_CONTROLS                  EQU (1 << 2)   ; Bit 2  (0x00000004): Load DR7 & IA32_DEBUGCTL on VM-Entry
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_IA32E_MODE_GUEST                     EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Guest Enters in 64-Bit Long Mode (Mandatory!)
ENTRY_CTRL_ENTRY_TO_SMM                         EQU (1 << 10)  ; Bit 10 (0x00000400): Entry to SMM (Keep 0 for Normal Guest)
ENTRY_CTRL_DEACTIVATE_DUAL_MONITOR              EQU (1 << 11)  ; Bit 11 (0x00000800): Deactivate Dual-Monitor Treatment (Keep 0)
; Bit 12     - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL           EQU (1 << 13)  ; Bit 13 (0x00002000): Load Guest IA32_PERF_GLOBAL_CTRL on VM-Entry
ENTRY_CTRL_LOAD_IA32_PAT                        EQU (1 << 14)  ; Bit 14 (0x00004000): Load Guest IA32_PAT on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_EFER                       EQU (1 << 15)  ; Bit 15 (0x00008000): Load Guest IA32_EFER on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_BNDCFGS                    EQU (1 << 16)  ; Bit 16 (0x00010000): Load Guest IA32_BNDCFGS (Intel MPX - Deprecated, Keep 0)
ENTRY_CTRL_CONCEAL_VMX_FROM_PT                  EQU (1 << 17)  ; Bit 17 (0x00020000): Conceal VMX Non-Root from Intel Processor Trace (Stealth)
ENTRY_CTRL_LOAD_IA32_RTIT_CTL                   EQU (1 << 18)  ; Bit 18 (0x00040000): Load Guest IA32_RTIT_CTL on VM-Entry
; Bit 19     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_CET_STATE                       EQU (1 << 20)  ; Bit 20 (0x00100000): Load Guest CET State (SSP & S_CET) on VM-Entry
; Bit 21     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_PKRS                            EQU (1 << 22)  ; Bit 22 (0x00400000): Load Guest IA32_PKRS (Supervisor Keys) on VM-Entry
; Bits 31:23 - Reserved                 : Must be 0

; --- Pre-Built Configuration Masks ---
ENTRY_CTRL_BASE_64BIT_MASK                      EQU (ENTRY_CTRL_IA32E_MODE_GUEST | ENTRY_CTRL_LOAD_IA32_EFER | ENTRY_CTRL_LOAD_IA32_PAT)
ENTRY_CTRL_FULL_HARDENED_MASK                   EQU (ENTRY_CTRL_BASE_64BIT_MASK | ENTRY_CTRL_CONCEAL_VMX_FROM_PT | ENTRY_CTRL_LOAD_CET_STATE | ENTRY_CTRL_LOAD_PKRS)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Entry Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index
; rdx = MSR High 32-Bits (Allowed-1 Mask)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmentry_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Entry Control Fields
    ; ==========================================================================
    ; Adjust against Hardware TRUE_ENTRY_CTLS (Forces mandatory reserved 1-bits)
    mov rbx, ENTRY_CTRL_BASE_64BIT_MASK
    mov ecx, MSR_IA32_VMX_TRUE_ENTRY_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits

    mov rax, VMCS_CTRL_VMENTRY_CONTROLS
    vmwrite rax, rbx


    xor ebx, ebx
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMENTRY_INTERRUPTION_INFO
    vmwrite rax, rbx                                ; Bit 31 = 0 (No pending event injection)

    mov rax, VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 64-Bit VM-Entry Control Fields
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR
    vmwrite rax, rbx













;                                           VM-Exit
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; 3. VM-EXIT CONTROLS (Host Transition & MSR Save/Load) (VM-Exit-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_CONTROLS                       EQU 0x0000400C ; Primary VM-Exit Controls
VMCS_CTRL_VMEXIT_MSR_STORE_COUNT                EQU 0x0000400E ; Number of MSRs to Store on VM-Exit
VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT                 EQU 0x00004010 ; Number of MSRs to Load on VM-Exit

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_MSR_STORE_ADDR                 EQU 0x00002006 ; Physical Addr of VM-Exit MSR-Store Area
VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR                  EQU 0x00002008 ; Physical Addr of VM-Exit MSR-Load Area
VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS            EQU 0x00002044 ; Secondary VM-Exit Controls (64-Bit)

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSR for VM-Exit Controls
; ------------------------------------------------------------------------------
MSR_IA32_VMX_TRUE_EXIT_CTLS                     EQU 0x0000048F ; True VM-Exit Controls Capability MSR (Allowed-0 / Allowed-1)

; ==============================================================================
; VMCS_CTRL_VMEXIT_CONTROLS (0x0000400C) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_DEBUG_CONTROLS                   EQU (1 << 2)   ; Bit 2  (0x00000004): Save Guest DR7 & IA32_DEBUGCTL on VM-Exit
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_HOST_ADDR_SPACE_SIZE                  EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Host Enters in 64-Bit Long Mode (Mandatory!)
; Bits 11:10 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL            EQU (1 << 12)  ; Bit 12 (0x00001000): Load Host IA32_PERF_GLOBAL_CTRL on VM-Exit
; Bits 14:13 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_ACK_INTERRUPT_ON_EXIT                 EQU (1 << 15)  ; Bit 15 (0x00008000): Acknowledge External Interrupt on VM-Exit
; Bits 17:16 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_IA32_PAT                         EQU (1 << 18)  ; Bit 18 (0x00040000): Save Guest IA32_PAT on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_PAT                         EQU (1 << 19)  ; Bit 19 (0x00080000): Load Host IA32_PAT on VM-Exit (Active)
EXIT_CTRL_SAVE_IA32_EFER                        EQU (1 << 20)  ; Bit 20 (0x00100000): Save Guest IA32_EFER on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_EFER                        EQU (1 << 21)  ; Bit 21 (0x00200000): Load Host IA32_EFER on VM-Exit (Active)
EXIT_CTRL_SAVE_PREEMPTION_TIMER                 EQU (1 << 22)  ; Bit 22 (0x00400000): Save VMX-Preemption Timer Value on VM-Exit
EXIT_CTRL_CLEAR_IA32_BNDCFGS                    EQU (1 << 23)  ; Bit 23 (0x00800000): Clear IA32_BNDCFGS on VM-Exit
EXIT_CTRL_CONCEAL_VMX_FROM_PT                   EQU (1 << 24)  ; Bit 24 (0x01000000): Conceal VMX Non-Root from Intel Processor Trace
EXIT_CTRL_CLEAR_IA32_RTIT_CTL                   EQU (1 << 25)  ; Bit 25 (0x02000000): Clear IA32_RTIT_CTL on VM-Exit
; Bits 27:26 - Reserved                 : Must be 0
EXIT_CTRL_LOAD_CET_STATE                        EQU (1 << 28)  ; Bit 28 (0x10000000): Load Host CET State on VM-Exit
EXIT_CTRL_LOAD_PKRS                             EQU (1 << 29)  ; Bit 29 (0x20000000): Load Host IA32_PKRS on VM-Exit
; Bit 30     - Reserved                 : Must be 0
EXIT_CTRL_ACTIVATE_SECONDARY_CONTROLS           EQU (1 << 31)  ; Bit 31 (0x80000000): Activate 64-Bit Secondary VM-Exit Controls

; --- Pre-Built Configuration Masks ---
EXIT_CTRL_BASE_64BIT_MASK                       EQU (EXIT_CTRL_HOST_ADDR_SPACE_SIZE | EXIT_CTRL_SAVE_IA32_PAT | EXIT_CTRL_LOAD_IA32_PAT | EXIT_CTRL_SAVE_IA32_EFER | EXIT_CTRL_LOAD_IA32_EFER)
EXIT_CTRL_FULL_HARDENED_MASK                    EQU (EXIT_CTRL_BASE_64BIT_MASK | EXIT_CTRL_ACK_INTERRUPT_ON_EXIT | EXIT_CTRL_CONCEAL_VMX_FROM_PT | EXIT_CTRL_LOAD_CET_STATE | EXIT_CTRL_LOAD_PKRS)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Exit Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index (0x48F)
; rdx = MSR Allowed-1 Bits (High 32-Bits)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmexit_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Exit Control Fields
    ; ==========================================================================
    mov rbx, EXIT_CTRL_BASE_64BIT_MASK              ; Phase 1: 64-Bit Host + Save/Load EFER & PAT
    mov ecx, MSR_IA32_VMX_TRUE_EXIT_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits

    mov rax, VMCS_CTRL_VMEXIT_CONTROLS
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_COUNT
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 64-Bit VM-Exit Control Fields
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_ADDR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS
    vmwrite rax, rbx







;                                               VM-Execution
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; VM-EXECUTION CONTROL FIELDS & BITMASKS (VM-Execution-Controls.asm)
; Ordered Strictly by Field Width: 16-Bit -> 32-Bit -> 64-Bit -> Natural-Width
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VPID                                  EQU 0x00000000 ; Virtual-Processor Identifier (VPID)
VMCS_CTRL_POSTED_INTR_NV                        EQU 0x00000002 ; Posted-Interrupt Notification Vector

; ------------------------------------------------------------------------------
; 2. 32-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_PIN_BASED_VM_EXEC                     EQU 0x00004000 ; Pin-Based VM-Execution Controls
VMCS_CTRL_PROC_BASED_VM_EXEC                    EQU 0x00004002 ; Primary Processor-Based VM-Execution Controls
VMCS_CTRL_EXCEPTION_BITMAP                      EQU 0x00004004 ; Exception Bitmap (Bits 0..31 -> #DE..#VE)
VMCS_CTRL_PF_ERROR_CODE_MASK                    EQU 0x00004006 ; Page-Fault Error-Code Mask
VMCS_CTRL_PF_ERROR_CODE_MATCH                   EQU 0x00004008 ; Page-Fault Error-Code Match
VMCS_CTRL_CR3_TARGET_COUNT                      EQU 0x0000400A ; CR3-Target Count (0 = Exit on All CR3 Writes)
VMCS_CTRL_PROC_BASED_VM_EXEC2                   EQU 0x0000401E ; Secondary Processor-Based VM-Execution Controls
VMCS_CTRL_PLE_GAP                               EQU 0x00004020 ; Pause-Loop Exiting (PLE) Gap
VMCS_CTRL_PLE_WINDOW                            EQU 0x00004022 ; Pause-Loop Exiting (PLE) Window

; ------------------------------------------------------------------------------
; 3. 64-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_IO_BITMAP_A                           EQU 0x00002000 ; 64-Bit I/O Bitmap A Address (Ports 0x0000-0x7FFF)
VMCS_CTRL_IO_BITMAP_B                           EQU 0x00002002 ; 64-Bit I/O Bitmap B Address (Ports 0x8000-0xFFFF)
VMCS_CTRL_MSR_BITMAP                            EQU 0x00002004 ; 64-Bit MSR Permission Bitmap Address
VMCS_CTRL_EXECUTIVE_VMCS_PTR                    EQU 0x0000200C ; Executive-VMCS Pointer (SMM Dual-Monitor)
VMCS_CTRL_TSC_OFFSET                            EQU 0x00002010 ; 64-Bit TSC Offset
VMCS_CTRL_VIRTUAL_APIC_ADDR                     EQU 0x00002012 ; Virtual-APIC Page Address
VMCS_CTRL_APIC_ACCESS_ADDR                      EQU 0x00002014 ; APIC-Access Page Address
VMCS_CTRL_POSTED_INTR_DESC_ADDR                 EQU 0x00002016 ; Posted-Interrupt Descriptor Address
VMCS_CTRL_VM_FUNCTION_CONTROLS                  EQU 0x00002018 ; VM-Function Controls (Bit 0 = EPTP Switching)
VMCS_CTRL_EPT_POINTER                           EQU 0x0000201A ; 64-Bit EPT Pointer (EPTP)
VMCS_CTRL_EOI_EXIT_BITMAP_0                     EQU 0x0000201C ; EOI-Exit Bitmap 0 (Vectors 0..63)
VMCS_CTRL_EOI_EXIT_BITMAP_1                     EQU 0x0000201E ; EOI-Exit Bitmap 1 (Vectors 64..127)
VMCS_CTRL_EOI_EXIT_BITMAP_2                     EQU 0x00002020 ; EOI-Exit Bitmap 2 (Vectors 128..191)
VMCS_CTRL_EOI_EXIT_BITMAP_3                     EQU 0x00002022 ; EOI-Exit Bitmap 3 (Vectors 192..255)
VMCS_CTRL_EPTP_LIST_ADDR                        EQU 0x00002024 ; EPTP-List Address (For VMFUNC Switching)
VMCS_CTRL_VMREAD_BITMAP_ADDR                    EQU 0x00002026 ; VMREAD-Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VMWRITE_BITMAP_ADDR                   EQU 0x00002028 ; VMWRITE-Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VE_INFO_ADDR                          EQU 0x0000202A ; Virtualization-Exception (#VE) Info Address
VMCS_CTRL_XSS_EXITING_BITMAP                    EQU 0x0000202C ; XSS-Exiting Bitmap
VMCS_CTRL_ENCLS_EXITING_BITMAP                  EQU 0x0000202E ; ENCLS-Exiting Bitmap
VMCS_CTRL_TSC_MULTIPLIER                        EQU 0x00002032 ; TSC Multiplier
VMCS_CTRL_PROC_BASED_VM_EXEC3                   EQU 0x00002034 ; Tertiary Processor-Based VM-Execution Controls (HLAT)

; ------------------------------------------------------------------------------
; 4. Natural-Width VM-Execution Control Fields (CR0/CR4 Guest/Host Masks)
; ------------------------------------------------------------------------------
VMCS_CTRL_CR0_GUEST_HOST_MASK                   EQU 0x00006000 ; CR0 Guest/Host Mask (1 = Host Owns Bit)
VMCS_CTRL_CR4_GUEST_HOST_MASK                   EQU 0x00006002 ; CR4 Guest/Host Mask (1 = Host Owns Bit)
VMCS_CTRL_CR0_READ_SHADOW                       EQU 0x00006004 ; CR0 Read Shadow (Value Guest Sees on Read)
VMCS_CTRL_CR4_READ_SHADOW                       EQU 0x00006006 ; CR4 Read Shadow (Value Guest Sees on Read)
VMCS_CTRL_CR3_TARGET_VALUE_0                    EQU 0x00006008 ; CR3-Target Value 0
VMCS_CTRL_CR3_TARGET_VALUE_1                    EQU 0x0000600A ; CR3-Target Value 1
VMCS_CTRL_CR3_TARGET_VALUE_2                    EQU 0x0000600C ; CR3-Target Value 2
VMCS_CTRL_CR3_TARGET_VALUE_3                    EQU 0x0000600E ; CR3-Target Value 3

; ------------------------------------------------------------------------------
; 5. Hardware Capability MSRs for Execution Controls (Allowed-0 / Allowed-1)
; ------------------------------------------------------------------------------
MSR_IA32_VMX_TRUE_PINBASED_CTLS                 EQU 0x0000048D ; True Pin-Based Execution Controls MSR
MSR_IA32_VMX_TRUE_PROCBASED_CTLS                EQU 0x0000048E ; True Primary Processor-Based Controls MSR
MSR_IA32_VMX_PROCBASED_CTLS2                    EQU 0x0000048B ; Secondary Processor-Based Controls MSR
MSR_IA32_VMX_PROCBASED_CTLS3                    EQU 0x00000492 ; Tertiary Processor-Based Controls MSR

; ------------------------------------------------------------------------------
; 6. Control Bitmasks (Pin-Based, Primary, Secondary)
; ------------------------------------------------------------------------------
PIN_EXEC_EXTERNAL_INTR_EXITING                  EQU (1 << 0)   ; Exit on External Hardware Interrupts
PIN_EXEC_NMI_EXITING                            EQU (1 << 3)   ; Exit on Non-Maskable Interrupts (NMI)
PIN_EXEC_PREEMPTION_TIMER                       EQU (1 << 6)   ; Activate VMX-Preemption Timer

CPU_EXEC_HLT_EXITING                            EQU (1 << 7)   ; Exit on Guest HLT Instruction
CPU_EXEC_INVLPG_EXITING                         EQU (1 << 9)   ; Exit on Guest INVLPG Instruction
CPU_EXEC_MWAIT_EXITING                          EQU (1 << 10)  ; Exit on Guest MWAIT Instruction
CPU_EXEC_RDPMC_EXITING                          EQU (1 << 11)  ; Exit on Guest RDPMC Instruction
CPU_EXEC_RDTSC_EXITING                          EQU (1 << 12)  ; Exit on Guest RDTSC Instruction
CPU_EXEC_CR3_LOAD_EXITING                       EQU (1 << 15)  ; Exit on Guest MOV to CR3
CPU_EXEC_CR3_STORE_EXITING                      EQU (1 << 16)  ; Exit on Guest MOV from CR3
CPU_EXEC_CR8_LOAD_EXITING                       EQU (1 << 19)  ; Exit on Guest MOV to CR8
CPU_EXEC_CR8_STORE_EXITING                      EQU (1 << 20)  ; Exit on Guest MOV from CR8
CPU_EXEC_USE_TPR_SHADOW                         EQU (1 << 21)  ; Use Virtual-APIC TPR Shadow
CPU_EXEC_MOV_DR_EXITING                         EQU (1 << 23)  ; Exit on Guest Debug Register Access (MOV DRx)
CPU_EXEC_UNCONDITIONAL_IO_EXITING               EQU (1 << 24)  ; Exit on All IN/OUT I/O Port Instructions
CPU_EXEC_USE_IO_BITMAPS                         EQU (1 << 25)  ; Use I/O Bitmaps A & B (Overrides Unconditional)
CPU_EXEC_MONITOR_EXITING                        EQU (1 << 29)  ; Exit on Guest MONITOR Instruction
CPU_EXEC_USE_MSR_BITMAPS                        EQU (1 << 28)  ; Use 4KB MSR Permission Bitmap
CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS            EQU (1 << 31)  ; Activate Secondary Processor-Based Controls

CPU_EXEC2_ENABLE_EPT                            EQU (1 << 1)   ; Enable Extended Page Tables (EPT)
CPU_EXEC2_DESC_TABLE_EXITING                    EQU (1 << 2)   ; Exit on LGDT, LIDT, SGDT, SIDT
CPU_EXEC2_ENABLE_RDTSCP                         EQU (1 << 3)   ; Allow Guest RDTSCP Instruction
CPU_EXEC2_ENABLE_VPID                           EQU (1 << 5)   ; Enable VPID (Tagged TLB)
CPU_EXEC2_UNRESTRICTED_GUEST                    EQU (1 << 7)   ; Allow Guest Unpaged / Real Mode
CPU_EXEC2_ENABLE_INVPCID                        EQU (1 << 12)  ; Allow Guest INVPCID Instruction
CPU_EXEC2_ENABLE_VM_FUNCTIONS                   EQU (1 << 13)  ; Enable VMFUNC (EPTP Switching)
CPU_EXEC2_VMCS_SHADOWING                        EQU (1 << 14)  ; Enable VMCS Shadowing
CPU_EXEC2_EPT_VIOLATION_VE                      EQU (1 << 18)  ; Convert EPT Violations to #VE
CPU_EXEC2_ENABLE_XSAVES_XRSTORS                 EQU (1 << 20)  ; Allow Guest XSAVES/XRSTORS
CPU_EXEC2_MODE_BASED_EXEC_CTRL                  EQU (1 << 22)  ; Enable MBEC (Separate User/Kernel Execute in EPT)
CPU_EXEC2_ENABLE_USR_WAIT_PAUSE                 EQU (1 << 26)  ; Allow TPAUSE / UMONITOR / UMWAIT

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Execution Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index
; rdx = MSR Allowed-1 Bits (High 32-Bits)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmexec_controls:
    ; ==========================================================================
    ; 1. 16-Bit VM-Execution Control Fields
    ; ==========================================================================
    xor ebx, ebx
    mov rax, VMCS_CTRL_VPID
    vmwrite rax, rbx                                ; VPID = 0 (Disabled for 1st QEMU test)

    mov rax, VMCS_CTRL_POSTED_INTR_NV
    vmwrite rax, rbx                                ; Posted-Interrupt Vector = 0

    ; ==========================================================================
    ; 2. 32-Bit VM-Execution Control Fields
    ; ==========================================================================
    ; --- A. Pin-Based Controls (Adjusted via MSR 0x48D) ---
    mov ecx, MSR_IA32_VMX_TRUE_PINBASED_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits
    mov rax, VMCS_CTRL_PIN_BASED_VM_EXEC
    vmwrite rax, rbx

    ; --- B. Primary Processor-Based Controls (Adjusted via MSR 0x48E) ---
    mov rbx, CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS   ; Activate Secondary Controls
    mov ecx, MSR_IA32_VMX_TRUE_PROCBASED_CTLS
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC
    vmwrite rax, rbx

    ; --- C. Secondary Processor-Based Controls (Adjusted via MSR 0x48B) ---
    mov rbx, (CPU_EXEC2_ENABLE_RDTSCP | CPU_EXEC2_ENABLE_INVPCID)
    mov ecx, MSR_IA32_VMX_PROCBASED_CTLS2
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC2
    vmwrite rax, rbx

    ; --- D. Exception Bitmap & CR3 Targets (Zeroed for 1st Test) ---
    xor ebx, ebx
    mov rax, VMCS_CTRL_EXCEPTION_BITMAP
    vmwrite rax, rbx                                ; 0 = Guest handles its own exceptions

    mov rax, VMCS_CTRL_PF_ERROR_CODE_MASK
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_PF_ERROR_CODE_MATCH
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_CR3_TARGET_COUNT
    vmwrite rax, rbx                                ; 0 = Exit on CR3 load (when enabled)

    mov rax, VMCS_CTRL_PLE_GAP
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_PLE_WINDOW
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit VM-Execution Control Fields (Zeroed until MSR/EPT Phase)
    ; ==========================================================================
    mov rax, VMCS_CTRL_IO_BITMAP_A
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_IO_BITMAP_B
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_MSR_BITMAP
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_EXECUTIVE_VMCS_PTR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_TSC_OFFSET
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VIRTUAL_APIC_ADDR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_APIC_ACCESS_ADDR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_POSTED_INTR_DESC_ADDR
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VM_FUNCTION_CONTROLS
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_EPT_POINTER
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width VM-Execution Control Fields (CR0/CR4 Masks)
    ; ==========================================================================
    mov rax, VMCS_CTRL_CR0_GUEST_HOST_MASK
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_CR4_GUEST_HOST_MASK
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_CR0_READ_SHADOW
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_CR4_READ_SHADOW
    vmwrite rax, rbx



    vmlaunch 



  
; ==============================================================================
; VM-EXIT INFORMATION FIELDS & EXIT REASON CONSTANTS (Handler-Intel.asm)
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; 1.					 64-Bit Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_GUEST_PHYSICAL_ADDRESS                     EQU 0x00002400 ; Guest Physical Address (On EPT Violation/Misconfig)

;-------------------------------------------------------------------------------------------------------------------------
; 2.					 32-Bit Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_VM_INSTRUCTION_ERROR                       EQU 0x00004400 ; VM-Instruction Error Number (On VMfailValid)
VMCS_EXIT_REASON                                EQU 0x00004402 ; Basic Exit Reason (Bits 15:0) & Flags
VMCS_VMEXIT_INTERRUPTION_INFORMATION            EQU 0x00004404 ; VM-Exit Interruption Information
VMCS_VMEXIT_INTERRUPTION_ERROR_CODE             EQU 0x00004406 ; VM-Exit Interruption Error Code
VMCS_IDT_VECTORING_INFORMATION                  EQU 0x00004408 ; IDT-Vectoring Information Field
VMCS_IDT_VECTORING_ERROR_CODE                   EQU 0x0000440A ; IDT-Vectoring Error Code
VMCS_VMEXIT_INSTRUCTION_LENGTH                  EQU 0x0000440C ; VM-Exit Instruction Length (Bytes to Advance RIP)
VMCS_VMEXIT_INSTRUCTION_INFO                    EQU 0x0000440E ; VM-Exit Instruction Information
VMCS_VMEXIT_MTF_QUALIFICATION                   EQU 0x00004410 ; Monitor Trap Flag Debug Detail
VMCS_VMEXIT_TERTIARY_EXIT_REASON                EQU 0x00004412 ; Tertiary Exit Condition Classification

;-------------------------------------------------------------------------------------------------------------------------
; 3.					Natural-Width Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_EXIT_QUALIFICATION                         EQU 0x00006400 ; Exit Qualification (CR Access, EPT, I/O, Debug)
VMCS_VMEXIT_IO_RCX                              EQU 0x00006402 ; I/O RCX (String I/O Repeat Count)
VMCS_VMEXIT_IO_RSI                              EQU 0x00006404 ; I/O RSI (String I/O Source Index - Fixed from RSX)
VMCS_VMEXIT_IO_RDI                              EQU 0x00006406 ; I/O RDI (String I/O Destination Index)
VMCS_VMEXIT_IO_RIP                              EQU 0x00006408 ; I/O RIP (Instruction Pointer before I/O)
VMCS_EXIT_GUEST_LINEAR_ADDRESS                  EQU 0x0000640A ; Guest Linear Address (On #PF / EPT Violation)

;-------------------------------------------------------------------------------------------------------------------------
; 4.					Core Basic VM-Exit Reasons (For Dispatcher Comparison in Handler)
;-------------------------------------------------------------------------------------------------------------------------
EXIT_REASON_EXCEPTION_NMI                       EQU 0          ; Exception or Non-Maskable Interrupt (NMI)
EXIT_REASON_EXTERNAL_INTERRUPT                  EQU 1          ; External Interrupt
EXIT_REASON_TRIPLE_FAULT                        EQU 2          ; Triple Fault
EXIT_REASON_CPUID                               EQU 10         ; CPUID Instruction Executed
EXIT_REASON_HLT                                 EQU 12         ; HLT Instruction Executed
EXIT_REASON_INVLPG                              EQU 14         ; INVLPG Instruction Executed
EXIT_REASON_RDPMC                               EQU 15         ; RDPMC Instruction Executed
EXIT_REASON_RDTSC                               EQU 16         ; RDTSC Instruction Executed
EXIT_REASON_VMCALL                              EQU 18         ; VMCALL Hypercall Executed
EXIT_REASON_VMCLEAR                             EQU 19         ; VMCLEAR Executed in Guest
EXIT_REASON_VMLAUNCH                            EQU 20         ; VMLAUNCH Executed in Guest
EXIT_REASON_VMPTRLD                             EQU 21         ; VMPTRLD Executed in Guest
EXIT_REASON_VMPTRST                             EQU 22         ; VMPTRST Executed in Guest
EXIT_REASON_VMREAD                              EQU 23         ; VMREAD Executed in Guest
EXIT_REASON_VMRESUME                            EQU 24         ; VMRESUME Executed in Guest
EXIT_REASON_VMWRITE                             EQU 25         ; VMWRITE Executed in Guest
EXIT_REASON_VMXOFF                              EQU 26         ; VMXOFF Executed in Guest
EXIT_REASON_VMXON                               EQU 27         ; VMXON Executed in Guest
EXIT_REASON_CR_ACCESS                           EQU 28         ; Control-Register Access (MOV CR0/CR3/CR4/CR8)
EXIT_REASON_DR_ACCESS                           EQU 29         ; Debug-Register Access (MOV DR0-DR7)
EXIT_REASON_IO_INSTRUCTION                      EQU 30         ; I/O Instruction (IN/OUT/INS/OUTS)
EXIT_REASON_MSR_READ                            EQU 31         ; RDMSR Instruction Executed
EXIT_REASON_MSR_WRITE                           EQU 32         ; WRMSR Instruction Executed
EXIT_REASON_INVALID_GUEST_STATE                 EQU 33         ; VM-Entry Failure due to Invalid Guest State
EXIT_REASON_MSR_LOADING                         EQU 34         ; VM-Entry Failure due to MSR Loading
EXIT_REASON_MWAIT                               EQU 36         ; MWAIT Instruction Executed
EXIT_REASON_MONITOR_TRAP_FLAG                   EQU 37         ; Monitor Trap Flag (MTF)
EXIT_REASON_MONITOR                             EQU 39         ; MONITOR Instruction Executed
EXIT_REASON_PAUSE                               EQU 40         ; PAUSE Instruction Executed
EXIT_REASON_EPT_VIOLATION                       EQU 48         ; EPT Violation (W^X / Unauthorized Memory Access)
EXIT_REASON_EPT_MISCONFIGURATION                EQU 49         ; EPT Misconfiguration
EXIT_REASON_INVEPT                              EQU 50         ; INVEPT Instruction Executed
EXIT_REASON_RDTSCP                              EQU 51         ; RDTSCP Instruction Executed
EXIT_REASON_PREEMPTION_TIMER                    EQU 52         ; VMX-Preemption Timer Expired
EXIT_REASON_INVVPID                             EQU 53         ; INVVPID Instruction Executed
EXIT_REASON_WBINVD                              EQU 54         ; WBINVD / WBNOINVD Instruction Executed
EXIT_REASON_XSETBV                              EQU 55         ; XSETBV Instruction Executed


;-------------------------------------------------------------------------------------------------------------------------

Handler_Hypervisor:







































































