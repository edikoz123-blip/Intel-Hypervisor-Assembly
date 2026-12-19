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
VMCS_CTRL_SPPT_POINTER                          EQU 0x00002030 ; 64-Bit Sub-Page Permission Table Pointer (SPPT)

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
; 6. Control Bitmasks (Pin-Based, Primary, Secondary, Tertiary)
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
CPU_EXEC_ACTIVATE_TERTIARY_CONTROLS             EQU (1 << 17)  ; Activate Tertiary Processor-Based Controls (Proc3)
CPU_EXEC_CR8_LOAD_EXITING                       EQU (1 << 19)  ; Exit on Guest MOV to CR8
CPU_EXEC_CR8_STORE_EXITING                      EQU (1 << 20)  ; Exit on Guest MOV from CR8
CPU_EXEC_USE_TPR_SHADOW                         EQU (1 << 21)  ; Use Virtual-APIC TPR Shadow
CPU_EXEC_MOV_DR_EXITING                         EQU (1 << 23)  ; Exit on Guest Debug Register Access (MOV DRx)
CPU_EXEC_UNCONDITIONAL_IO_EXITING               EQU (1 << 24)  ; Exit on All IN/OUT I/O Port Instructions
CPU_EXEC_USE_IO_BITMAPS                         EQU (1 << 25)  ; Use I/O Bitmaps A & B (Overrides Unconditional)
CPU_EXEC_USE_MSR_BITMAPS                        EQU (1 << 28)  ; Use 4KB MSR Permission Bitmap
CPU_EXEC_MONITOR_EXITING                        EQU (1 << 29)  ; Exit on Guest MONITOR Instruction
CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS            EQU (1 << 31)  ; Activate Secondary Processor-Based Controls

CPU_EXEC2_ENABLE_EPT                            EQU (1 << 1)   ; Enable Extended Page Tables (EPT)
CPU_EXEC2_DESC_TABLE_EXITING                    EQU (1 << 2)   ; Exit on LGDT, LIDT, SGDT, SIDT
CPU_EXEC2_ENABLE_RDTSCP                         EQU (1 << 3)   ; Allow Guest RDTSCP Instruction
CPU_EXEC2_ENABLE_VPID                           EQU (1 << 5)   ; Enable VPID (Tagged TLB)
CPU_EXEC2_UNRESTRICTED_GUEST                    EQU (1 << 7)   ; Allow Guest Unpaged / Real Mode
CPU_EXEC2_ENABLE_INVPCID                        EQU (1 << 12)  ; Allow Guest INVPCID Instruction
CPU_EXEC2_ENABLE_VM_FUNCTIONS                   EQU (1 << 13)  ; Enable VMFUNC (EPTP Switching)
CPU_EXEC2_VMCS_SHADOWING                        EQU (1 << 14)  ; Enable VMCS Shadowing
CPU_EXEC2_ENABLE_ENCLS_EXITING                  EQU (1 << 15)  ; Exit on Guest SGX ENCLS Instruction (Ring 0)
CPU_EXEC2_ENABLE_PML                            EQU (1 << 17)  ; Enable Page Modification Logging (PML)
CPU_EXEC2_EPT_VIOLATION_VE                      EQU (1 << 18)  ; Convert EPT Violations to #VE
CPU_EXEC2_ENABLE_XSAVES_XRSTORS                 EQU (1 << 20)  ; Allow Guest XSAVES/XRSTORS
CPU_EXEC2_MODE_BASED_EXEC_CTRL                  EQU (1 << 22)  ; Enable MBEC (Separate User/Kernel Execute in EPT)
CPU_EXEC2_SPP                                   EQU (1 << 23)  ; Enable Sub-Page Write Permissions (128-Byte EPT)
CPU_EXEC2_ENABLE_USR_WAIT_PAUSE                 EQU (1 << 26)  ; Allow TPAUSE / UMONITOR / UMWAIT
CPU_EXEC2_ENABLE_PCONFIG                        EQU (1 << 27)  ; Allow Guest PCONFIG Instruction (MKTME KeyIDs)
CPU_EXEC2_ENABLE_ENCLV_EXITING                  EQU (1 << 28)  ; Exit on Guest Virtual SGX ENCLV Instruction

CPU_EXEC3_LOADIWKEY_EXITING                     EQU (1 << 0)   ; Exit on Guest Key Locker LOADIWKEY Instruction
CPU_EXEC3_ENABLE_HLAT                           EQU (1 << 1)   ; Enable Hypervisor-Managed Linear Address Translation (HLAT)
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
    mov rax, VMCS_CTRL_VPID
    mov rbx, 1                                      ; VPID = 1 (Must be non-zero when ENABLE_VPID is active)
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_POSTED_INTR_NV
    vmwrite rax, rbx                                ; Posted-Interrupt Vector = 0

    ; ==========================================================================
    ; 2. 32-Bit VM-Execution Control Fields
    ; ==========================================================================
    ; --- A. Pin-Based Controls (External Interrupts + NMI Exiting) ---
    mov rbx, (PIN_EXEC_EXTERNAL_INTR_EXITING | PIN_EXEC_NMI_EXITING)
    mov ecx, MSR_IA32_VMX_TRUE_PINBASED_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits
    mov rax, VMCS_CTRL_PIN_BASED_VM_EXEC
    vmwrite rax, rbx

    ; --- B. Primary Processor-Based Controls ---
    mov rbx, (CPU_EXEC_HLT_EXITING | CPU_EXEC_INVLPG_EXITING | CPU_EXEC_MWAIT_EXITING | \
              CPU_EXEC_RDPMC_EXITING | CPU_EXEC_RDTSC_EXITING | CPU_EXEC_CR3_LOAD_EXITING | \
              CPU_EXEC_CR3_STORE_EXITING | CPU_EXEC_MOV_DR_EXITING | CPU_EXEC_USE_IO_BITMAPS | \
              CPU_EXEC_USE_MSR_BITMAPS | CPU_EXEC_MONITOR_EXITING | CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS)
    mov ecx, MSR_IA32_VMX_TRUE_PROCBASED_CTLS
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC
    vmwrite rax, rbx

    ; --- C. Secondary Processor-Based Controls (EPT, MBEC, VPID, Unrestricted Guest, SGX Trap) ---
    mov rbx, (CPU_EXEC2_ENABLE_EPT | CPU_EXEC2_DESC_TABLE_EXITING | CPU_EXEC2_ENABLE_RDTSCP | \
              CPU_EXEC2_ENABLE_VPID | CPU_EXEC2_UNRESTRICTED_GUEST | CPU_EXEC2_ENABLE_INVPCID | \
              CPU_EXEC2_ENABLE_ENCLS_EXITING | CPU_EXEC2_MODE_BASED_EXEC_CTRL | \
              CPU_EXEC2_ENABLE_ENCLV_EXITING)
    mov ecx, MSR_IA32_VMX_PROCBASED_CTLS2
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov r8d, ebx                                    ; Save masked Proc2 controls to check optional fields
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC2
    vmwrite rax, rbx


    ; --- D. Exception Bitmap (Trap #DF=8, #GP=13, #PF=14, #MC=18, #CP=21) ---
    mov rbx, ((1 << 8) | (1 << 13) | (1 << 14) | (1 << 18) | (1 << 21))
    mov rax, VMCS_CTRL_EXCEPTION_BITMAP
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_PF_ERROR_CODE_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PF_ERROR_CODE_MATCH
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR3_TARGET_COUNT
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PLE_GAP
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PLE_WINDOW
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit VM-Execution Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_IO_BITMAP_A
    mov rbx, IO_BITMAP_A_ADDRESS                    ; 0x00030000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_IO_BITMAP_B
    mov rbx, IO_BITMAP_B_ADDRESS                    ; 0x00034000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_MSR_BITMAP
    mov rbx, MSR_BITMAP_ADDRESS                     ; 0x0002C000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_EXECUTIVE_VMCS_PTR
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_TSC_OFFSET
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VIRTUAL_APIC_ADDR
    mov rbx, VIRTUAL_APIC_PAGE_ADDRESS              ; 0x00052000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_APIC_ACCESS_ADDR
    mov rbx, APIC_ACCESS_PAGE_ADDRESS               ; 0x00053000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_POSTED_INTR_DESC_ADDR
    mov rbx, POSTED_INTERRUPT_DESC_ADDRESS          ; 0x00054000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VM_FUNCTION_CONTROLS
    vmwrite rax, rbx

    ; --- ENCLS Exiting Bitmap (Only written if CPU/Bochs permitted bit 15 in Proc2) ---
    bt r8d, 15
    jnc .skip_encls_bitmap
    mov rax, VMCS_CTRL_ENCLS_EXITING_BITMAP
    mov rbx, 0xFFFFFFFFFFFFFFFF
    vmwrite rax, rbx
.skip_encls_bitmap:


    ; ==========================================================================
    ; 4. Natural-Width VM-Execution Control Fields (Lock CR0 & CR4 Security Bits)
    ; ==========================================================================
    ; Lock CR0: PE (bit 0), WP (Write Protect = bit 16), PG (Paging = bit 31)
    mov rbx, ((1 << 0) | (1 << 16) | (1 << 31))
    mov rax, VMCS_CTRL_CR0_GUEST_HOST_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR0_READ_SHADOW
    vmwrite rax, rbx

    ; Lock CR4: UMIP (11), VMXE (13), SMEP (20), SMAP (21), PKS (24) - Masked against FIXED1
    mov ecx, 0x00000489                             ; IA32_VMX_CR4_FIXED1
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rbx, ((1 << 11) | (1 << 13) | (1 << 20) | (1 << 21) | (1 << 24))
    and rbx, rax                                    ; Lock only hardware-supported bits
    mov rax, VMCS_CTRL_CR4_GUEST_HOST_MASK
    vmwrite rax, rbx

    ; Read Shadow: Guest sees SMEP/SMAP/UMIP as 1, while VMXE (bit 13) is concealed as 0
    btr rbx, 13
    mov rax, VMCS_CTRL_CR4_READ_SHADOW
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit VM-Execution Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_IO_BITMAP_A
    mov rbx, IO_BITMAP_A_ADDRESS                    ; 0x00030000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_IO_BITMAP_B
    mov rbx, IO_BITMAP_B_ADDRESS                    ; 0x00034000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_MSR_BITMAP
    mov rbx, MSR_BITMAP_ADDRESS                     ; 0x0002C000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_EXECUTIVE_VMCS_PTR
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_TSC_OFFSET
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VIRTUAL_APIC_ADDR
    mov rbx, VIRTUAL_APIC_PAGE_ADDRESS              ; 0x00052000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_APIC_ACCESS_ADDR
    mov rbx, APIC_ACCESS_PAGE_ADDRESS               ; 0x00053000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_POSTED_INTR_DESC_ADDR
    mov rbx, POSTED_INTERRUPT_DESC_ADDRESS          ; 0x00054000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VM_FUNCTION_CONTROLS
    vmwrite rax, rbx

    ; --- ENCLS Exiting Bitmap (Trap all SGX ENCLS leaves = 0xFFFFFFFFFFFFFFFF) ---
    mov rax, VMCS_CTRL_ENCLS_EXITING_BITMAP
    mov rbx, 0xFFFFFFFFFFFFFFFF
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width VM-Execution Control Fields (Lock CR0 & CR4 Security Bits)
    ; ==========================================================================
    ; Lock CR0: PE (bit 0), WP (Write Protect = bit 16), PG (Paging = bit 31)
    mov rbx, ((1 << 0) | (1 << 16) | (1 << 31))
    mov rax, VMCS_CTRL_CR0_GUEST_HOST_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR0_READ_SHADOW
    vmwrite rax, rbx

    ; Lock CR4: UMIP (11), VMXE (13), SMEP (20), SMAP (21), PKS (24) - Masked against FIXED1
    mov ecx, 0x00000489                             ; IA32_VMX_CR4_FIXED1
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rbx, ((1 << 11) | (1 << 13) | (1 << 20) | (1 << 21) | (1 << 24))
    and rbx, rax                                    ; Lock only hardware-supported bits
    mov rax, VMCS_CTRL_CR4_GUEST_HOST_MASK
    vmwrite rax, rbx

    ; Read Shadow: Guest sees SMEP/SMAP/UMIP as 1, while VMXE (bit 13) is concealed as 0
    btr rbx, 13
    mov rax, VMCS_CTRL_CR4_READ_SHADOW
    vmwrite rax, rbx

        ; --- Sub-Page Permission Table Pointer (4KB-Aligned SPPT Root) ---
    mov rax, VMCS_CTRL_SPPT_POINTER
    mov rbx, MEM_HOST_LOW_SCRATCH_BASE              ; 0x00058000 (4KB-aligned SPPT root page)
    vmwrite rax, rbx

