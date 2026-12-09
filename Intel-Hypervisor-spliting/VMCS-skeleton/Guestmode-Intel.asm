[bits 64]
; ==============================================================================
; GUEST-STATE AREA VMCS FIELD ENCODINGS (Guestmode-Intel.asm)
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
