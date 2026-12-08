[bit 64]
; ==============================================================================
; 1. VM-EXECUTION CONTROLS (Runtime Interception, Paging & Memory Isolation)
; ==============================================================================

; --- 16-Bit Execution Control Fields ---
VMCS_CTRL_VIRTUAL_PROCESSOR_IDENTIFIER          EQU 0x00000000
VMCS_CTRL_POSTED_INTERRUPT_STATUS_VECTOR        EQU 0x00000002
VMCS_CTRL_GUEST_CORE_ID                         EQU 0x00000006

; --- 32-Bit Execution Control Fields ---
VMCS_CTRL_PIN_BASED_VM_EXECUTION_CONTROLS       EQU 0x00004000
VMCS_CTRL_PROCESSOR_BASED_VM_EXECUTION_CONTROLS EQU 0x00004002
VMCS_CTRL_EXCEPTION_BITMAP                      EQU 0x00004004
VMCS_CTRL_PAGEFAULT_ERROR_CODE_MASK             EQU 0x00004006
VMCS_CTRL_PAGEFAULT_ERROR_CODE_MATCH            EQU 0x00004008
VMCS_CTRL_CR3_TARGET_COUNT                      EQU 0x0000400A
VMCS_CTRL_TPR_THRESHOLD                         EQU 0x0000401C
VMCS_CTRL_SECONDARY_VM_EXEC_CONTROLS            EQU 0x0000401E
VMCS_CTRL_PLE_GAP                               EQU 0x00004020
VMCS_CTRL_PLE_WINDOW                            EQU 0x00004022
VMCS_CTRL_NOTIFY_WINDOW                         EQU 0x0000402C
VMCS_CTRL_SPECULATION_CTRL_BITMAP               EQU 0x00004030

; --- 64-Bit Execution Control Fields (Pointers & Bitmaps) ---
VMCS_CTRL_IO_BITMAP_A_ADDRESS                   EQU 0x00002000
VMCS_CTRL_IO_BITMAP_B_ADDRESS                   EQU 0x00002002
VMCS_CTRL_MSR_BITMAP                            EQU 0x00002004
VMCS_CTRL_EXECUTIVE_VMCS_POINTER                EQU 0x0000200C
VMCS_CTRL_PML_ADDRESS                           EQU 0x0000200E
VMCS_CTRL_TSC_OFFSET                            EQU 0x00002010
VMCS_CTRL_VIRTUAL_APIC_ADDRESS                  EQU 0x00002012
VMCS_CTRL_APIC_ACCESS_ADDRESS                   EQU 0x00002014
VMCS_CTRL_POSTED_INTERRUPT_DESC_ADDRESS         EQU 0x00002016
VMCS_CTRL_VMFUNC_CONTROLS                       EQU 0x00002018
VMCS_CTRL_EPTP                                  EQU 0x0000201A
VMCS_CTRL_EOI_EXIT_BITMAP_0                     EQU 0x0000201C
VMCS_CTRL_EOI_EXIT_BITMAP_1                     EQU 0x0000201E
VMCS_CTRL_EOI_EXIT_BITMAP_2                     EQU 0x00002020
VMCS_CTRL_EOI_EXIT_BITMAP_3                     EQU 0x00002022
VMCS_CTRL_VMREAD_BITMAP_ADDRESS                 EQU 0x00002026
VMCS_CTRL_VMWRITE_BITMAP_ADDRESS                EQU 0x00002028
VMCS_CTRL_VIRT_EXCEPTION_INFO_ADDRESS           EQU 0x0000202A
VMCS_CTRL_XSS_EXITING_BITMAP                    EQU 0x0000202C
VMCS_CTRL_ENCLS_EXITING_BITMAP                  EQU 0x0000202E
VMCS_CTRL_TSC_MULTIPLIER                        EQU 0x00002032
VMCS_CTRL_TERTIARY_VM_EXEC_CONTROLS             EQU 0x00002034
VMCS_CTRL_HLAT_POINTER                          EQU 0x00002040
VMCS_CTRL_PASID_TRANSLATION_TABLE               EQU 0x00002042

; --- Natural-Width Execution Control Fields ---
VMCS_CTRL_CR0_GUEST_HOST_MASK                   EQU 0x00006000
VMCS_CTRL_CR4_GUEST_HOST_MASK                   EQU 0x00006002
VMCS_CTRL_CR0_READ_SHADOW                       EQU 0x00006004
VMCS_CTRL_CR4_READ_SHADOW                       EQU 0x00006006
VMCS_CTRL_CR3_TARGET_VALUE_0                    EQU 0x00006008
VMCS_CTRL_CR3_TARGET_VALUE_1                    EQU 0x0000600A
VMCS_CTRL_CR3_TARGET_VALUE_2                    EQU 0x0000600C
VMCS_CTRL_CR3_TARGET_VALUE_3                    EQU 0x0000600E
VMCS_CTRL_HLAT_RESERVED_SHADOW                  EQU 0x00006010














































