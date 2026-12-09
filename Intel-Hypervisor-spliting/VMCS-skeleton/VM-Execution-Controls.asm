[bits 64]
; ==============================================================================
; 1. VM-EXECUTION CONTROLS (Runtime Interception & Switches) (VM-Execution-Controls.asm)
; ==============================================================================

; --- 16-Bit Execution Control Fields ---
VMCS_CTRL_VIRTUAL_PROCESSOR_IDENTIFIER          EQU 0x00000000 ; VPID (TLB Tagging)
VMCS_CTRL_POSTED_INTERRUPT_STATUS_VECTOR        EQU 0x00000002 ; Posted Interrupt Notification Vector
VMCS_CTRL_GUEST_CORE_ID                         EQU 0x00000006 ; Guest Core ID (Sub-page Protection)

; --- 32-Bit Execution Control Fields ---
VMCS_CTRL_PIN_BASED_VM_EXECUTION_CONTROLS       EQU 0x00004000 ; Pin-Based VM-Execution Controls
VMCS_CTRL_PROCESSOR_BASED_VM_EXECUTION_CONTROLS EQU 0x00004002 ; Primary Processor-Based Controls
VMCS_CTRL_EXCEPTION_BITMAP                      EQU 0x00004004 ; 32-Bit Exception Interception Bitmap
VMCS_CTRL_PAGEFAULT_ERROR_CODE_MASK             EQU 0x00004006 ; #PF Error-Code Mask
VMCS_CTRL_PAGEFAULT_ERROR_CODE_MATCH            EQU 0x00004008 ; #PF Error-Code Match
VMCS_CTRL_CR3_TARGET_COUNT                      EQU 0x0000400A ; CR3-Target Count (0-4)
VMCS_CTRL_TPR_THRESHOLD                         EQU 0x0000401C ; TPR Threshold (Virtual APIC)
VMCS_CTRL_SECONDARY_VM_EXEC_CONTROLS            EQU 0x0000401E ; Secondary Processor-Based Controls
VMCS_CTRL_PLE_GAP                               EQU 0x00004020 ; Pause-Loop Exiting Gap
VMCS_CTRL_PLE_WINDOW                            EQU 0x00004022 ; Pause-Loop Exiting Window
VMCS_CTRL_NOTIFY_WINDOW                         EQU 0x0000402C ; VM-Exit Notify Window

; --- 64-Bit Execution Control Fields (Pointers & Bitmaps) ---
VMCS_CTRL_IO_BITMAP_A_ADDRESS                   EQU 0x00002000 ; 4KB I/O Bitmap A (Ports 0x0000-0x7FFF)
VMCS_CTRL_IO_BITMAP_B_ADDRESS                   EQU 0x00002002 ; 4KB I/O Bitmap B (Ports 0x8000-0xFFFF)
VMCS_CTRL_MSR_BITMAP_ADDRESS                    EQU 0x00002004 ; 4KB MSR Bitmap Physical Address
VMCS_CTRL_EXECUTIVE_VMCS_POINTER                EQU 0x0000200C ; Executive-VMCS Pointer (SMM)
VMCS_CTRL_TSC_OFFSET                            EQU 0x00002010 ; 64-Bit TSC Offset
VMCS_CTRL_VIRTUAL_APIC_ADDRESS                  EQU 0x00002012 ; Virtual-APIC Page Address
VMCS_CTRL_APIC_ACCESS_ADDRESS                   EQU 0x00002014 ; APIC-Access Page Address
VMCS_CTRL_POSTED_INTERRUPT_DESC_ADDRESS         EQU 0x00002016 ; Posted-Interrupt Descriptor Address
VMCS_CTRL_VMFUNC_CONTROLS                       EQU 0x00002018 ; VM-Function Controls (EPTP Switching)
VMCS_CTRL_EOI_EXIT_BITMAP_0                     EQU 0x0000201C ; EOI-Exit Bitmap 0 (Vectors 0-63)
VMCS_CTRL_EOI_EXIT_BITMAP_1                     EQU 0x0000201E ; EOI-Exit Bitmap 1 (Vectors 64-127)
VMCS_CTRL_EOI_EXIT_BITMAP_2                     EQU 0x00002020 ; EOI-Exit Bitmap 2 (Vectors 128-191)
VMCS_CTRL_EOI_EXIT_BITMAP_3                     EQU 0x00002022 ; EOI-Exit Bitmap 3 (Vectors 192-255)
VMCS_CTRL_VMREAD_BITMAP_ADDRESS                 EQU 0x00002026 ; VMREAD Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VMWRITE_BITMAP_ADDRESS                EQU 0x00002028 ; VMWRITE Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VIRT_EXCEPTION_INFO_ADDRESS           EQU 0x0000202A ; Virtualization-Exception (#VE) Info Address
VMCS_CTRL_XSS_EXITING_BITMAP                    EQU 0x0000202C ; XSS-Exiting Bitmap
VMCS_CTRL_ENCLS_EXITING_BITMAP                  EQU 0x0000202E ; ENCLS-Exiting Bitmap
VMCS_CTRL_TSC_MULTIPLIER                        EQU 0x00002032 ; 64-Bit TSC Multiplier
VMCS_CTRL_TERTIARY_VM_EXEC_CONTROLS             EQU 0x00002034 ; Tertiary Processor-Based Controls
VMCS_CTRL_PASID_TRANSLATION_TABLE               EQU 0x00002042 ; Low/High PASID Translation Directory

; ------------------------------------------------------------------------------
;           VMCS Silicon Hardening Controls (MBEC, HLAT, PML & Speculation)
; ------------------------------------------------------------------------------
;Defines + structure:
VMCS_CTRL_HLAT_POINTER                          EQU 0x00002040 ; 64-Bit Hypervisor-Managed Linear Translation Root
VMCS_CTRL_HLAT_RESERVED_SHADOW                  EQU 0x00006010 ; Natural-Width HLAT Prefix Size / Reserved Shadow

VMCS_CTRL_SECONDARY_EXEC_MBEC                   EQU 0x00400000 ; Secondary Exec Bit 22: Mode-Based Execute Control (XS/XU)

VMCS_GUEST_PML_INDEX                            EQU 0x00000812 ; 16-Bit Page Modification Log Index
VMCS_CTRL_PML_ADDRESS                           EQU 0x0000200E ; 64-Bit Page-Modification Log (PML) Address

VMCS_CTRL_SPECULATION_CTRL_BITMAP               EQU 0x00004030 ; 32-Bit Speculation Control Bitmap

; --- Natural-Width Execution Control Fields ---
VMCS_CTRL_CR0_GUEST_HOST_MASK                   EQU 0x00006000 ; CR0 Guest/Host Ownership Mask
VMCS_CTRL_CR4_GUEST_HOST_MASK                   EQU 0x00006002 ; CR4 Guest/Host Ownership Mask
VMCS_CTRL_CR0_READ_SHADOW                       EQU 0x00006004 ; CR0 Read Shadow
VMCS_CTRL_CR4_READ_SHADOW                       EQU 0x00006006 ; CR4 Read Shadow
VMCS_CTRL_CR3_TARGET_VALUE_0                    EQU 0x00006008 ; CR3-Target Value 0
VMCS_CTRL_CR3_TARGET_VALUE_1                    EQU 0x0000600A ; CR3-Target Value 1
VMCS_CTRL_CR3_TARGET_VALUE_2                    EQU 0x0000600C ; CR3-Target Value 2
VMCS_CTRL_CR3_TARGET_VALUE_3                    EQU 0x0000600E ; CR3-Target Value 3

; --- Essential VM-Execution Control Bitmasks (Activation Switches) ---
PIN_BASED_EXT_INTR_EXITING                      EQU (1 << 0)   ; External-Interrupt Exiting
PIN_BASED_NMI_EXITING                           EQU (1 << 3)   ; NMI Exiting
PIN_BASED_VIRTUAL_NMIS                          EQU (1 << 5)   ; Virtual NMIs
PIN_BASED_PREEMPTION_TIMER                      EQU (1 << 6)   ; Activate VMX-Preemption Timer

PROC_BASED_HLT_EXITING                          EQU (1 << 7)   ; HLT Exiting
PROC_BASED_INVLPG_EXITING                       EQU (1 << 9)   ; INVLPG Exiting
PROC_BASED_MWAIT_EXITING                        EQU (1 << 10)  ; MWAIT Exiting
PROC_BASED_RDPMC_EXITING                        EQU (1 << 11)  ; RDPMC Exiting
PROC_BASED_RDTSC_EXITING                        EQU (1 << 12)  ; RDTSC Exiting
PROC_BASED_CR3_LOAD_EXITING                     EQU (1 << 15)  ; CR3-Load Exiting
PROC_BASED_CR3_STORE_EXITING                    EQU (1 << 16)  ; CR3-Store Exiting
PROC_BASED_CR8_LOAD_EXITING                     EQU (1 << 19)  ; CR8-Load Exiting
PROC_BASED_CR8_STORE_EXITING                    EQU (1 << 20)  ; CR8-Store Exiting
PROC_BASED_USE_TPR_SHADOW                       EQU (1 << 21)  ; Use TPR Shadow
PROC_BASED_MOV_DR_EXITING                       EQU (1 << 23)  ; MOV-DR Exiting
PROC_BASED_UNCOND_IO_EXITING                    EQU (1 << 24)  ; Unconditional I/O Exiting
PROC_BASED_USE_IO_BITMAPS                       EQU (1 << 25)  ; Use I/O Bitmaps
PROC_BASED_MONITOR_TRAP_FLAG                    EQU (1 << 27)  ; Monitor Trap Flag (MTF Single-Step)
PROC_BASED_USE_MSR_BITMAPS                      EQU (1 << 28)  ; Use MSR Bitmaps
PROC_BASED_MONITOR_EXITING                      EQU (1 << 29)  ; MONITOR Exiting
PROC_BASED_PAUSE_EXITING                        EQU (1 << 30)  ; PAUSE Exiting
PROC_BASED_ACTIVATE_SECONDARY                   EQU (1 << 31)  ; Activate Secondary Controls

PROC_BASED2_VIRTUALIZE_APIC                     EQU (1 << 0)   ; Virtualize APIC Accesses
PROC_BASED2_ENABLE_EPT                          EQU (1 << 1)   ; Enable EPT
PROC_BASED2_DESC_TABLE_EXITING                  EQU (1 << 2)   ; Descriptor-Table Exiting (GDTR/IDTR/LDTR/TR)
PROC_BASED2_ENABLE_RDTSCP                       EQU (1 << 3)   ; Enable RDTSCP
PROC_BASED2_VIRTUALIZE_X2APIC                   EQU (1 << 4)   ; Virtualize x2APIC Mode
PROC_BASED2_ENABLE_VPID                         EQU (1 << 5)   ; Enable VPID
PROC_BASED2_WBINVD_EXITING                      EQU (1 << 6)   ; WBINVD Exiting
PROC_BASED2_UNRESTRICTED_GUEST                  EQU (1 << 7)   ; Unrestricted Guest (Real/Protected Mode)
PROC_BASED2_ENABLE_INVPCID                      EQU (1 << 12)  ; Enable INVPCID
PROC_BASED2_ENABLE_VMFUNC                       EQU (1 << 13)  ; Enable VM Functions
PROC_BASED2_VMCS_SHADOWING                      EQU (1 << 14)  ; VMCS Shadowing
PROC_BASED2_ENABLE_PML                          EQU (1 << 17)  ; Enable Page-Modification Logging (PML)
PROC_BASED2_EPT_VIOLATION_VE                    EQU (1 << 18)  ; EPT-Violation #VE
PROC_BASED2_SUBPAGE_WRITE_PERM                  EQU (1 << 23)  ; Sub-Page Write Permissions for EPT
PROC_BASED2_PT_USE_GPA                          EQU (1 << 24)  ; Intel PT Uses Guest Physical Addresses





























































