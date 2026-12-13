; this is the structure and must be aligned or else it is going to crush 

; ==============================================================================
; HARDWARE-ENFORCED BINARY STRUCTURES (EXACT INTEL ARCHITECTURAL OFFSETS)
; ==============================================================================

; 1. PAGEINFO (32 Bytes, MUST be 32-Byte Aligned -> Input RBX for ECREATE/EADD)
STRUC SGX_PAGEINFO
    .linaddr        resq 1  ; +0x00: Target Linear Address inside Enclave (0 for ECREATE)
    .srcpge         resq 1  ; +0x08: Source Page Address in Host RAM (4KB aligned)
    .secinfo        resq 1  ; +0x10: Pointer to 64B-aligned SECINFO (or 0 for ECREATE)
    .secs           resq 1  ; +0x18: Pointer to Encrypted SECS in EPC (0 for ECREATE)
ENDSTRUC

; 2. SECINFO (64 Bytes, MUST be 64-Byte Aligned -> Page Permissions & Type)
STRUC SGX_SECINFO
    .flags          resq 1  ; +0x00: Bits[2:0]=RWX, Bits[15:8]=PageType (PT_TCS / PT_REG)
    .reserved       resb 56 ; +0x08: MUST BE ZERO (Any non-zero bit causes #GP!)
ENDSTRUC

; 3. SECS - SGX Enclave Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_SECS
    .size           resq 1  ; +0x000: Enclave Virtual Size (Power of 2, e.g. 0x4000 = 16KB)
    .baseaddr       resq 1  ; +0x008: Enclave Virtual Base Address (Aligned to .size)
    .ssaframesize   resd 1  ; +0x010: State Save Area Frame Size in 4KB Pages (e.g. 1)
    .miscselect     resd 1  ; +0x014: Extended Info Saved on AEX (0 for minimal)
    .reserved1      resb 24 ; +0x018: Must be 0
    .attributes     resq 1  ; +0x030: SECS_ATTR_MODE64BIT (0x04) | No Debug (Bit 1 = 0)
    .xfrm           resq 1  ; +0x038: XCR0 Feature Mask (e.g. 0x07 for x87+SSE+AVX)
    .mrenclave      resb 32 ; +0x040: Hardware SHA-256 Measurement (Populated by EEXTEND)
    .reserved2      resb 32 ; +0x060: Must be 0
    .mrsigner       resb 32 ; +0x080: SHA-256 of Signing RSA-3072 PubKey (Populated by EINIT)
    .reserved3      resb 96 ; +0x0A0: Must be 0
    .isvprodid      resw 1  ; +0x100: Product ID (Custom, e.g. 1)
    .isvsvn         resw 1  ; +0x102: Security Version Number (Custom, e.g. 1)
    .mrservice      resq 1  ; +0x104: Hardware Internal
    .reserved4      resb 3828 ; +0x10C: Pad to exact 4096 bytes (0x1000)
ENDSTRUC

; 4. TCS - Thread Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_TCS
    .state          resq 1  ; +0x000: MUST BE 0 (Hardware sets to 1 when thread active)
    .flags          resq 1  ; +0x008: Bit 0 = DBGOPTIN (Keep 0 to block single-stepping!)
    .ossa           resq 1  ; +0x010: Offset from SECS.baseaddr to State Save Area (SSA)
    .cssa           resd 1  ; +0x018: Current SSA Frame Index (0)
    .nssa           resd 1  ; +0x01C: Total SSA Frames Available (1)
    .oentry         resq 1  ; +0x020: Offset from SECS.baseaddr to Enclave Entry RIP!
    .reserved1      resq 1  ; +0x028: Must be 0
    .ofsbase        resq 1  ; +0x030: Offset from SECS.baseaddr for Enclave FS Base
    .ogsbase        resq 1  ; +0x038: Offset from SECS.baseaddr for Enclave GS Base
    .fslimit        resd 1  ; +0x040: FS Limit (0xFFFFFFFF)
    .gslimit        resd 1  ; +0x044: GS Limit (0xFFFFFFFF)
    .reserved2      resb 4024 ; +0x048: Pad to exact 4096 bytes (0x1000)
ENDSTRUC

; 5. SIGSTRUCT - Enclave Cryptographic Signature (1808 Bytes, 4KB Aligned)
STRUC SGX_SIGSTRUCT
    .header         resb 16 ; +0x000: Fixed Magic: 06 00 00 00 E1 00 00 00 00 00 01 00 00 00 00 00
    .vendor         resd 1  ; +0x010: 0x00000000 (Non-Intel Custom Vendor)
    .date           resd 1  ; +0x014: Build Date BCD (e.g. 0x20261212)
    .header2        resb 16 ; +0x018: Fixed Magic: 01 01 00 00 60 00 00 00 60 00 00 00 01 00 00 00
    .swdefined      resd 1  ; +0x028: Custom User Data (0)
    .reserved1      resb 84 ; +0x02C: Must be 0
    .modulus        resb 384; +0x080: 3072-bit RSA Public Key Modulus (Little-Endian)
    .exponent       resd 1  ; +0x200: RSA Public Exponent (Must be 3)
    .signature      resb 384; +0x204: 3072-bit RSA PKCS#1 v1.5 Signature over Body+Body2
    .miscselect     resd 1  ; +0x384: Must match SECS.miscselect
    .miscmask       resd 1  ; +0x388: Mask for miscselect (0xFFFFFFFF)
    .reserved2      resb 20 ; +0x38C: Must be 0
    .attributes     resq 2  ; +0x3A0: 128-bit Attributes (Must match SECS.attributes & xfrm)
    .attributemask  resq 2  ; +0x3B0: 128-bit Mask (0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF)
    .enclavehash    resb 32 ; +0x3C0: Expected SHA-256 MRENCLAVE Digest!
    .reserved3      resb 32 ; +0x3E0: Must be 0
    .isvprodid      resw 1  ; +0x400: Must match SECS.isvprodid
    .isvsvn         resw 1  ; +0x402: Must match SECS.isvsvn
    .reserved4      resb 12 ; +0x404: Must be 0
    .q1             resb 384; +0x410: RSA Montgomery Precomputation Q1 = floor(S^2 / N)
    .q2             resb 384; +0x590: RSA Montgomery Precomputation Q2 = floor((S^3 - Q1*S*N)/N)
ENDSTRUC                    ; Total Exact Size = 0x710 (1808 Bytes)

; 6. EINITTOKEN - Launch Authorization Token (304 Bytes, MUST be 512-Byte Aligned)
STRUC SGX_EINITTOKEN
    .valid          resd 1  ; +0x000: 0x00000001 (Valid Token)
    .reserved1      resb 44 ; +0x004: Must be 0
    .attributes     resq 2  ; +0x030: Must match SECS.attributes & xfrm
    .mrenclave      resb 32 ; +0x040: Must match SECS.mrenclave
    .reserved2      resb 32 ; +0x060: Must be 0
    .mrsigner       resb 32 ; +0x080: Must match SHA-256(SIGSTRUCT.modulus)
    .reserved3      resb 32 ; +0x0A0: Must be 0
    .cpusvnle       resb 16 ; +0x0C0: Launch Enclave CPU SVN
    .isvprodidle    resw 1  ; +0x0D0: Launch Enclave Product ID
    .isvsvnle       resw 1  ; +0x0D2: Launch Enclave SVN
    .reserved4      resb 24 ; +0x0D4: Must be 0
    .maskedmisc     resd 1  ; +0x0EC: Masked miscselect
    .maskedattr     resq 2  ; +0x0F0: Masked attributes
    .keyid          resb 32 ; +0x100: Random Key Derivation Nonce
    .mac            resb 16 ; +0x110: AES-128-CMAC signed with EINITTOKEN_KEY
ENDSTRUC                    ; Total Exact Size = 0x130 (304 Bytes)
