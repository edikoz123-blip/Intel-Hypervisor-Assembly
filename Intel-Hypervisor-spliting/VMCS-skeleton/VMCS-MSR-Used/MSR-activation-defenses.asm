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

; ==============================================================================
; [13] HARDWARE EXECUTION LOCKS, W^X & VMX SILICON PREPARATION
;      Purpose: Locks VMX capability (0x3A), enforces NXE W^X (0xC0000080),
;               locks TSX/PKRS on Xeon/Server silicon, masks Guest-Trapped MSRs
;               in 0x0000D000, and aligns CR0/CR4 to VMX FIXED0/1 constraints.
;      Clobbers: RAX, RBX, RCX, RDX, RDI, R14, R15
;
; MSR / REG            | ADDR       | BIT(S) | ACTION / HARDWARE EFFECT
; ---------------------+------------+--------+----------------------------------
; IA32_FEATURE_CONTROL | 0x0000003A |  2, 0  | Enable VMXON outside SMX & Lock
; IA32_EFER            | 0xC0000080 |   11   | Enable NXE (Hardware W^X Data NX)
; IA32_TSX_CTRL        | 0x00000122 |  1:0   | Disable RTM + Hide TSX (Xeon/HW)
; IA32_PKRS            | 0x000006E1 |  31:0  | Supervisor Protection Keys (Xeon)
; MSR_BITMAP           | 0x0000D000 |  R/W   | Trap TME, XSS, XFD, PASID + Heat
; IA32_VMX_CR0_FIXED*  | 0x486-0x487|  63:0  | Enforce mandatory VMX CR0 bits
; IA32_VMX_CR4_FIXED*  | 0x488-0x489|  63:0  | Enforce mandatory VMX CR4 + VMXE
; ==============================================================================
apply_hw_defenses_and_vmx:

    ; 13.1 IA32_FEATURE_CONTROL (0x3A) -> Verify/Lock VMXON Outside SMX (Zero-GP)
    mov ecx, MSR_IA32_FEATURE_CONTROL
    rdmsr
    bt  eax, 0                              ; Bit 0 = BIOS Lock Bit already set?
    jc  .verify_vmx_unlocked
    or  eax, FEAT_CTRL_ENABLE_AND_LOCK      ; Set Bit 0 (Lock) | Bit 2 (VMXON Outside SMX)
    wrmsr
    jmp .enable_nxe

.verify_vmx_unlocked:
    bt  eax, 2                              ; If locked by BIOS, verify Bit 2 (VMXON) == 1
    jnc .vmx_disabled_by_bios               ; Abort safely if BIOS disabled VT-x

    ; 13.2 IA32_EFER (0xC0000080) -> Enforce Hardware No-Execute (NXE / W^X)
.enable_nxe:
    mov ecx, MSR_IA32_EFER
    rdmsr
    bts eax, 11                             ; Set Bit 11 (EFER.NXE = 1)
    wrmsr

    ; 13.3 IA32_TSX_CTRL (0x122) -> RTM Lockdown (Auto-active on Xeon / Guarded)
    bt  r11, 61                             ; Check Leaf 7 EDX[29] (IA32_ARCH_CAPABILITIES)
    jnc .check_pkrs_lock
    mov ecx, 0x10A                          ; IA32_ARCH_CAPABILITIES
    rdmsr
    bt  eax, 7                              ; Bit 7 = TSX_CTRL MSR supported?
    jnc .check_pkrs_lock
    mov ecx, MSR_IA32_TSX_CTRL
    mov eax, TSX_CTRL_LOCKDOWN_MASK         ; 0x03 = Disable RTM & Hide TSX CPUID
    xor edx, edx
    wrmsr

    ; 13.4 IA32_PKRS (0x6E1) -> Supervisor Protection Keys (Auto-active on Xeon)
.check_pkrs_lock:
    mov eax, 7
    xor ecx, ecx
    cpuid
    bt  ecx, 31                             ; Leaf 7.0 ECX[31] = PKS supported?
    jnc .lock_guest_msr_bitmap
    mov rax, cr4
    bts rax, 24                             ; Enable CR4.PKS (Bit 24)
    mov cr4, rax
    mov ecx, MSR_IA32_PKRS
    xor eax, eax                            ; Key 0 = Full Ring -1 access
    xor edx, edx
    wrmsr

    ; 13.5 Lock Guest-Trapped MSRs & Thermal Sensors in MSR Bitmap (0x0000D000)
    ;      Layout: [0x000..0x3FF] Read Low  | [0x400..0x7FF] Read High
    ;              [0x800..0xBFF] Write Low | [0xC00..0xFFF] Write High
.lock_guest_msr_bitmap:
    mov rdi, 0x0000D000                     ; Base of 4KB MSR Bitmap

    ; Trap Read & Write on Thermal/Power Sensors (0x198, 0x19C, 0x1B1, 0x601, 0x611)
    or  byte [rdi + 51], ((1 << 0) | (1 << 4))      ; Read Low:  0x198 (Vcore), 0x19C (Temp)
    or  byte [rdi + 54], (1 << 1)                   ; Read Low:  0x1B1 (Pkg Temp)
    or  byte [rdi + 192], (1 << 1)                  ; Read Low:  0x601 (RAPL Energy)
    or  byte [rdi + 194], (1 << 1)                  ; Read Low:  0x611 (Pkg Energy)

    ; Trap Read & Write on Modern Extension MSRs (XFD 0x1C4/1C5, TME 0x981..984, PASID 0xD93, XSS 0xDA0)
    or  byte [rdi + 56], ((1 << 4) | (1 << 5))      ; Read Low:  0x1C4 (XFD), 0x1C5 (XFD_ERR)
    or  byte [rdi + 2048 + 56], ((1 << 4) | (1 << 5)) ; Write Low: 0x1C4, 0x1C5

    or  byte [rdi + 304], 0x1E                      ; Read Low:  0x981..0x984 (TME MSRs)
    or  byte [rdi + 2048 + 304], 0x1E               ; Write Low: 0x981..0x984

    or  byte [rdi + 434], (1 << 3)                  ; Read Low:  0xD93 (PASID DMA)
    or  byte [rdi + 2048 + 434], (1 << 3)           ; Write Low: 0xD93

    or  byte [rdi + 436], (1 << 0)                  ; Read Low:  0xDA0 (XSS)
    or  byte [rdi + 2048 + 436], (1 << 0)           ; Write Low: 0xDA0

    ; 13.6 Align CR0 & CR4 to Mandatory VMX FIXED0/1 Bounds & Enable CR4.VMXE
    ;      Formula: CR = (CR & FIXED1) | FIXED0
    mov ecx, IA32_VMX_CR0_FIXED0            ; 0x486 (Required 1-bits)
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov r14, rax

    mov ecx, IA32_VMX_CR0_FIXED1            ; 0x487 (Allowed 1-bits)
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rcx, cr0
    and rcx, rax
    or  rcx, r14
    mov cr0, rcx                            ; Commit VMX-compliant CR0

    mov ecx, IA32_VMX_CR4_FIXED0            ; 0x488 (Required 1-bits)
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov r14, rax

    mov ecx, IA32_VMX_CR4_FIXED1            ; 0x489 (Allowed 1-bits)
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rcx, cr4
    bts rcx, 13                             ; Set CR4.VMXE (Bit 13 = Enable VMX instructions)
    and rcx, rax
    or  rcx, r14
    mov cr4, rcx                            ; Commit VMX-compliant CR4 (ready for VMXON!)
    jmp .vmx_prep_done

.vmx_disabled_by_bios:
    cli
    hlt

.vmx_prep_done:
