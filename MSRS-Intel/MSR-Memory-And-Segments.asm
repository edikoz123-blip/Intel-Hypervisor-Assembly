[bits 64]
; ==============================================================================
; Intel CPU Mode, Memory Policy & Segment Base MSRs (MSR-Memory-And-Segments.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Extended Feature Enable Register (EFER) & Bitmasks
; ------------------------------------------------------------------------------
IA32_EFER                               EQU 0xC0000080 ; Extended Feature Enable Register

EFER_SCE                                EQU (1 << 0)   ; SYSCALL Enable
EFER_LME                                EQU (1 << 8)   ; Long Mode Enable
EFER_LMA                                EQU (1 << 10)  ; Long Mode Active (Read-Only)
EFER_NXE                                EQU (1 << 11)  ; No-Execute Enable (W^X)
EFER_SECURE_64BIT                       EQU 0x00000901 ; LME | NXE | SCE

; ------------------------------------------------------------------------------
; 2. Cache Policy (PAT) & Physical Memory Ranges (MTRR)
; ------------------------------------------------------------------------------
IA32_PAT                                EQU 0x00000277 ; Page Attribute Table (Cache Policy)
IA32_MTRR_DEF_TYPE                      EQU 0x000002FF ; Default Memory Type Range Register

PAT_DEFAULT_CLEAN                       EQU 0x0007040600070406 ; Standard WB/WT/UC- Memory Types

; ------------------------------------------------------------------------------
; 3. 64-Bit Segment Base Registers
; ------------------------------------------------------------------------------
IA32_FS_BASE                            EQU 0xC0000100 ; FS Segment Base Address
IA32_GS_BASE                            EQU 0xC0000101 ; GS Segment Base Address
IA32_KERNEL_GS_BASE                     EQU 0xC0000102 ; SwapGS Kernel Base Address

; ------------------------------------------------------------------------------
; SECTION: Variable Range Memory Type Range Registers (MTRRs)
; ------------------------------------------------------------------------------
IA32_MTRR_PHYSBASE0                     EQU 0x00000200  ; Variable MTRR Base 0 (R/W) [Thread]
IA32_MTRR_PHYSMASK0                     EQU 0x00000201  ; Variable MTRR Mask 0 (R/W) [Thread]
IA32_MTRR_PHYSBASE1                     EQU 0x00000202  ; Variable MTRR Base 1 (R/W) [Thread]
IA32_MTRR_PHYSMASK1                     EQU 0x00000203  ; Variable MTRR Mask 1 (R/W) [Thread]
IA32_MTRR_PHYSBASE2                     EQU 0x00000204  ; Variable MTRR Base 2 (R/W) [Thread]
IA32_MTRR_PHYSMASK2                     EQU 0x00000205  ; Variable MTRR Mask 2 (R/W) [Thread]
IA32_MTRR_PHYSBASE3                     EQU 0x00000206  ; Variable MTRR Base 3 (R/W) [Thread]
IA32_MTRR_PHYSMASK3                     EQU 0x00000207  ; Variable MTRR Mask 3 (R/W) [Thread]
IA32_MTRR_PHYSBASE4                     EQU 0x00000208  ; Variable MTRR Base 4 (R/W) [Thread]
IA32_MTRR_PHYSMASK4                     EQU 0x00000209  ; Variable MTRR Mask 4 (R/W) [Thread]
IA32_MTRR_PHYSBASE5                     EQU 0x0000020A  ; Variable MTRR Base 5 (R/W) [Thread]
IA32_MTRR_PHYSMASK5                     EQU 0x0000020B  ; Variable MTRR Mask 5 (R/W) [Thread]
IA32_MTRR_PHYSBASE6                     EQU 0x0000020C  ; Variable MTRR Base 6 (R/W) [Thread]
IA32_MTRR_PHYSMASK6                     EQU 0x0000020D  ; Variable MTRR Mask 6 (R/W) [Thread]
IA32_MTRR_PHYSBASE7                     EQU 0x0000020E  ; Variable MTRR Base 7 (R/W) [Thread]
IA32_MTRR_PHYSMASK7                     EQU 0x0000020F  ; Variable MTRR Mask 7 (R/W) [Thread]
IA32_MTRR_PHYSBASE8                     EQU 0x00000210  ; Variable MTRR Base 8 (R/W) [Thread]
IA32_MTRR_PHYSMASK8                     EQU 0x00000211  ; Variable MTRR Mask 8 (R/W) [Thread]
IA32_MTRR_PHYSBASE9                     EQU 0x00000212  ; Variable MTRR Base 9 (R/W) [Thread]
IA32_MTRR_PHYSMASK9                     EQU 0x00000213  ; Variable MTRR Mask 9 (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Fixed Range Memory Type Range Registers (MTRRs)
; ------------------------------------------------------------------------------
IA32_MTRR_FIX64K_00000                  EQU 0x00000250  ; Fixed MTRR 64K Range (R/W) [Thread]
IA32_MTRR_FIX16K_80000                  EQU 0x00000258  ; Fixed MTRR 16K Range (R/W) [Thread]
IA32_MTRR_FIX16K_A0000                  EQU 0x00000259  ; Fixed MTRR 16K Range (R/W) [Thread]
IA32_MTRR_FIX4K_C0000                   EQU 0x00000268  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_C8000                   EQU 0x00000269  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_D0000                   EQU 0x0000026A  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_D8000                   EQU 0x0000026B  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_E0000                   EQU 0x0000026C  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_E8000                   EQU 0x0000026D  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_F0000                   EQU 0x0000026E  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_MTRR_FIX4K_F8000                   EQU 0x0000026F  ; Fixed MTRR 4K Range (R/W) [Thread]
IA32_TSC_AUX                            EQU 0xC0000103  ; Auxiliary TSC Signature Register (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: MTRR Capability Enumeration
; ------------------------------------------------------------------------------
IA32_MTRRCAP                            EQU 0x000000FE ; Memory Type Range Register Capability (R/O) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural State Extension (XSS) & MPX Bounds Configuration
; ------------------------------------------------------------------------------
IA32_BNDCFGS                            EQU 0x00000D90 ; Intel Memory Protection Extensions Config (R/W) [Thread]
IA32_XSS                                EQU 0x00000DA0 ; Extended Supervisor State Components (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Intel Total Memory Encryption (TME) Hardware Controls
; ------------------------------------------------------------------------------
IA32_TME_CAPABILITY                     EQU 0x00000981 ; Total Memory Encryption Capabilities (R/O) [Package]
IA32_TME_ACTIVATE                       EQU 0x00000982 ; TME Hardware Activation & Engine Config (R/W-L) [Package]
IA32_TME_EXCLUDE_MASK                   EQU 0x00000983 ; TME Exclusion Range Bitmask (R/W-L) [Package]
IA32_TME_EXCLUDE_BASE                   EQU 0x00000984 ; TME Exclusion Range Base Physical Address (R/W-L) [Package]

; ------------------------------------------------------------------------------
; SECTION: Supervisor Mode Page Protection Keys (PKRS)
; ------------------------------------------------------------------------------
IA32_PKRS                               EQU 0x000006E1 ; Supervisor Mode Protection Keys Config (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Extended Feature Disable (XFD) & Shared Virtual Memory (PASID)
; ------------------------------------------------------------------------------
IA32_XFD                                EQU 0x000001C4 ; Extended Feature Detect Control Register (R/W) [Thread]
IA32_XFD_ERR                            EQU 0x000001C5 ; Extended Feature Detect Exception Fault Code (R/W) [Thread]
IA32_PASID                              EQU 0x00000D93 ; Process Address Space ID Config Register (R/W) [Thread]
































