; ==============================================================================
; 2. MSRS-activation-defenses (Hardware Execution Locks, W^X & Guest Traps)
; ==============================================================================
; Active Execution & Hardware Lock MSRs:
MSR_IA32_FEATURE_CONTROL        EQU 0x0000003A  ; [32-Bit PM: YES] [R/W-L] BIOS VMX Lock Register
IA32_FEATURE_CONTROL            EQU 0x0000003A  ; [32-Bit PM: YES] [R/W-L] Alias for VMX Lock Register
MSR_IA32_EFER                   EQU 0xC0000080  ; [32-Bit PM: YES] [R/W]   Extended Feature Enable (NXE / W^X)
MSR_IA32_TSX_CTRL               EQU 0x00000122  ; [32-Bit PM: YES*] [R/W]  TSX Force Abort & RTM Lockdown
MSR_IA32_PKRS                   EQU 0x000006E1  ; [32-Bit PM: NO*] [R/W]   Supervisor Mode Protection Keys (Ring 0)

; Defense Bitmasks:
FEAT_CTRL_LOCK_BIT              EQU (1 << 0)    ; Bit 0: Lock IA32_FEATURE_CONTROL until Reset
FEAT_CTRL_VMXON_INSIDE_SMX      EQU (1 << 1)    ; Bit 1: Enable VMXON inside SMX
FEAT_CTRL_VMXON_OUTSIDE_SMX     EQU (1 << 2)    ; Bit 2: Enable VMXON outside SMX
FEAT_CTRL_ENABLE_AND_LOCK       EQU 0x00000005  ; Bit 0 (Lock) | Bit 2 (VMXON Outside SMX)
EFER_SCE                        EQU (1 << 0)    ; SYSCALL / SYSRET Enable
EFER_LME                        EQU (1 << 8)    ; Long Mode Enable
EFER_NXE                        EQU (1 << 11)   ; No-Execute Enable (Hard Data Execution Block)
TSX_CTRL_LOCKDOWN_MASK          EQU 0x00000003  ; Bit 0 (Disable RTM) | Bit 1 (Hide TSX CPUID)

; ------------------------------------------------------------------------------
; Guest-Trapped MSRs (Locked = 1 in MSR Bitmap 0x0000D000 to Block Escape / DMA)
; ------------------------------------------------------------------------------
; Legend:
;   [32-Bit PM: NO*] = Modern 64-Bit Silicon Extensions (Ice Lake / Sapphire Rapids+)
;   [R/O] = Read-Only | [R/W-L] = BIOS-Locked | [R/W] = Read/Write (Keep Trapped in Bitmap!)
; ------------------------------------------------------------------------------
MSR_IA32_TME_CAPABILITY         EQU 0x00000981  ; [32-Bit PM: NO*] [R/O]   Total Memory Encryption Capabilities
MSR_IA32_TME_ACTIVATE           EQU 0x00000982  ; [32-Bit PM: NO*] [R/W-L] TME Activation (Locked by BIOS)
MSR_IA32_TME_EXCLUDE_MASK       EQU 0x00000983  ; [32-Bit PM: NO*] [R/W-L] TME Exclusion Range Bitmask
MSR_IA32_TME_EXCLUDE_BASE       EQU 0x00000984  ; [32-Bit PM: NO*] [R/W-L] TME Exclusion Base Physical Address
MSR_IA32_XSS                    EQU 0x00000DA0  ; [32-Bit PM: NO*] [R/W]   Extended Supervisor State (XSAVES)
MSR_IA32_XFD                    EQU 0x000001C4  ; [32-Bit PM: NO*] [R/W]   Extended Feature Disable (AMX/Tile)
MSR_IA32_XFD_ERR                EQU 0x000001C5  ; [32-Bit PM: NO*] [R/W]   Extended Feature Disable Fault Code
MSR_IA32_PASID                  EQU 0x00000D93  ; [32-Bit PM: NO*] [R/W]   Process Address Space ID (PCIe/DMA)
; ------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
; INTEL VT-X (VMX) ARCHITECTURAL CAPABILITY MSRS (READ-ONLY)
; ------------------------------------------------------------------------------
IA32_VMX_BASIC                  EQU 0x00000480  ; [32-Bit PM: YES] [R/O] VMCS Revision ID & Region Size
IA32_VMX_PINBASED_CTLS          EQU 0x00000481  ; [32-Bit PM: YES] [R/O] Legacy Pin-Based Controls
IA32_VMX_PROCBASED_CTLS         EQU 0x00000482  ; [32-Bit PM: YES] [R/O] Legacy Processor-Based Controls
IA32_VMX_EXIT_CTLS              EQU 0x00000483  ; [32-Bit PM: YES] [R/O] Legacy VM-Exit Controls
IA32_VMX_ENTRY_CTLS             EQU 0x00000484  ; [32-Bit PM: YES] [R/O] Legacy VM-Entry Controls
IA32_VMX_MISC                   EQU 0x00000485  ; [32-Bit PM: YES] [R/O] Misc VMX Caps & Preemption Timer
IA32_VMX_CR0_FIXED0             EQU 0x00000486  ; [32-Bit PM: YES] [R/O] CR0 Bits Required to be 1 in VMX
IA32_VMX_CR0_FIXED1             EQU 0x00000487  ; [32-Bit PM: YES] [R/O] CR0 Bits Allowed to be 1 in VMX
IA32_VMX_CR4_FIXED0             EQU 0x00000488  ; [32-Bit PM: YES] [R/O] CR4 Bits Required to be 1 in VMX
IA32_VMX_CR4_FIXED1             EQU 0x00000489  ; [32-Bit PM: YES] [R/O] CR4 Bits Allowed to be 1 in VMX
IA32_VMX_VMCS_ENUM              EQU 0x0000048A  ; [32-Bit PM: YES] [R/O] Highest VMCS Field Index
IA32_VMX_PROCBASED_CTLS2        EQU 0x0000048B  ; [32-Bit PM: YES] [R/O] Secondary Controls (EPT / VPID)
IA32_VMX_EPT_VPID_CAP           EQU 0x0000048C  ; [32-Bit PM: YES] [R/O] EPT & VPID Hardware Capabilities
IA32_VMX_TRUE_PINBASED_CTLS     EQU 0x0000048D  ; [32-Bit PM: YES] [R/O] True Pin-Based Controls (Bit 55=1)
IA32_VMX_TRUE_PROCBASED_CTLS    EQU 0x0000048E  ; [32-Bit PM: YES] [R/O] True Processor-Based Controls
IA32_VMX_TRUE_EXIT_CTLS         EQU 0x0000048F  ; [32-Bit PM: YES] [R/O] True VM-Exit Controls
IA32_VMX_TRUE_ENTRY_CTLS        EQU 0x00000490  ; [32-Bit PM: YES] [R/O] True VM-Entry Controls
IA32_VMX_VMFUNC                 EQU 0x00000491  ; [32-Bit PM: YES] [R/O] Allowed VM Functions
IA32_VMX_PROCBASED_CTLS3        EQU 0x00000492  ; [32-Bit PM: NO*] [R/O] Tertiary Controls (Modern CPUs)
; ==============================================================================
