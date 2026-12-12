[bits 64]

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

; ==============================================================================
; Offset-Based Structural Layout (Calculated Automatically at Assemble-Time)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. MSR & I/O Permission Bitmaps (Anchored to MEM_MSR_BITMAP_BASE)
; ------------------------------------------------------------------------------
MSR_BITMAP_ADDRESS                              EQU (MEM_MSR_BITMAP_BASE  + 0x0000) ; 0x0000D000
IO_BITMAP_A_ADDRESS                             EQU (MEM_IO_BITMAP_A_BASE + 0x0000) ; 0x0000E000
IO_BITMAP_B_ADDRESS                             EQU (MEM_IO_BITMAP_B_BASE + 0x0000) ; 0x0000F000

; ------------------------------------------------------------------------------
; 2. EPT - Extended Page Tables (Anchored to MEM_EPT_TABLES_BASE)
; ------------------------------------------------------------------------------
EPT_PML4_BASE_ADDRESS                           EQU (MEM_EPT_TABLES_BASE + 0x0000) ; 0x00011000
EPT_PDPT_BASE_ADDRESS                           EQU (MEM_EPT_TABLES_BASE + 0x1000) ; 0x00012000
EPT_PD_ARRAY_START                              EQU (MEM_EPT_TABLES_BASE + 0x2000) ; 0x00013000

; ------------------------------------------------------------------------------
; 3. GPT - Guest Page Tables (Anchored to MEM_GPT_TABLES_BASE)
; ------------------------------------------------------------------------------
GPT_PML4_BASE_ADDRESS                           EQU (MEM_GPT_TABLES_BASE + 0x0000) ; 0x00021000
GPT_PDPT_BASE_ADDRESS                           EQU (MEM_GPT_TABLES_BASE + 0x1000) ; 0x00022000
GPT_PD_BASE_ADDRESS                             EQU (MEM_GPT_TABLES_BASE + 0x2000) ; 0x00023000
GPT_PT_BASE_ADDRESS                             EQU (MEM_GPT_TABLES_BASE + 0x3000) ; 0x00024000

; ------------------------------------------------------------------------------
; 4. GDT, TSS & Descriptor Pointers (Anchored to MEM_GDT_TSS_BASE)
; ------------------------------------------------------------------------------
GDT_BASE_ADDRESS                                EQU (MEM_GDT_TSS_BASE + 0x0000)    ; 0x0000B000 (64-Bit GDT)
TSS_BASE_ADDRESS                                EQU (MEM_GDT_TSS_BASE + 0x0100)    ; 0x0000B100 (64-Bit TSS)
GDTR_POINTER_ADDRESS                            EQU (MEM_GDT_TSS_BASE + 0x0200)    ; 0x0000B200 (10-Byte GDTR)
IDTR_POINTER_ADDRESS                            EQU (MEM_GDT_TSS_BASE + 0x0210)    ; 0x0000B210 (10-Byte IDTR)

; ------------------------------------------------------------------------------
; 5. IDT & FRED (Anchored to MEM_IDT_FRED_BASE - Full 4KB Page)
; ------------------------------------------------------------------------------
IDT_BASE_ADDRESS                                EQU (MEM_IDT_FRED_BASE + 0x0000)   ; 0x0000C000 - 0x0000CFFF (256 * 16B)

; ------------------------------------------------------------------------------
; 6. VT-d IOMMU & Virtual-APIC (Anchored to MEM_IOMMU_APIC_BASE)
; ------------------------------------------------------------------------------
IOMMU_ROOT_TABLE_ADDRESS                        EQU (MEM_IOMMU_APIC_BASE + 0x0000) ; 0x00095000
IOMMU_CONTEXT_TABLE_ADDRESS                     EQU (MEM_IOMMU_APIC_BASE + 0x1000) ; 0x00096000
VIRTUAL_APIC_PAGE_ADDRESS                       EQU (MEM_IOMMU_APIC_BASE + 0x2000) ; 0x00097000
APIC_ACCESS_PAGE_ADDRESS                        EQU (MEM_IOMMU_APIC_BASE + 0x3000) ; 0x00098000
POSTED_INTERRUPT_DESC_ADDRESS                   EQU (MEM_IOMMU_APIC_BASE + 0x4000) ; 0x00099000

;-------------------------------------------------------------------------------------------------------------------------
; Unified Architecture File — Consolidated into modular blocks for maximum clarity, strict alignment, and easy navigation.
; Enjoy exploring the codebase — built to be as clean and resilient as possible.
;------------------------------------------------------------------------------------------------------------------------

;Check them after you finish the MSRS (they are more important)

; ==============================================================================
;        EXTENDED INTERRUPT, FRED, TIMING & SYSTEM CONTROL MSRS (EQU)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. INTEL FRED (Flexible Return & Event Delivery - Zero-IDT Ring 0 Interrupts)
;    * Replaces legacy IDT/IRET with ultra-fast MSR-based ring transitions
; ------------------------------------------------------------------------------
IA32_FRED_RSP0                          EQU 0x000001CC ; [32-Bit PM: NO]  [R/W] Ring 0 Stack Pointer (Level 0)
IA32_FRED_RSP1                          EQU 0x000001CD ; [32-Bit PM: NO]  [R/W] Ring 0 Stack Pointer (Level 1)
IA32_FRED_RSP2                          EQU 0x000001CE ; [32-Bit PM: NO]  [R/W] Ring 0 Stack Pointer (Level 2)
IA32_FRED_RSP3                          EQU 0x000001CF ; [32-Bit PM: NO]  [R/W] Ring 0 Stack Pointer (Level 3 / NMI)
IA32_FRED_STKLVLS                       EQU 0x000001D0 ; [32-Bit PM: NO]  [R/W] Exception Stack Level Mapping
IA32_FRED_SSP1                          EQU 0x000001D1 ; [32-Bit PM: NO]  [R/W] Shadow Stack Pointer (Level 1)
IA32_FRED_SSP2                          EQU 0x000001D2 ; [32-Bit PM: NO]  [R/W] Shadow Stack Pointer (Level 2)
IA32_FRED_SSP3                          EQU 0x000001D3 ; [32-Bit PM: NO]  [R/W] Shadow Stack Pointer (Level 3)
IA32_FRED_CONFIG                        EQU 0x000001D4 ; [32-Bit PM: NO]  [R/W] FRED Entrypoint RIP & Config

; ------------------------------------------------------------------------------
; 2. REMAINING X2APIC PERFORMANCE & THERMAL LVT VECTORS
;    * Essential to mask thermal/PMC interrupts so they never stall your core
; ------------------------------------------------------------------------------
IA32_X2APIC_VERSION                     EQU 0x00000803 ; [32-Bit PM: YES] [R/O] x2APIC Version & Max LVT Entries
IA32_X2APIC_PPR                         EQU 0x0000080A ; [32-Bit PM: YES] [R/O] Processor Priority Register
IA32_X2APIC_LDR                         EQU 0x0000080D ; [32-Bit PM: YES] [R/O] Logical Destination Register
IA32_X2APIC_LVT_CMCI                    EQU 0x0000082F ; [32-Bit PM: YES] [R/W] LVT Corrected Machine Check IRQ
IA32_X2APIC_LVT_THERMAL                 EQU 0x00000833 ; [32-Bit PM: YES] [R/W] LVT Thermal Sensor IRQ (Mask it!)
IA32_X2APIC_LVT_PMI                     EQU 0x00000834 ; [32-Bit PM: YES] [R/W] LVT Performance Monitor IRQ (Mask it!)

; ------------------------------------------------------------------------------
; 3. HARDWARE CET (Control-Flow Enforcement: Shadow Stack + IBT)
;    * Hard-locks return addresses and indirect jumps/calls in silicon
; ------------------------------------------------------------------------------
IA32_U_CET                              EQU 0x000006A0 ; [32-Bit PM: YES*] [R/W] User Mode CET Controls
IA32_S_CET                              EQU 0x000006A2 ; [32-Bit PM: YES*] [R/W] Supervisor (Ring 0) CET Controls
IA32_PL0_SSP                            EQU 0x000006A4 ; [32-Bit PM: YES*] [R/W] Ring 0 Shadow Stack Pointer
IA32_INTERRUPT_SSP_TABLE_ADDR           EQU 0x000006A8 ; [32-Bit PM: NO]   [R/W] IST Shadow Stack Table Base

; ------------------------------------------------------------------------------
; 4. DIRECT FAST SYSTEM CALL PIPELINES (ZERO-INTERRUPT RING TRANSITIONS)
; ------------------------------------------------------------------------------
MSR_IA32_SYSENTER_CS                    EQU 0x00000174 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 CS
MSR_IA32_SYSENTER_ESP                   EQU 0x00000175 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 Stack
MSR_IA32_SYSENTER_EIP                   EQU 0x00000176 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 Entry
MSR_IA32_STAR                           EQU 0xC0000081 ; [32-Bit PM: NO]  [R/W] 64-Bit SYSCALL/SYSRET Selectors
MSR_IA32_LSTAR                          EQU 0xC0000082 ; [32-Bit PM: NO]  [R/W] 64-Bit SYSCALL Target Entry RIP
MSR_IA32_FMASK                          EQU 0xC0000084 ; [32-Bit PM: NO]  [R/W] 64-Bit SYSCALL RFLAGS Mask
; ==============================================================================












;------------------------------------------------------------------------------------------------------------------------
;					MSR & I/O Permission Bitmaps (Hardware Register & Port Filtering)
;------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
VMCS_CTRL_IO_BITMAP_A                           EQU 0x00002000 ; 64-Bit I/O Bitmap A Address (Ports 0x0000 - 0x7FFF)
VMCS_CTRL_IO_BITMAP_B                           EQU 0x00002002 ; 64-Bit I/O Bitmap B Address (Ports 0x8000 - 0xFFFF)
VMCS_CTRL_MSR_BITMAP                            EQU 0x00002004 ; 64-Bit MSR Permission Bitmap Address (4KB)

VMCS_CTRL_CPU_EXEC_USE_IO_BITMAPS               EQU (1 << 25)  ; Primary Exec Bit 25: Activate I/O Bitmaps (Overrides Unconditional)
VMCS_CTRL_CPU_EXEC_USE_MSR_BITMAPS              EQU (1 << 28)  ; Primary Exec Bit 28: Activate MSR Bitmaps (Prevents Unwanted Exits)

MSR_BITMAP_ADDRESS                              EQU MEM_MSR_BITMAP_BASE  ; 0x0000D000 (4KB Page: 4x 1KB Sub-Regions)
IO_BITMAP_A_ADDRESS                             EQU MEM_IO_BITMAP_A_BASE ; 0x0000E000 (4KB Page: Ports 0x0000 - 0x7FFF)
IO_BITMAP_B_ADDRESS                             EQU MEM_IO_BITMAP_B_BASE ; 0x0000F000 (4KB Page: Ports 0x8000 - 0xFFFF)

MSR_BITMAP_READ_LOW_OFFSET                      EQU 0x00000000 ; Offset +0x000: Read Bitmap for Low MSRs  (0x00000000 - 0x00001FFF)
MSR_BITMAP_READ_HIGH_OFFSET                     EQU 0x00000400 ; Offset +0x400: Read Bitmap for High MSRs (0xC0000000 - 0xC0001FFF)
MSR_BITMAP_WRITE_LOW_OFFSET                     EQU 0x00000800 ; Offset +0x800: Write Bitmap for Low MSRs  (0x00000000 - 0x00001FFF)
MSR_BITMAP_WRITE_HIGH_OFFSET                    EQU 0x00000C00 ; Offset +0xC00: Write Bitmap for High MSRs (0xC0000000 - 0xC0001FFF)

MSR_TRAP_ENABLE_BIT                             EQU 1          ; Bit = 1: Trigger VM-Exit on Guest RDMSR/WRMSR
MSR_TRAP_PASSTHROUGH_BIT                        EQU 0          ; Bit = 0: Allow Direct Hardware Access (No VM-Exit)
; ------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = CET Bitmask / Shadow Stack Address
; rcx = Scratch / MSR Index
; rdx = High 32-Bits (Clobbered by RDMSR/WRMSR)
; ------------------------------------------------------------------------------
;The code structure:

























;-------------------------------------------------------------------------------------------------------------------------
;                          CET (Control-Flow Enforcement Technology - Shadow Stack & IBT)
;-------------------------------------------------------------------------------------------------------------------------
; Architectural MSRs (User, Supervisor & Privilege Level Shadow Stack Pointers):
MSR_IA32_U_CET                                  EQU 0x000006A0 ; User-Mode (Ring 3) CET Control MSR
MSR_IA32_S_CET                                  EQU 0x000006A2 ; Supervisor (Ring 0) CET Control MSR
MSR_IA32_PL0_SSP                                EQU 0x000006A4 ; Ring 0 Shadow Stack Pointer (Must be 8-byte aligned)
MSR_IA32_PL1_SSP                                EQU 0x000006A5 ; Ring 1 Shadow Stack Pointer (Keep 0)
MSR_IA32_PL2_SSP                                EQU 0x000006A6 ; Ring 2 Shadow Stack Pointer (Keep 0)
MSR_IA32_PL3_SSP                                EQU 0x000006A7 ; Ring 3 Shadow Stack Pointer
MSR_IA32_INTERRUPT_SSP_TABLE_ADDR               EQU 0x000006A8 ; Legacy IST SSP Table Base (0 when FRED is active)
IA32_DEBUGCTL                           EQU 0x000001D9 ; Hardware Debug & Branch Trace Control
IA32_INTERRUPT_SSP_TABLE_ADDR           EQU 0x000006A8 ; CET Interrupt Shadow Stack Table

; VMCS Host & Guest CET State Fields:
VMCS_HOST_IA32_S_CET                            EQU 0x00006C18 ; Host Supervisor CET Control Field
VMCS_HOST_SSP                                   EQU 0x00006C1A ; Host Ring 0 Shadow Stack Pointer
VMCS_HOST_INTR_SSP_TABLE_ADDR                   EQU 0x00006C1C ; Host Legacy IST SSP Table (0 for FRED)

VMCS_GUEST_S_CET                                EQU 0x00006828 ; Guest Supervisor CET Control Register
VMCS_GUEST_SSP                                  EQU 0x0000682A ; Guest Shadow Stack Pointer
VMCS_GUEST_INTR_SSP_TABLE                       EQU 0x0000682C ; Guest Interrupt Shadow Stack Table Pointer

; VMCS Entry/Exit Control Bits Required to Load CET State on VM-Exit & VM-Entry:
VM_EXIT_LOAD_HOST_CET_STATE                     EQU (1 << 28)  ; VM-Exit Control Bit 28: Restore Host CET/SSP on Exit
VM_ENTRY_LOAD_GUEST_CET_STATE                   EQU (1 << 20)  ; VM-Entry Control Bit 20: Load Guest CET/SSP on Entry

; CET Control Bits (IA32_S_CET / IA32_U_CET):
CET_SH_STK_EN                                   EQU (1 << 0)   ; Bit 0: Enable Shadow Stacks (Blocks ROP/RET Tampering)
CET_WR_SHSTK_EN                                 EQU (1 << 1)   ; Bit 1: Enable WRSSQ (Keep 0 to Block Shadow Stack Writes)
CET_ENDBR_EN                                    EQU (1 << 2)   ; Bit 2: Enable Indirect Branch Tracking (Enforces ENDBR64)
CET_LEG_IW_EN                                   EQU (1 << 3)   ; Bit 3: Legacy Compatibility Bitmap (Keep 0 for Strict IBT)
CET_NO_TRACK_EN                                 EQU (1 << 4)   ; Bit 4: NOTRACK Prefix Bypass (Keep 0 to Block JOP)
CET_SUPPRESS_DIS                                EQU (1 << 5)   ; Bit 5: Disable IBT Suppression on FAR Branches (Keep 0)
CET_SUPPRESS_STATE                              EQU (1 << 10)  ; Bit 10: CPU Internal Flag - IBT Suppressed (Keep 0)
CET_TRACKER_STATE                               EQU (1 << 11)  ; Bit 11: CPU Internal Flag - Waiting ENDBR64 (Keep 0)

; Hardened Bitmasks & Hardware Supervisor Token Flags:
CET_STRICT_HARDENED_MASK                        EQU (CET_SH_STK_EN | CET_ENDBR_EN) ; Active: SH_STK_EN + ENDBR_EN (0x05)
CET_SSP_BUSY_TOKEN_BIT                          EQU (1 << 0)   ; Bit 0 of Supervisor SSP Token (Must be 1 in memory)
;-------------------------------------------------------------------------------------------------------------------------

;The code structure:





















;-------------------------------------------------------------------------------------------------------------------------
;								EPT (Extended Page Tables - Sandbox Memory Isolation)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
VMCS_CTRL_EPT_POINTER                           EQU 0x0000201A ; 64-Bit Extended Page Table Pointer (EPTP)
VMCS_CTRL_EPTP_INDEX                            EQU 0x00000004 ; 16-Bit EPTP Index Slot
VMCS_CTRL_EPT_POINTER_LIST_ADDRESS              EQU 0x00002024 ; 64-Bit EPTP List Address

EPT_PERM_READ                                   EQU (1 << 0)   ; Bit 0: Read Access Allowed
EPT_PERM_WRITE                                  EQU (1 << 1)   ; Bit 1: Write Access Allowed
EPT_PERM_EXEC                                   EQU (1 << 2)   ; Bit 2: Supervisor Execute Allowed
EPT_PERM_RWX                                    EQU 0x00000007 ; Full Read + Write + Execute Permissions
EPT_MEM_TYPE_WB                                 EQU (6 << 0)   ; Bits 2:0 = 6 (Write-Back Memory Type in EPTP)
EPT_PAGE_WALK_4_LEVELS                          EQU (3 << 3)   ; Bits 5:3 = 3 (4-Level Page Walk Length - 1)
EPTP_CONFIG_FLAGS                               EQU 0x0000001E ; Write-Back (6) | 4-Level Walk (3 << 3)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:























;-------------------------------------------------------------------------------------------------------------------------
;								GPT (Guest Page Tables - Guest Virtual Memory Translation)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
VMCS_GUEST_CR3                                  EQU 0x00006802 ; 64-Bit Guest CR3 (PML4 Base Pointer)
VMCS_CTRL_CR3_TARGET_COUNT                      EQU 0x0000400A ; 32-Bit CR3-Target Count
VMCS_CTRL_CR3_TARGET_VALUE_0                    EQU 0x00006008 ; 64-Bit CR3-Target Value 0

GPT_FLAG_PRESENT                                EQU (1 << 0)   ; Bit 0: Page Present in Memory
GPT_FLAG_RW                                     EQU (1 << 1)   ; Bit 1: Read/Write Access Allowed
GPT_FLAG_USER                                   EQU (1 << 2)   ; Bit 2: User-Mode (Ring 3) Access Allowed
GPT_FLAG_PWT                                    EQU (1 << 3)   ; Bit 3: Page-Level Write-Through
GPT_FLAG_PCD                                    EQU (1 << 4)   ; Bit 4: Page-Level Cache Disable
GPT_FLAG_ACCESSED                               EQU (1 << 5)   ; Bit 5: Page Accessed Flag
GPT_FLAG_DIRTY                                  EQU (1 << 6)   ; Bit 6: Page Dirty Flag (Written)
GPT_FLAG_PS_2MB                                 EQU (1 << 7)   ; Bit 7: Page Size (1 = 2MB Large Page in PD)
GPT_FLAG_GLOBAL                                 EQU (1 << 8)   ; Bit 8: Global TLB Entry (Not Flushed on CR3 Load)
GPT_FLAG_NX                                     EQU (1 << 63)  ; Bit 63: No-Execute (Requires IA32_EFER.NXE=1)

GPT_ENTRY_KERNEL_RW                             EQU 0x00000003 ; Present + Read/Write (Supervisor Only)
GPT_ENTRY_USER_RW                               EQU 0x00000007 ; Present + Read/Write + User Access
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:




















;									SGX (SOFTWARE GUARD EXTENSIONS)
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; 3. INTEL SGX ARCHITECTURAL MSRS, OPCODES & HARDWARE STRUCTURES (ZERO-SDK)
; ==============================================================================
;defines + structure:
MSR_IA32_SGXLEPUBKEYHASH0       EQU 0x0000008C  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [63:0]
MSR_IA32_SGXLEPUBKEYHASH1       EQU 0x0000008D  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [127:64]
MSR_IA32_SGXLEPUBKEYHASH2       EQU 0x0000008E  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [191:128]
MSR_IA32_SGXLEPUBKEYHASH3       EQU 0x0000008F  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [255:192]
MSR_IA32_SGX_SVN_STATUS         EQU 0x00000500  ; [32-Bit PM: YES] [R/O] SGX TCB Microcode Version

; SGX Activation Bitmasks for IA32_FEATURE_CONTROL (0x3A):
FEAT_CTRL_SGX_LC_ENABLE         EQU (1 << 17)   ; Bit 17: Unlock Writable IA32_SGXLEPUBKEYHASH0..3
FEAT_CTRL_SGX_ENABLE            EQU (1 << 18)   ; Bit 18: Enable SGX Instructions (ENCLS / ENCLU)
FEAT_CTRL_VMX_AND_SGX_LOCK      EQU 0x00060005  ; Bit 0 (Lock) | Bit 2 (VMX) | Bit 17 (SGX_LC) | Bit 18 (SGX)

; ENCLS Leaf Opcodes (Ring 0 Supervisor Enclave Management):
ENCLS_ECREATE                   EQU 0x00000000  ; Create SECS inside EPC
ENCLS_EADD                      EQU 0x00000001  ; Add EPC Page (TCS / REG)
ENCLS_EINIT                     EQU 0x00000002  ; Verify RSA-3072 SIGSTRUCT & Launch Enclave
ENCLS_EREMOVE                   EQU 0x00000003  ; Destroy EPC Page
ENCLS_EEXTEND                   EQU 0x0000000B  ; Measure 256B Chunk into SHA-256 MRENCLAVE

; ENCLU Leaf Opcodes (Ring 3 Unprivileged Enclave Execution):
ENCLU_EREPORT                   EQU 0x00000000  ; Generate Hardware Cryptographic Report
ENCLU_EGETKEY                   EQU 0x00000001  ; Derive Hardware Seal / Report AES-128 Key
ENCLU_EENTER                    EQU 0x00000002  ; Enter Hardware-Encrypted Enclave
ENCLU_ERESUME                   EQU 0x00000003  ; Resume Enclave after Interrupt (AEX)
ENCLU_EEXIT                     EQU 0x00000004  ; Exit Enclave Cleanly to Target RIP

; SECINFO Page Type & Permission Flags:
SECINFO_FLAGS_R                 EQU (1 << 0)    ; Read Permission
SECINFO_FLAGS_W                 EQU (1 << 1)    ; Write Permission
SECINFO_FLAGS_X                 EQU (1 << 2)    ; Execute Permission
SECINFO_PT_SECS                 EQU (0x00 << 8) ; Page Type: SECS
SECINFO_PT_TCS                  EQU (0x01 << 8) ; Page Type: Thread Control Structure
SECINFO_PT_REG                  EQU (0x02 << 8) ; Page Type: Regular Code/Data Page

; SECS Attributes Flags:
SECS_ATTR_INIT                  EQU (1 << 0)    ; Enclave Initialized (Set by EINIT)
SECS_ATTR_DEBUG                 EQU (1 << 1)    ; 0 = Production Mode (Blocks EDBGRD/EDBGWR!)
SECS_ATTR_MODE64BIT             EQU (1 << 2)    ; 1 = 64-Bit Enclave Execution Mode
SECS_ATTR_PROVISIONKEY          EQU (1 << 4)    ; Allow EGETKEY Provisioning Key
SECS_ATTR_EINITTOKENKEY         EQU (1 << 5)    ; Allow EGETKEY Launch Token Key

; ------------------------------------------------------------------------------
; SGX Physical Memory Map Extension (Fits Cleanly into Your Bare-Metal Layout)
; ------------------------------------------------------------------------------
; Host Staging Buffers (Unencrypted RAM used as input to ENCLS):
MEM_SGX_STAGING_BASE            EQU 0x00026000  ; 16KB: SGX Staging Structures (0x26000 - 0x29FFF)
MEM_SGX_PAGEINFO_BASE           EQU 0x00026000  ; 32B-aligned PAGEINFO + 64B-aligned SECINFO
MEM_SGX_SECS_TEMPLATE           EQU 0x00026100  ; 4KB-aligned SECS Source Template
MEM_SGX_TCS_TEMPLATE            EQU 0x00027000  ; 4KB-aligned TCS Source Template
MEM_SGX_SIGSTRUCT_BASE          EQU 0x00028000  ; 4KB-aligned 1808B RSA-3072 SIGSTRUCT
MEM_SGX_EINITTOKEN_BASE         EQU 0x00029000  ; 512B-aligned 304B EINITTOKEN

; Hardware-Encrypted EPC / PRMRR Pages (NEVER map this range into Guest EPT!):
MEM_SGX_EPC_BASE                EQU 0x80000000  ; 16KB Encrypted EPC Region (PRMRR Base)
MEM_SGX_EPC_SECS                EQU 0x80000000  ; 4KB: Encrypted SECS (Enclave Control)
MEM_SGX_EPC_TCS                 EQU 0x80001000  ; 4KB: Encrypted TCS (Thread Entry Point)
MEM_SGX_EPC_CODE                EQU 0x80002000  ; 4KB: Encrypted Enclave Secret Code (R+X)
MEM_SGX_EPC_DATA                EQU 0x80003000  ; 4KB: Encrypted Enclave Secret Vault (R+W)
FEAT_CTRL_VMX_AND_SGX_LOCK      EQU 0x00060005  ; Bit 0 (Lock) | Bit 2 (VMX) | Bit 17 (SGX_LC) | Bit 18 (SGX)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:

; ==============================================================================
; [13.1] UNIFIED VMX + SGX SILICON ACTIVATION & LOCKDOWN (0x3A & 0x8C-0x8F)
;        Purpose: Enables VMX + SGX + Launch Control in a single atomic lock
;                 on IA32_FEATURE_CONTROL (0x3A), then programs custom pubkey.
; ==============================================================================
    ; 1. Check CPUID Leaf 7.0 for SGX (EBX[2]) & SGX Launch Control (EBX[30])
    mov eax, 7
    xor ecx, ecx
    cpuid
    mov r14d, FEAT_CTRL_ENABLE_AND_LOCK     ; Default mask = 0x05 (Lock + VMXON Outside SMX)

    bt  ebx, 2                              ; Bit 2 = SGX supported?
    jnc .check_feature_ctrl_lock
    or  r14d, FEAT_CTRL_SGX_ENABLE          ; Add Bit 18 (SGX Global Enable)

    bt  ebx, 30                             ; Bit 30 = SGX Launch Control (Writable 0x8C-0x8F)?
    jnc .check_feature_ctrl_lock
    or  r14d, FEAT_CTRL_SGX_LC_ENABLE       ; Add Bit 17 (Unlock 0x8C-0x8F MSRs)

    ; 2. Read IA32_FEATURE_CONTROL (0x3A) & Commit Atomic Lock
.check_feature_ctrl_lock:
    mov ecx, MSR_IA32_FEATURE_CONTROL       ; 0x3A
    rdmsr
    bt  eax, 0                              ; Bit 0 = Already locked by BIOS?
    jc  .verify_bios_locks
    or  eax, r14d                           ; Combine VMX + SGX + SGX_LC + Lock (Bit 0)
    wrmsr
    jmp .program_sgx_pubkey

.verify_bios_locks:
    bt  eax, 2                              ; Must at least have VMXON Outside SMX
    jnc .vmx_disabled_by_bios

    ; 3. Program Custom SHA-256 PubKey Hash into 0x8C-0x8F (ONLY if Bit 17 is active!)
.program_sgx_pubkey:
    bt  eax, 17                             ; Verify SGX_LC_ENABLE (Bit 17) is actually ON
    jnc .sgx_msr_done                       ; Skip WRMSR 0x8C-0x8F if locked to Intels key

    mov rsi, custom_pubkey_sha256_hash      ; Pointer to 32-byte SHA-256 hash of your RSA-3072 key
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH0      ; 0x8C
    mov eax, [rsi + 0]
    mov edx, [rsi + 4]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH1      ; 0x8D
    mov eax, [rsi + 8]
    mov edx, [rsi + 12]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH2      ; 0x8E
    mov eax, [rsi + 16]
    mov edx, [rsi + 20]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH3      ; 0x8F
    mov eax, [rsi + 24]
    mov edx, [rsi + 28]
    wrmsr

.sgx_msr_done:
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

; creating the encrypted key:
; ==============================================================================
; SILICON CHAOS KEYGEN (THERMAL + VOLTAGE + ENERGY + RDTSC + RDSEED + AESENC)
; Output: YMM0 = Pure 256-Bit Hardware-Mixed Cryptographic Key (Zero RAM Touch!)
; ==============================================================================
gen_silicon_chaos_key_256:
    ; 1. Harvest Core Thermal Sensor (0x19C) + Core Voltage/Ratio (0x198)
    mov ecx, 0x19C                          ; IA32_THERM_STATUS (Digital Thermal Readout)
    rdmsr
    mov r14d, eax                           ; R14D = Live Core Temp & Throttling flags

    mov ecx, 0x198                          ; IA32_PERF_STATUS (Live Vcore & Ratio)
    rdmsr
    shl rax, 32
    or  r14, rax                            ; R14[63:0] = Voltage + Temp fused

    ; 2. Harvest Package Energy/Current (0x611) + Cycle-Exact TSC
    mov ecx, 0x611                          ; MSR_PKG_ENERGY_STATUS (Live Silicon Power)
    rdmsr
    mov r15d, eax
    rdtsc                                   ; EDX:EAX = Nanosecond-level cycle jitter
    shl rdx, 32
    or  rax, rdx
    xor r15, rax                            ; R15[63:0] = Energy + Cycle Jitter fused

    ; 3. Harvest True Thermal Noise via RDSEED & Mix into XMM0 / XMM1
.s0: rdseed rax
    jnc .s0
    xor rax, r14                            ; Mix Temp+Voltage with Hardware Entropy
    vmovq xmm0, rax

.s1: rdseed rdx
    jnc .s1
    xor rdx, r15                            ; Mix Power+TSC with Hardware Entropy
    vpinsrq xmm0, xmm0, rdx, 1              ; XMM0[127:0] = Seed Block 0

.s2: rdseed rax
    jnc .s2
    rdtsc
    xor rax, rdx
    vmovq xmm1, rax

.s3: rdseed rdx
    jnc .s3
    xor rdx, r14
    vpinsrq xmm1, xmm1, rdx, 1              ; XMM1[127:0] = Seed Block 1

    ; 4. Hardware AES Cryptographic Whitening (Avalanche Diffusion in Silicon)
    vaesenc xmm0, xmm0, xmm1                ; Mix Block 0 with Block 1 via AES S-Box
    vaesenc xmm1, xmm1, xmm0                ; Cross-diffuse Block 1 with Block 0
    vaesenc xmm0, xmm0, xmm1                ; 2nd Avalanche Round
    vaesenc xmm1, xmm1, xmm0                ; 2nd Avalanche Round

    ; 5. Combine into Final 256-Bit Key in YMM0 & Scrub All GPRs Immediately
    vinserti128 ymm0, ymm0, xmm1, 1         ; YMM0[255:0] = Final 256-Bit Chaos Key!
    xor eax, eax
    xor edx, edx
    xor r14d, r14d
    xor r15d, r15d





















;-------------------------------------------------------------------------------------------------------------------------
;								VT-d IOMMU (DMA Remapping Hardware Protection)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
IOMMU_DRHD_BASE_ADDRESS                         EQU 0xFED90000 ; Default Intel VT-d Remapping Unit MMIO Base

IOMMU_REG_VER                                   EQU 0x00000000 ; 32-Bit Version Register
IOMMU_REG_CAP                                   EQU 0x00000008 ; 64-Bit Capability Register
IOMMU_REG_ECAP                                  EQU 0x00000010 ; 64-Bit Extended Capability Register
IOMMU_REG_GCMD                                  EQU 0x00000018 ; 32-Bit Global Command Register (Write-Only)
IOMMU_REG_GSTS                                  EQU 0x0000001C ; 32-Bit Global Status Register (Read-Only)
IOMMU_REG_RTADDR                                EQU 0x00000020 ; 64-Bit Root Table Address Register
IOMMU_REG_CCMD                                  EQU 0x00000028 ; 64-Bit Context Command Register
IOMMU_REG_FSTS                                  EQU 0x00000034 ; 32-Bit Fault Status Register
IOMMU_REG_FECTL                                 EQU 0x00000038 ; 32-Bit Fault Event Control Register

IOMMU_GCMD_TE                                   EQU (1 << 31)  ; Bit 31: Translation Enable (Activate DMA Remapping)
IOMMU_GCMD_SRTP                                 EQU (1 << 30)  ; Bit 30: Set Root Table Pointer
IOMMU_GCMD_WBF                                  EQU (1 << 27)  ; Bit 27: Write Buffer Flush
IOMMU_GCMD_QIE                                  EQU (1 << 26)  ; Bit 26: Queued Invalidation Enable
IOMMU_GCMD_IRE                                  EQU (1 << 25)  ; Bit 25: Interrupt Remapping Enable

IOMMU_GSTS_TES                                  EQU (1 << 31)  ; Bit 31: Translation Enable Status
IOMMU_GSTS_RTPS                                 EQU (1 << 30)  ; Bit 30: Root Table Pointer Status
IOMMU_GSTS_WBFS                                 EQU (1 << 27)  ; Bit 27: Write Buffer Flush Status

IOMMU_ROOT_ENTRY_PRESENT                        EQU (1 << 0)   ; Bit 0: Root Entry Present Flag
IOMMU_CONTEXT_ENTRY_PRESENT                     EQU (1 << 0)   ; Bit 0: Context Entry Present Flag
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:






















;-------------------------------------------------------------------------------------------------------------------------
;									GDT (64-Bit Global Descriptor Table )
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
; --- Physical Memory Anchors & Size Constants ---
VMCS_HYPERVISOR_GDT_BASE                        EQU 0x0004C000 ; 4KB Page: Permanent 64-Bit GDT
VMCS_HYPERVISOR_GDTR_POINTER                    EQU 0x0004C500 ; 10-Byte GDTR Scratchpad (Limit + Base)
GDT_ENTRY_SIZE                                  EQU 8          ; Standard Segment Descriptor Size (8 Bytes)
GDT_SYSTEM_ENTRY_SIZE                           EQU 16         ; 64-Bit System Descriptor Size (TSS = 16 Bytes)
GDT_TOTAL_ENTRIES                               EQU 6          ; 4 Standard Slots + 2 Slots for 16-Byte TSS
GDT_TABLE_LIMIT                                 EQU 0x002F     ; (6 Entries * 8 Bytes) - 1 = 47 (0x2F)
GDT_WIPE_QWORD_COUNT                            EQU 8          ; 64 Bytes Clean Wipe Footprint

; --- GDT Byte Offsets & Segment Selectors (RPL=0, TI=0) ---
GDT_OFFSET_NULL                                 EQU 0x00       ; Offset +0:  Null Descriptor
GDT_OFFSET_KERNEL_CODE                          EQU 0x08       ; Offset +8:  64-Bit Hypervisor Code Segment
GDT_OFFSET_KERNEL_DATA                          EQU 0x10       ; Offset +16: 64-Bit Hypervisor Data Segment
GDT_OFFSET_TSS_LOW                              EQU 0x18       ; Offset +24: 64-Bit TSS Descriptor (Lower 8 Bytes)
GDT_OFFSET_TSS_HIGH                             EQU 0x20       ; Offset +32: 64-Bit TSS Descriptor (Upper 8 Bytes)

GDT_SELECTOR_NULL                               EQU 0x0000     ; Null Selector
GDT_SELECTOR_KERNEL_CODE                        EQU 0x0008     ; Hypervisor Ring 0 Code Selector
GDT_SELECTOR_KERNEL_DATA                        EQU 0x0010     ; Hypervisor Ring 0 Data Selector
GDT_SELECTOR_TSS                                EQU 0x0018     ; Hypervisor Ring 0 Task Register Selector

; --- GDT Access Byte & Granularity Flags (Architectural Bitmasks) ---
GDT_ACCESS_PRESENT                              EQU (1 << 7)   ; Bit 7: Segment Present in Memory
GDT_ACCESS_DPL0                                 EQU (0 << 5)   ; Bits 6:5: Ring 0 Privilege Level
GDT_ACCESS_DPL3                                 EQU (3 << 5)   ; Bits 6:5: Ring 3 Privilege Level
GDT_ACCESS_DESCRIPTOR                           EQU (1 << 4)   ; Bit 4: 1 = Code/Data Segment, 0 = System (TSS)
GDT_ACCESS_EXECUTABLE                           EQU (1 << 3)   ; Bit 3: 1 = Code Segment, 0 = Data Segment
GDT_ACCESS_RW                                   EQU (1 << 1)   ; Bit 1: Readable (Code) / Writable (Data)

GDT_FLAG_GRANULARITY_4K                         EQU (1 << 7)   ; Bit 7 (Flags): 4KB Page Granularity
GDT_FLAG_SIZE_32                                EQU (1 << 6)   ; Bit 6 (Flags): 32-Bit Protected Mode (Must be 0 in 64-Bit)
GDT_FLAG_LONG_MODE                              EQU (1 << 5)   ; Bit 5 (Flags): 64-Bit Long Mode Code Segment

; --- Ready-to-Write 64-Bit Monolithic GDT Descriptors ---
GDT_DESC_NULL                                   EQU 0x0000000000000000 ; Mandatory Null Entry
GDT_DESC_KERNEL_CODE_64                         EQU 0x00209A0000000000 ; Present | DPL 0 | Code | Exec/Read | Long Mode (L=1)
GDT_DESC_KERNEL_DATA_64                         EQU 0x0000920000000000 ; Present | DPL 0 | Data | Read/Write
GDT_DESC_TSS_64_LOW                             EQU 0x00008904C6000067 ; Available 64-Bit TSS (Base=0x4C600, Limit=0x67)
GDT_DESC_TSS_64_HIGH                            EQU 0x0000000000000000 ; Upper 32-Bits of TSS Base (0)
;-------------------------------------------------------------------------------------------------------------------------
;The structure code:


















;-------------------------------------------------------------------------------------------------------------------------
;										 TSS (64-Bit Task State Segment)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:

; --- Physical Memory Anchors & Size Constants ---
VMCS_HYPERVISOR_TSS_BASE                        EQU 0x0004C600 ; 104-Byte 64-Bit TSS Structure
TSS_SELECTOR                                    EQU 0x0018     ; GDT Selector for TSS (Entries 3 & 4)
TSS_STRUCTURE_SIZE                              EQU 104        ; Architectural 64-Bit TSS Size in Bytes
TSS_LIMIT                                       EQU 0x0067     ; TSS Limit: 104 - 1 = 103 (0x67)
TSS_QWORD_COUNT                                 EQU 13         ; 104 Bytes / 8 = 13 Quadwords
TSS_IOPB_DISABLED_OFFSET                        EQU 0x0068     ; Offset >= Limit Disables I/O Permission Bitmap

; --- 64-Bit TSS Architectural Byte Offsets (104-Byte Structure) ---
TSS_RESERVED_0                                  EQU 0          ; DWord (4B): Reserved (Must be 0)
TSS_RSP0                                        EQU 4          ; QWord (8B): Privilege Level 0 Stack Pointer (0 in Zero-Stack)
TSS_RSP1                                        EQU 12         ; QWord (8B): Privilege Level 1 Stack Pointer
TSS_RSP2                                        EQU 20         ; QWord (8B): Privilege Level 2 Stack Pointer
TSS_RESERVED_1                                  EQU 28         ; QWord (8B): Reserved (Must be 0)
TSS_IST1                                        EQU 36         ; QWord (8B): Interrupt Stack Table 1 (e.g. Double Fault)
TSS_IST2                                        EQU 44         ; QWord (8B): Interrupt Stack Table 2 (e.g. NMI)
TSS_IST3                                        EQU 52         ; QWord (8B): Interrupt Stack Table 3 (e.g. Machine Check)
TSS_IST4                                        EQU 60         ; QWord (8B): Interrupt Stack Table 4
TSS_IST5                                        EQU 68         ; QWord (8B): Interrupt Stack Table 5
TSS_IST6                                        EQU 76         ; QWord (8B): Interrupt Stack Table 6
TSS_IST7                                        EQU 84         ; QWord (8B): Interrupt Stack Table 7
TSS_RESERVED_2                                  EQU 92         ; QWord (8B): Reserved (Must be 0)
TSS_RESERVED_3                                  EQU 100        ; Word  (2B): Reserved (Must be 0)
TSS_IOPB_OFFSET                                 EQU 102        ; Word  (2B): 16-Bit Offset to I/O Permission Bitmap

; --- 64-Bit GDT System Descriptor Flags for TSS (16-Byte Entry) ---
TSS_DESC_TYPE_AVAILABLE                         EQU 0x89       ; Present (Bit 7) | DPL 0 | Type 0x9 (64-Bit Available TSS)
TSS_DESC_TYPE_BUSY                              EQU 0x8B       ; Present (Bit 7) | DPL 0 | Type 0xB (64-Bit Busy TSS - After LTR)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:































;-------------------------------------------------------------------------------------------------------------------------
;										IDT (64-Bit Interrupt Descriptor Table)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:

; --- Physical Memory Anchors ---
VMCS_HYPERVISOR_IDT_BASE                        EQU 0x0004C700 ; 4KB Page: 256 * 16-Byte IDT Gates
VMCS_HYPERVISOR_IDTR_POINTER                    EQU 0x0004D700 ; 10-Byte IDTR Scratchpad (Limit + Base)
IDT_MAX_ENTRIES                                 EQU 256        ; Total Architectural Interrupt Vectors (0-255)
IDT_ENTRY_SIZE                                  EQU 16         ; 64-Bit Gate Descriptor Size in Bytes
IDT_TABLE_LIMIT                                 EQU 0x0FFF     ; (256 * 16) - 1 = 4095 Bytes

; --- 64-Bit IDT Gate Descriptor Byte Offsets (16-Byte Structure) ---
IDT_OFFSET_LOW                                  EQU 0          ; Word  (2B): Handler Offset Bits [15:0]
IDT_SELECTOR                                    EQU 2          ; Word  (2B): Target Code Segment Selector (0x0008)
IDT_IST                                         EQU 4          ; Byte  (1B): Interrupt Stack Table Index (Bits 2:0, 0=Disabled)
IDT_TYPE_ATTR                                   EQU 5          ; Byte  (1B): Gate Type, DPL & Present Flag
IDT_OFFSET_MID                                  EQU 6          ; Word  (2B): Handler Offset Bits [31:16]
IDT_OFFSET_HIGH                                 EQU 8          ; DWord (4B): Handler Offset Bits [63:32]
IDT_RESERVED                                    EQU 12         ; DWord (4B): Reserved (Must be 0)

; --- IDT Gate Type Attributes (Byte Offset +5) ---
IDT_ATTR_PRESENT                                EQU (1 << 7)   ; Bit 7: Segment Present Flag
IDT_ATTR_DPL0                                   EQU (0 << 5)   ; Bits 6:5: Ring 0 Privilege (Kernel/Hypervisor)
IDT_ATTR_DPL3                                   EQU (3 << 5)   ; Bits 6:5: Ring 3 Privilege (User Accessible)
IDT_TYPE_INTERRUPT_GATE_64                      EQU 0x0E       ; 64-Bit Interrupt Gate (Clears IF Flag on Entry)
IDT_TYPE_TRAP_GATE_64                           EQU 0x0F       ; 64-Bit Trap Gate (Preserves IF Flag on Entry)

; Combined Ready-to-Use Gate Attributes
IDT_GATE_RING0_INT                              EQU 0x8E       ; Present | DPL 0 | 64-Bit Interrupt Gate (0x80 | 0x0E)
IDT_GATE_RING0_TRAP                             EQU 0x8F       ; Present | DPL 0 | 64-Bit Trap Gate (0x80 | 0x0F)
IDT_GATE_RING3_INT                              EQU 0xEE       ; Present | DPL 3 | 64-Bit Interrupt Gate (0xE0 | 0x0E)

; --- Architectural CPU Exception Vectors (0 - 31) ---
VEC_DE_DIVIDE_ERROR                             EQU 0          ; #DE: Divide Error (Fault)
VEC_DB_DEBUG                                    EQU 1          ; #DB: Debug Exception (Fault/Trap)
VEC_NMI_INTERRUPT                               EQU 2          ; NMI: Non-Maskable External Interrupt
VEC_BP_BREAKPOINT                               EQU 3          ; #BP: Breakpoint (INT3 - Trap)
VEC_OF_OVERFLOW                                 EQU 4          ; #OF: Overflow (INTO - Trap)
VEC_BR_BOUND_RANGE                              EQU 5          ; #BR: BOUND Range Exceeded (Fault)
VEC_UD_INVALID_OPCODE                           EQU 6          ; #UD: Invalid Opcode (Fault)
VEC_NM_DEVICE_NOT_AVAIL                         EQU 7          ; #NM: Device Not Available / No Math Coprocessor
VEC_DF_DOUBLE_FAULT                             EQU 8          ; #DF: Double Fault (Abort - Error Code 0)
VEC_TS_INVALID_TSS                              EQU 10         ; #TS: Invalid TSS (Fault - Error Code)
VEC_NP_SEGMENT_NOT_PRESENT                      EQU 11         ; #NP: Segment Not Present (Fault - Error Code)
VEC_SS_STACK_FAULT                              EQU 12         ; #SS: Stack-Segment Fault (Fault - Error Code)
VEC_GP_GENERAL_PROTECTION                       EQU 13         ; #GP: General Protection Fault (Fault - Error Code)
VEC_PF_PAGE_FAULT                               EQU 14         ; #PF: Page Fault (Fault - Error Code + CR2)
VEC_MF_X87_FPU_ERROR                            EQU 16         ; #MF: x87 FPU Floating-Point Error (Fault)
VEC_AC_ALIGNMENT_CHECK                          EQU 17         ; #AC: Alignment Check (Fault - Error Code 0)
VEC_MC_MACHINE_CHECK                            EQU 18         ; #MC: Machine Check (Abort)
VEC_XM_SIMD_FLOATING_POINT                      EQU 19         ; #XM: SIMD Floating-Point Exception (Fault)
VEC_VE_VIRTUALIZATION_EXCEPTION                 EQU 20         ; #VE: Virtualization Exception (EPT Violation)
VEC_CP_CONTROL_PROTECTION                       EQU 21         ; #CP: Control Protection Exception (CET - Error Code)
;-------------------------------------------------------------------------------------------------------------------------
;The structure code:



























;-------------------------------------------------------------------------------------------------------------------------
;				           FRED (Flexible Return and Event Delivery - Intel Next-Gen)
;-------------------------------------------------------------------------------------------------------------------------
;Defines + structure:
; --- FRED Architectural MSR Addresses ---
IA32_FRED_RSP0                                  EQU 0x000001CC ; Ring 0 Stack Pointer (0 in Zero-Stack Mode)
IA32_FRED_RSP1                                  EQU 0x000001CD ; Ring 1 Stack Pointer
IA32_FRED_RSP2                                  EQU 0x000001CE ; Ring 2 Stack Pointer
IA32_FRED_RSP3                                  EQU 0x000001CF ; Ring 3 Stack Pointer
IA32_FRED_STKLVLS                               EQU 0x000001D0 ; Stack Levels Configuration (4-Bit per Vector)
IA32_FRED_SSP1                                  EQU 0x000001D1 ; Ring 1 Shadow Stack Pointer (CET)
IA32_FRED_SSP2                                  EQU 0x000001D2 ; Ring 2 Shadow Stack Pointer (CET)
IA32_FRED_SSP3                                  EQU 0x000001D3 ; Ring 3 Shadow Stack Pointer (CET)
IA32_FRED_CONFIG                                EQU 0x000001D4 ; FRED Entry Point Linear Address & Ring 3 Config
IA32_FRED_SSP0                                  EQU 0x000001D5 ; Ring 0 Shadow Stack Pointer (Alias to IA32_PL0_SSP)
IA32_FRED_CONFIG								EQU 0x000001D4 ; FRED Ring-0 Event Delivery Config

; --- CPUID & CR4 Activation Bitmasks ---
CPUID_FRED_LEAF                                 EQU 0x00000007 ; CPUID Leaf 7
CPUID_FRED_SUBLEAF                              EQU 0x00000001 ; CPUID Sub-Leaf 1
CPUID_FRED_BIT                                  EQU (1 << 17)  ; CPUID.07H.01H:EAX[17] = FRED Supported
CR4_FRED_ENABLE                                 EQU (1 << 32)  ; CR4 Bit 32: Activate FRED Event Delivery

; --- IA32_FRED_CONFIG MSR Bitfields (0x1D4) ---
FRED_CONFIG_INT_ENABLE_MASK                     EQU (1 << 0)   ; Bit 0: Enable Interrupts on Ring 3 Entry
FRED_CONFIG_NMI_BLOCK_MASK                      EQU (1 << 1)   ; Bit 1: Block NMI Delivery
FRED_CONFIG_RESERVED_MASK                       EQU 0x0000003C ; Bits 5:2: Reserved (Must be 0)
FRED_CONFIG_ENTRYPOINT_MASK                     EQU 0xFFFFFFFFFFFFFFC0 ; Bits 63:6: 64-Byte Aligned Event Handler Base

; --- FRED Stack Frame Event Types (Reported on Event Delivery) ---
FRED_EVENT_TYPE_EXTERNAL_INT                    EQU 0          ; External Hardware Interrupt
FRED_EVENT_TYPE_NMI                             EQU 2          ; Non-Maskable Interrupt (NMI)
FRED_EVENT_TYPE_HW_EXCEPTION                    EQU 3          ; Hardware Fault / Trap / Abort (#PF, #GP, #DF)
FRED_EVENT_TYPE_SW_INTERRUPT                    EQU 4          ; Software Interrupt (INT n)
FRED_EVENT_TYPE_PRIV_SW_EXCEPTION               EQU 5          ; Privileged Software Exception (INT1 / ICEBP)
FRED_EVENT_TYPE_SW_EXCEPTION                    EQU 6          ; Software Exception (INT3 / INTO)
FRED_EVENT_TYPE_SYSCALL                         EQU 7          ; SYSCALL / SYSENTER / SYSRET / SYSEXIT
;-------------------------------------------------------------------------------------------------------------------------
; Note: FRED replaces the legacy IDT and TSS task-gate model with a unified,
; stack-based event delivery mechanism that is faster and far more secure
; (so both cannot be active at the same time).
; Included here as a complete reference implementation so you can explore,
; build, and learn how next-gen Intel event delivery works!
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:


































vmlaunch









; I'm going to check on them later
; --- VMCS Segment Access Rights Constants (Intel SDM Vol. 3C) ---
VMCS_SEG_ACCESS_CODE_64                         EQU 0x0000A09B ; Present, Ring 0, Exec/Read, L=1 (64-Bit Code), G=1
VMCS_SEG_ACCESS_DATA_64                         EQU 0x0000C093 ; Present, Ring 0, Read/Write, D/B=1, G=1
VMCS_SEG_ACCESS_UNUSABLE                        EQU 0x00010000 ; Bit 16 = 1: Segment Unusable (Mandatory for LDTR)
VMCS_SEG_ACCESS_TSS_64_BUSY                     EQU 0x0000008B ; Present, Ring 0, Type=0xB (64-Bit Busy TSS)
