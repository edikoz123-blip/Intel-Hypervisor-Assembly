[bits 64]
; ==============================================================================
; VMCS Control-Flow Enforcement Technology (CET) Fields (ControlFlow-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Host-State CET Control & Shadow Stack Fields
; ------------------------------------------------------------------------------
VMCS_HOST_IA32_S_CET                    EQU 0x00006C18 ; Host Supervisor CET Control
VMCS_HOST_SSP                           EQU 0x00006C1A ; Host Ring 0 Shadow Stack Pointer
VMCS_HOST_INTR_SSP_TABLE_ADDR           EQU 0x00006C1C ; Legacy IST SSP Table (0 for FRED)

; ------------------------------------------------------------------------------
; 2. Guest-State CET Control & Shadow Stack Fields
; ------------------------------------------------------------------------------
VMCS_GUEST_S_CET                        EQU 0x00006828 ; Guest Supervisor CET Control Register
VMCS_GUEST_SSP                          EQU 0x0000682A ; Guest Shadow Stack Pointer
VMCS_GUEST_INTR_SSP_TABLE               EQU 0x0000682C ; Guest Interrupt Shadow Stack Table Pointer

; =========================================================================
; Intel CET (Control-flow Enforcement Technology) Control Register Bitmask
; Applies to: MSR_IA32_S_CET (0x000006A2) & VMCS_HOST_IA32_S_CET (0x00006C18)
; =========================================================================
; Bit 0  (0x00000001) - SH_STK_EN       : Enable Shadow Stacks (1 = Active, prevents ROP/RET tampering)
; Bit 1  (0x00000002) - WR_SHSTK_EN     : Enable WRSSQ instruction (Keep 0 to block shadow stack writes)
; Bit 2  (0x00000004) - ENDBR_EN        : Enable Indirect Branch Tracking (IBT - enforces ENDBR64)
; Bit 3  (0x00000008) - LEG_IW_EN       : Enable Legacy Compatibility Bitmap (Keep 0 for strict IBT)
; Bit 4  (0x00000010) - NO_TRACK_EN     : Enable NOTRACK prefix bypass (Keep 0 to block JOP bypasses)
; Bit 5  (0x00000020) - SUPPRESS_DIS    : Disable IBT suppression on legacy/FAR branches (Keep 0)
; Bits 9:6            - Reserved        : Must be 0
; Bit 10 (0x00000400) - SUPPRESS        : CPU internal state flag: IBT is currently suppressed (Keep 0)
; Bit 11 (0x00000800) - TRACKER         : CPU internal state flag: Waiting for ENDBR64 (Keep 0)
; Bits 63:12          - LEG_BITMAP_BASE : 4KB-aligned base address of Legacy Code Bitmap (Keep 0)
; =========================================================================
































































