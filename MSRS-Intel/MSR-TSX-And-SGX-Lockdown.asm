[bits 64]

; ==============================================================================
; Intel TSX & SGX Hardware Enclave Lockdown MSRs (MSR-TSX-And-SGX-Lockdown.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; SECTION: Transactional Synchronization Extensions (TSX) Lockdown
; ------------------------------------------------------------------------------
IA32_TSX_CTRL                           EQU 0x00000122 ; TSX Force Abort & RTM Disable Control (R/W) [Thread]
TSX_CTRL_RTM_DISABLE                    EQU (1 << 0)   ; Disable Restricted Transactional Memory (RTM)
TSX_CTRL_CPUID_CLEAR                    EQU (1 << 1)   ; Hide TSX Bits from CPUID

; ------------------------------------------------------------------------------
; SECTION: Intel Software Guard Extensions (SGX) Enclave & SVN MSRs
; ------------------------------------------------------------------------------
MSR_SGXOWNEREPOCH0                      EQU 0x00000300 ; Lower 64-Bit CR_SGXOWNEREPOCH (W) [Package]
MSR_SGXOWNEREPOCH1                      EQU 0x00000301 ; Upper 64-Bit CR_SGXOWNEREPOCH (W) [Package]
IA32_SGX_SVN_STATUS                     EQU 0x00000500 ; Status and SVN Threshold of SGX Support (R/O) [Package]

; ------------------------------------------------------------------------------
; SECTION: SGX Launch Enclave Public Key Hash MSRs (R/W-L)
; ------------------------------------------------------------------------------
IA32_SGXLEPUBKEYHASH0                   EQU 0x0000008C ; Launch Enclave Signer Public Key Hash [63:0]
IA32_SGXLEPUBKEYHASH1                   EQU 0x0000008D ; Launch Enclave Signer Public Key Hash [127:64]
IA32_SGXLEPUBKEYHASH2                   EQU 0x0000008E ; Launch Enclave Signer Public Key Hash [191:128]
IA32_SGXLEPUBKEYHASH3                   EQU 0x0000008F ; Launch Enclave Signer Public Key Hash [255:192]

; ------------------------------------------------------------------------------
; SECTION: Processor Reserved Memory Range (PRMRR) SGX EPC Protection
; ------------------------------------------------------------------------------
MSR_PRMRR_PHYS_BASE                     EQU 0x000001F4 ; Processor Reserved Memory Range Physical Base (R/W) [Core]
MSR_PRMRR_PHYS_MASK                     EQU 0x000001F5 ; Processor Reserved Memory Range Physical Mask (R/W) [Core]
MSR_PRMRR_VALID_CONFIG                  EQU 0x000001FB ; Valid PRMRR Configurations Verification (R/O) [Core]
MSR_UNCORE_PRMRR_PHYS_BASE1             EQU 0x000002F4 ; Uncore Intel SGX EPC Physical Base Address (R/W) [Package]
MSR_UNCORE_PRMRR_PHYS_MASK1             EQU 0x000002F5 ; Uncore Intel SGX EPC Physical Mask Config (R/W) [Package]
MSR_PRMRR_BASE_0                        EQU 0x000002A0 ; Base Guard Physical Target for Core PRMRR (R/W) [Core]
































