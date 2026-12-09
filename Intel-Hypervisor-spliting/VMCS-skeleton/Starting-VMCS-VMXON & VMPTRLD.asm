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

CR0_NE_BIT                                      EQU (1 << 5)   ; CR0 Bit 5: Numeric Error (Required for VMXON)
CR4_VMXE_BIT                                    EQU (1 << 13)  ; CR4 Bit 13: VMX Enable Bit (Required for VMXON)
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter
; rdx = data 
;-------------------------------------------------------------------------------------------------------------------------
; 0. Hardware VMX Activation (CR4.VMXE -> VMXON -> VMCLEAR -> VMPTRLD)
;   Note: Assumes R11 = 4KB-Aligned VMXON Region (Revision ID stamped)
;    Assumes R12 = 4KB-Aligned Guest VMCS Region (Revision ID stamped)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:

