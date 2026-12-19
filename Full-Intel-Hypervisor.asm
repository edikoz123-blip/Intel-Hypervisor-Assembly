[bits 64]
[org 0x5000]  ;that document is the first so he the only one who have it! (for now Im going to put also MSR document)

; ==============================================================================
;           SYSTEM PHYSICAL MEMORY MAP (4KB ALIGNED BARE-METAL LAYOUT)
; ==============================================================================
; Legend:
;   * Strictly non-overlapping, 4KB page-aligned physical layout.
;   * Low Memory (0x00005000 - 0x00099FFF): Host Exclusive (Unmapped in Guest EPT).
;   * High Memory (0x80000000+): Hardware-Encrypted SGX EPC Vault (PRMRR).
; ==============================================================================

; ==============================================================================
;        TIER 1: LOW CONVENTIONAL RAM — HYPERVISOR CORE & HARDWARE BITMAPS
;        (0x00005000 - 0x0007FFFF | Spaced 16KB-32KB Apart | Below EBDA 0x80000)
; ==============================================================================

; --- 1. Hypervisor Core Code (64KB Dedicated) ---
MEM_HYPERVISOR_CODE_BASE        EQU 0x00005000 ; 64KB (0x05000 - 0x14FFF): Hypervisor Core Code ([org 0x5000])

; --- 2. VMX Hardware Control Regions (16KB Slot Each = 4KB Active + 12KB Buffer) ---
MEM_VMXON_REGION_BASE           EQU 0x00018000 ; 16KB Slot (0x18000 - 0x1BFFF): 4KB VMXON + 12KB Guard Buffer
MEM_VMCS_REGION_BASE            EQU 0x0001C000 ; 16KB Slot (0x1C000 - 0x1FFFF): 4KB Guest VMCS + 12KB Guard Buffer
MEM_VMCS_SHADOW_BASE            EQU 0x00020000 ; 16KB Slot (0x20000 - 0x23FFF): 4KB Shadow VMCS + 12KB Guard Buffer

; --- 3. Descriptors & Event Delivery (16KB Slot Each = 4KB Active + 12KB Buffer) ---
MEM_GDT_TSS_BASE                EQU 0x00024000 ; 16KB Slot (0x24000 - 0x27FFF): Host GDT, TSS & Descriptor Pointers
MEM_IDT_FRED_BASE               EQU 0x00028000 ; 16KB Slot (0x28000 - 0x2BFFF): Host IDT / FRED Event Delivery Page

; --- 4. Permission Bitmaps & MSR Swap Lists (16KB Slot Each) ---
MEM_MSR_BITMAP_BASE             EQU 0x0002C000 ; 16KB Slot (0x2C000 - 0x2FFFF): 4KB MSR Bitmap + 12KB Guard Buffer
MEM_IO_BITMAP_A_BASE            EQU 0x00030000 ; 16KB Slot (0x30000 - 0x33FFF): 4KB I/O Bitmap A + 12KB Guard Buffer
MEM_IO_BITMAP_B_BASE            EQU 0x00034000 ; 16KB Slot (0x34000 - 0x37FFF): 4KB I/O Bitmap B + 12KB Guard Buffer
MEM_VMCS_MSR_LISTS_BASE         EQU 0x00038000 ; 16KB Slot (0x38000 - 0x3BFFF): VM-Entry / VM-Exit MSR Lists

; --- 5. Hardware Cryptography: SGX Staging & Key Locker (32KB + 16KB Slots) ---
MEM_SGX_STAGING_BASE            EQU 0x00040000 ; 32KB Slot (0x40000 - 0x47FFF): 20KB SGX Staging + 12KB Guard Buffer
MEM_KEYLOCKER_HANDLE_BASE       EQU 0x00048000 ; 16KB Slot (0x48000 - 0x4BFFF): Sealed Key Handle(s) + Guard Buffer

; --- 6. VT-d IOMMU & Virtual-APIC Hardware Region (32KB Slot) ---
MEM_IOMMU_APIC_BASE             EQU 0x00050000 ; 32KB Slot (0x50000 - 0x57FFF): 20KB IOMMU/APIC + 12KB Guard Buffer

; --- 7. Low Host Scratch Pool (160KB Clean Conventional RAM) ---
MEM_HOST_LOW_SCRATCH_BASE       EQU 0x00058000 ; 160KB (0x58000 - 0x7FFFF): Free Low Conventional RAM Pool

; ==============================================================================
;        TIER 2: DEDICATED RING -1 BLOCKS — TRANSLATION TABLES & STACKS
;        (0x00100000 - 0x013FFFFF | 1MB - 20MB | Completely Unmapped in EPT)
; ==============================================================================

; --- 8. Host, Extended & Guest Page Tables (3MB / 6MB / 6MB Dedicated Blocks) ---
MEM_HOST_PT_BASE                EQU 0x00100000 ; 3MB Block (0x00100000 - 0x003FFFFF): Host Page Tables (VMCS_HOST_CR3)
MEM_EPT_TABLES_BASE             EQU 0x00400000 ; 6MB Block (0x00400000 - 0x009FFFFF): EPT Tables + Guard Page + 4KB Splits
MEM_GPT_TABLES_BASE             EQU 0x00A00000 ; 6MB Block (0x00A00000 - 0x00FFFFFF): Guest Page Tables (VMCS_GUEST_CR3)

; --- 9. CET Shadow Stacks & FRED Event Stacks (4MB Dedicated Block) ---
MEM_CET_FRED_STACKS_BASE        EQU 0x01000000 ; 4MB Block (0x01000000 - 0x013FFFFF): CET SSPs (D=1,W=0) & FRED RSPs

; --- 10. Guest Physical RAM Base (20MB+) ---
MEM_Mapping_Digital             EQU 0x01400000 ; 20MB+ (0x01400000+): Guest Physical RAM Mapping Base

; --- 11. Silicon-Encrypted SGX EPC / PRMRR Vault (High Physical Memory) ---
MEM_SGX_EPC_BASE                EQU 0x80000000 ; 16KB (0x80000000 - 0x80003FFF): Encrypted EPC Region (PRMRR Base)

; ==============================================================================
;        OFFSET-BASED STRUCTURAL LAYOUT (CALCULATED AT ASSEMBLE-TIME)
; ==============================================================================

; --- 1. Host GDT, TSS & Descriptor Pointers (Anchored to MEM_GDT_TSS_BASE = 0x24000) ---
GDT_BASE_ADDRESS                EQU (MEM_GDT_TSS_BASE + 0x0000) ; 0x00024000 (64-Bit GDT)
TSS_BASE_ADDRESS                EQU (MEM_GDT_TSS_BASE + 0x0100) ; 0x00024100 (64-Bit TSS)
GDTR_POINTER_ADDRESS            EQU (MEM_GDT_TSS_BASE + 0x0200) ; 0x00024200 (10-Byte GDTR)
IDTR_POINTER_ADDRESS            EQU (MEM_GDT_TSS_BASE + 0x0210) ; 0x00024210 (10-Byte IDTR)

; --- 2. Host IDT & FRED Event Delivery (Anchored to MEM_IDT_FRED_BASE = 0x28000) ---
IDT_BASE_ADDRESS                EQU (MEM_IDT_FRED_BASE + 0x0000); 0x00028000 - 0x00028FFF (256 * 16B)

; --- 3. MSR & I/O Permission Bitmaps (Anchored to 0x2C000 - 0x34000) ---
MSR_BITMAP_ADDRESS              EQU (MEM_MSR_BITMAP_BASE  + 0x0000) ; 0x0002C000
IO_BITMAP_A_ADDRESS             EQU (MEM_IO_BITMAP_A_BASE + 0x0000) ; 0x00030000
IO_BITMAP_B_ADDRESS             EQU (MEM_IO_BITMAP_B_BASE + 0x0000) ; 0x00034000

; --- 4. VMCS Auto-MSR Swap Lists (Anchored to MEM_VMCS_MSR_LISTS_BASE = 0x38000) ---
VMCS_EXIT_MSR_STORE_ADDR        EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0000) ; 0x00038000 (16B-aligned)
VMCS_EXIT_MSR_LOAD_ADDR         EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0100) ; 0x00038100 (16B-aligned: Host CLOS 0)
VMCS_ENTRY_MSR_LOAD_ADDR        EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0200) ; 0x00038200 (16B-aligned: Guest CLOS 1)

; --- 5. SGX Host Staging Structures (Anchored to MEM_SGX_STAGING_BASE = 0x40000) ---
SGX_PAGEINFO_ADDRESS            EQU (MEM_SGX_STAGING_BASE + 0x0000) ; 0x00040000 (32B-aligned PAGEINFO)
SGX_SECINFO_ADDRESS             EQU (MEM_SGX_STAGING_BASE + 0x0040) ; 0x00040040 (64B-aligned SECINFO)
SGX_SECS_TEMPLATE_ADDRESS       EQU (MEM_SGX_STAGING_BASE + 0x1000) ; 0x00041000 (Strictly 4KB-aligned SECS)
SGX_TCS_TEMPLATE_ADDRESS        EQU (MEM_SGX_STAGING_BASE + 0x2000) ; 0x00042000 (Strictly 4KB-aligned TCS)
SGX_SIGSTRUCT_ADDRESS           EQU (MEM_SGX_STAGING_BASE + 0x3000) ; 0x00043000 (Strictly 4KB-aligned 1808B)
SGX_EINITTOKEN_ADDRESS          EQU (MEM_SGX_STAGING_BASE + 0x4000) ; 0x00044000 (Strictly 512B-aligned 304B)

; --- 6. Intel Key Locker Sealed Handles (Anchored to MEM_KEYLOCKER_HANDLE_BASE = 0x48000) ---
KL_SEALED_HANDLE_0_ADDRESS      EQU (MEM_KEYLOCKER_HANDLE_BASE + 0x0000) ; 0x00048000 (64B Handle #0)
KL_SEALED_HANDLE_1_ADDRESS      EQU (MEM_KEYLOCKER_HANDLE_BASE + 0x0040) ; 0x00048040 (64B Handle #1)

; --- 7. VT-d IOMMU & Virtual-APIC (Anchored to MEM_IOMMU_APIC_BASE = 0x50000) ---
IOMMU_ROOT_TABLE_ADDRESS        EQU (MEM_IOMMU_APIC_BASE + 0x0000) ; 0x00050000
IOMMU_CONTEXT_TABLE_ADDRESS     EQU (MEM_IOMMU_APIC_BASE + 0x1000) ; 0x00051000
VIRTUAL_APIC_PAGE_ADDRESS       EQU (MEM_IOMMU_APIC_BASE + 0x2000) ; 0x00052000
APIC_ACCESS_PAGE_ADDRESS        EQU (MEM_IOMMU_APIC_BASE + 0x3000) ; 0x00053000
POSTED_INTERRUPT_DESC_ADDRESS   EQU (MEM_IOMMU_APIC_BASE + 0x4000) ; 0x00054000

; --- 8. Host Page Tables - VMCS_HOST_CR3 (Anchored to MEM_HOST_PT_BASE = 0x00100000) ---
HOST_PML4_BASE_ADDRESS          EQU (MEM_HOST_PT_BASE + 0x0000)    ; 0x00100000
HOST_PDPT_BASE_ADDRESS          EQU (MEM_HOST_PT_BASE + 0x1000)    ; 0x00101000
HOST_PD_BASE_ADDRESS            EQU (MEM_HOST_PT_BASE + 0x2000)    ; 0x00102000
HOST_PT_CET_BASE_ADDRESS        EQU (MEM_HOST_PT_BASE + 0x3000)    ; 0x00103000 (4KB PTs for CET D=1,W=0 pages)

; --- 9. EPT - Extended Page Tables (Anchored to MEM_EPT_TABLES_BASE = 0x00400000) ---
EPT_PML4_BASE_ADDRESS           EQU (MEM_EPT_TABLES_BASE + 0x0000) ; 0x00400000
EPT_PDPT_BASE_ADDRESS           EQU (MEM_EPT_TABLES_BASE + 0x1000) ; 0x00401000
EPT_PD_ARRAY_START              EQU (MEM_EPT_TABLES_BASE + 0x2000) ; 0x00402000 - 0x0040BFFF (10x PD)
EPT_GUARD_PAGE_ADDRESS          EQU (MEM_EPT_TABLES_BASE + 0xF000) ; 0x0040F000 (4KB Alignment Guard Page)
EPT_4KB_SPLIT_POOL_START        EQU (MEM_EPT_TABLES_BASE + 0x10000); 0x00410000 - 0x009FFFFF (~5.9MB 4KB PT Pool)

; --- 10. GPT - Guest Page Tables (Anchored to MEM_GPT_TABLES_BASE = 0x00A00000) ---
GPT_PML4_BASE_ADDRESS           EQU (MEM_GPT_TABLES_BASE + 0x0000) ; 0x00A00000
GPT_PDPT_BASE_ADDRESS           EQU (MEM_GPT_TABLES_BASE + 0x1000) ; 0x00A01000
GPT_PD_BASE_ADDRESS             EQU (MEM_GPT_TABLES_BASE + 0x2000) ; 0x00A02000
GPT_PT_BASE_ADDRESS             EQU (MEM_GPT_TABLES_BASE + 0x3000) ; 0x00A03000
GPT_EXPANSION_POOL_START        EQU (MEM_GPT_TABLES_BASE + 0x4000) ; 0x00A04000 - 0x00FFFFFF (~5.98MB GPT Pool)

; --- 11. CET Shadow Stacks & FRED Stacks (Anchored to MEM_CET_FRED_STACKS_BASE = 0x01000000) ---
CET_PL0_SSP_BASE_ADDRESS        EQU (MEM_CET_FRED_STACKS_BASE + 0x0000) ; 0x01000000 (4KB PL0 Shadow Stack)
CET_PL1_SSP_BASE_ADDRESS        EQU (MEM_CET_FRED_STACKS_BASE + 0x2000) ; 0x01002000 (4KB PL1 + 4KB Guard @ 0x1000)
CET_PL2_SSP_BASE_ADDRESS        EQU (MEM_CET_FRED_STACKS_BASE + 0x4000) ; 0x01004000 (4KB PL2 + 4KB Guard @ 0x3000)
CET_PL3_SSP_BASE_ADDRESS        EQU (MEM_CET_FRED_STACKS_BASE + 0x6000) ; 0x01006000 (4KB PL3 + 4KB Guard @ 0x5000)
FRED_RSP0_STACK_ADDRESS         EQU (MEM_CET_FRED_STACKS_BASE + 0x8000) ; 0x01008000 (4KB FRED Ring 0 Stack)
FRED_RSP1_STACK_ADDRESS         EQU (MEM_CET_FRED_STACKS_BASE + 0xA000) ; 0x0100A000 (4KB FRED Level 1 Stack)
FRED_RSP2_STACK_ADDRESS         EQU (MEM_CET_FRED_STACKS_BASE + 0xC000) ; 0x0100C000 (4KB FRED Level 2 Stack)
FRED_RSP3_STACK_ADDRESS         EQU (MEM_CET_FRED_STACKS_BASE + 0xE000) ; 0x0100E000 (4KB FRED Level 3 Stack)

; --- 12. Hardware-Encrypted SGX EPC Pages (Anchored to MEM_SGX_EPC_BASE = 0x80000000) ---
SGX_EPC_SECS_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x0000)    ; 0x80000000 (4KB Encrypted SECS)
SGX_EPC_TCS_ADDRESS             EQU (MEM_SGX_EPC_BASE + 0x1000)    ; 0x80001000 (4KB Encrypted TCS)
SGX_EPC_CODE_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x2000)    ; 0x80002000 (4KB Encrypted Code)
SGX_EPC_DATA_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x3000)    ; 0x80003000 (4KB Encrypted Vault)
;-------------------------------------------------------------------------------------------------------------------------
; Unified Architecture File — Consolidated into modular blocks for maximum clarity, strict alignment, and easy navigation.
; Enjoy exploring the codebase — built to be as clean and resilient as possible.
;------------------------------------------------------------------------------------------------------------------------



; ==============================================================================
;        MSRS-maximum-Speed (FULL ARCHITECTURAL & 32/64-BIT COMPATIBILITY MAP)
; ==============================================================================
; Legend:
;   [32-Bit PM: YES] = Works natively in 32-Bit Protected Mode (Ring 0) & 64-Bit
;   [32-Bit PM: NO]  = Requires 64-Bit Long Mode or Modern Skylake/IceLake+ Silicon
;	PM = Protect Mode
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. CACHE MAXIMIZATION & MEMORY SPEED (L1 / L2 / L3 WRITE-BACK)
; ------------------------------------------------------------------------------
MSR_IA32_PAT                    EQU 0x00000277  ; [32-Bit PM: YES] Page Attribute Table (Set WB = 0x06)
MSR_IA32_MTRRCAP                EQU 0x000000FE  ; [32-Bit PM: YES] MTRR Capabilities (Read-Only)
MSR_IA32_MTRR_DEF_TYPE          EQU 0x000002FF  ; [32-Bit PM: YES] Default Memory Type (Enable + WB)
MSR_IA32_MISC_ENABLE            EQU 0x000001A0  ; [32-Bit PM: YES] Fast-Strings (Bit 0) & HW Prefetchers

;for MISC MSR: 
MISC_FAST_STRINGS_ENABLE        EQU (1 << 0)    ; EAX Bit 0:  1 = Enable 64B ERMSB string ops
MISC_HW_PREFETCH_DISABLE        EQU (1 << 9)    ; EAX Bit 9:  0 = Enable L2 Streamer Prefetcher
MISC_ADJ_CACHELINE_DISABLE      EQU (1 << 19)   ; EAX Bit 19: 0 = Enable 128B Adjacent Line Prefetch
MISC_DCU_STREAMER_DISABLE       EQU (1 << 5)    ; EDX Bit 5:  0 = Enable L1 Data Cache Streamer
MISC_DCU_IP_DISABLE             EQU (1 << 7)    ; EDX Bit 7:  0 = Enable L1 IP-Based Prefetcher

; Combined Masks for Read-Modify-Write on EDX:EAX:
MISC_EAX_PREFETCH_ENABLE_MASK   EQU ~(MISC_HW_PREFETCH_DISABLE | MISC_ADJ_CACHELINE_DISABLE)
MISC_EDX_PREFETCH_ENABLE_MASK   EQU ~(MISC_DCU_STREAMER_DISABLE | MISC_DCU_IP_DISABLE)


PAT_DEFAULT_CLEAN               EQU 0x0007040600070406 ; Entry 0 = WB (0x06)
MTRR_DEF_WB_CLEAN               EQU 0x00000806  ; MTRR Enable (Bit 11) + Write-Back (0x06)
MISC_FAST_STRINGS_ENABLE        EQU (1 << 0)    ; Bit 0: Enable Hardware Fast-String Acceleration

; ------------------------------------------------------------------------------
; 2. DIRECT SILICON CLOCK, TURBO & ZERO-SLEEP LATENCY (CLASSIC + MODERN)
; ------------------------------------------------------------------------------
IA32_PERF_STATUS                EQU 0x00000198  ; [32-Bit PM: YES] Current Core Frequency Ratio (R/O)
IA32_PERF_CTL                   EQU 0x00000199  ; [32-Bit PM: YES] Direct Frequency Multiplier Target (R/W)
IA32_CLOCK_MODULATION           EQU 0x0000019A  ; [32-Bit PM: YES] Clock Duty-Cycle (Keep 0 for 100% Speed)
IA32_ENERGY_PERF_BIAS           EQU 0x000001B0  ; [32-Bit PM: YES] Perf vs Energy Bias (0 = Max Speed, SandyBridge+)
MSR_PKG_CST_CONFIG_CONTROL      EQU 0x000000E2  ; [32-Bit PM: YES] Package C-State Limit (0 = No Deep Sleep)
MSR_TURBO_RATIO_LIMIT           EQU 0x000001AD  ; [32-Bit PM: YES] Max Turbo Core Ratio Limits (R/O on most CPUs)
IA32_THERM_STATUS               EQU 0x0000019C  ; [32-Bit PM: YES] Core Thermal & Throttling Status (R/O)
MSR_PLATFORM_INFO               EQU 0x000000CE  ; [32-Bit PM: YES] Max Non-Turbo Ratio Enumeration (R/O)

; Modern Hardware P-States (HWP - Skylake / Core 6th Gen & Newer):
IA32_PM_ENABLE                  EQU 0x00000770  ; [32-Bit PM: YES*] Enable HWP (Bit 0=1, Requires Skylake+ CPU)
IA32_HWP_CAPABILITIES           EQU 0x00000771  ; [32-Bit PM: YES*] Read Highest/Guaranteed Perf Levels (R/O)
IA32_HWP_REQUEST                EQU 0x00000774  ; [32-Bit PM: YES*] Set EPP=0x00 for Maximum Turbo Speed

CLOCK_MODULATION_FULL_SPEED     EQU 0x00000000  ; 100% Clock Duty-Cycle
PKG_CST_NO_DEEP_SLEEP           EQU 0x00000000  ; C0/C1 Only (Zero Interrupt Wake-Up Latency)
PERF_BIAS_MAX_SPEED             EQU 0x00000000  ; 0 = Absolute Maximum Performance

; ------------------------------------------------------------------------------
; 3. 64-BIT FAST SEGMENT BASES & TSC (LONG MODE / MODERN ONLY)
; ------------------------------------------------------------------------------
MSR_IA32_FS_BASE                EQU 0xC0000100  ; [32-Bit PM: NO]  64-Bit FS Base (Requires Long Mode)
MSR_IA32_GS_BASE                EQU 0xC0000101  ; [32-Bit PM: NO]  64-Bit GS Base (Requires Long Mode)
MSR_IA32_KERNEL_GS_BASE         EQU 0xC0000102  ; [32-Bit PM: NO]  64-Bit SwapGS Base (Requires Long Mode)
MSR_IA32_TSC_AUX                EQU 0xC0000103  ; [32-Bit PM: YES*] Auxiliary Processor ID (RDTSCP Support)
IA32_TIME_STAMP_COUNTER         EQU 0x00000010  ; [32-Bit PM: YES] Direct 64-Bit TSC Counter (EDX:EAX)

; ------------------------------------------------------------------------------
; 4. INTEL RDT / L2 & L3 CACHE RESERVATION (MODERN XEON / CORE ONLY)
; ------------------------------------------------------------------------------
MSR_IA32_PQR_ASSOC              EQU 0x00000C8F  ; [32-Bit PM: NO*] Requires RDT/CAT Silicon Support
IA32_L2_QOS_CFG                 EQU 0x00000C82  ; [32-Bit PM: NO*] L2 Cache Allocation Config
IA32_L2_QOS_MASK_0              EQU 0x00000D10  ; [32-Bit PM: NO*] Host L2 Cache Way Mask
IA32_L2_QOS_MASK_1              EQU 0x00000D11  ; [32-Bit PM: NO*] Guest L2 Cache Way Mask
IA32_L3_QOS_CFG                 EQU 0x00000C81  ; [32-Bit PM: NO*] L3 Cache Allocation Config
IA32_L3_QOS_MASK_0              EQU 0x00000C90  ; [32-Bit PM: NO*] Host L3 Cache Way Mask
IA32_L3_QOS_MASK_1              EQU 0x00000C91  ; [32-Bit PM: NO*] Guest L3 Cache Way Mask

L2_QOS_HOST_FULL_MASK           EQU 0x0000FFFF
L2_QOS_GUEST_TINY_MASK          EQU 0x00000003
L3_QOS_HOST_FULL_MASK           EQU 0x000FFFFF
L3_QOS_GUEST_TINY_MASK          EQU 0x00000003

; ------------------------------------------------------------------------------
; 1D. X2APIC FAST INTERRUPT PIPELINE, ZERO TSC DRIFT & THROTTLE CONTROL
; ------------------------------------------------------------------------------
IA32_APIC_BASE                  EQU 0x0000001B  ; [32-Bit PM: YES] Local APIC Base & x2APIC Mode Enable
IA32_TSC_ADJUST                 EQU 0x0000003B  ; [32-Bit PM: YES] Architectural TSC Offset Adjustment (0 = Clean)
IA32_THERM_INTERRUPT            EQU 0x0000019B  ; [32-Bit PM: YES] Thermal Interrupt Control (0 = No IRQ Overhead)
IA32_PERF_LIMIT_REASONS         EQU 0x0000064F  ; [32-Bit PM: YES*] Core Throttle Status & Clear Register

APIC_BASE_X2APIC_ENABLE         EQU ((1 << 11) | (1 << 10)) ; Bit 11 (APIC Global En) + Bit 10 (x2APIC Mode)
TSC_ADJUST_ZERO_DRIFT           EQU 0x0000000000000000      ; Zero out BIOS TSC offset for cycle-exact timing

; ------------------------------------------------------------------------------
; 1E. CYCLE-EXACT TSC DEADLINE TIMER & C1E FREQUENCY LOCK
; ------------------------------------------------------------------------------
IA32_TSC_DEADLINE               EQU 0x000006E0  ; [32-Bit PM: YES*] Cycle-Exact APIC Timer Target (R/W)
MSR_POWER_CTL                   EQU 0x000001FC  ; [32-Bit PM: YES*] C1E & Power Control Overrides (Bit 1 = C1E)
POWER_CTL_C1E_DISABLE_MASK      EQU ~(1 << 1)   ; Clear Bit 1 to Prevent Clock Drop on Idle

; ------------------------------------------------------------------------------
; 1F. UNTHROTTLED PIPELINE & POWER LIMIT UNLOCK (FINAL SPEED LAYER)
; ------------------------------------------------------------------------------
IA32_SPEC_CTRL                  EQU 0x00000048  ; [32-Bit PM: YES*] Set 0 for Maximum Unthrottled Branch Speed
MSR_RAPL_POWER_UNIT             EQU 0x00000606  ; [32-Bit PM: YES*] Power & Energy Units Enumeration (R/O)
MSR_PKG_POWER_LIMIT             EQU 0x00000610  ; [32-Bit PM: YES*] Package Turbo Power Limits (PL1 / PL2)

SPEC_CTRL_MAX_SPEED_ZERO        EQU 0x00000000  ; Disable Speculative Throttling for Maximum IPC

; ==============================================================================
;        FINAL ARCHITECTURAL TELEMETRY & TRACE LOCK MSRS (EQU)
; ==============================================================================
IA32_MPERF                      EQU 0x000000E7  ; [32-Bit PM: YES] Maximum Performance Clock Counter (R/W)
IA32_APERF                      EQU 0x000000E8  ; [32-Bit PM: YES] Actual Performance Clock Counter (R/W)
IA32_RTIT_CTL                   EQU 0x00000570  ; [32-Bit PM: YES*] Intel Processor Trace Control (Trap in Bitmap)

; ==============================================================================
; [8] HARDWARE PREFETCHERS, PMU & BRANCH PIPELINE CLEANUP (EQU DEFINITIONS)
; ==============================================================================

; --- 2. IA32_PERF_GLOBAL_CTRL (0x38F) - Performance Monitoring Unit (PMU) ---
MSR_IA32_PERF_GLOBAL_CTRL       EQU 0x0000038F
PERF_GLOBAL_CTRL_DISABLE_ALL    EQU 0x00000000  ; 0 = Stop all background PMC counter ticks

; --- 3. IA32_DEBUGCTL (0x1D9) - Branch Trace & LBR Pipeline Overhead ---
MSR_IA32_DEBUGCTL               EQU 0x000001D9
DEBUGCTL_CLEAN_ZERO             EQU 0x00000000  ; 0 = Disable LBR, BTS, TR (Zero branch overhead)

; ==============================================================================

;												The code:
;-----------------------------------------------------------------------------------------------------------

; ==============================================================================
;   APPLY_CPU_SPEED_LAWS (FLAT, ZERO-STACK, ZERO-GP, MAXIMUM DENSITY)
;   Clobbers: RAX, RBX, RCX, RDX, R8..R11, R14, R15
; ==============================================================================
; ==============================================================================
; [0] PACKED CPUID CACHE -> R8..R11
;     Executes CPUID once per leaf and packs 8x 32-bit outputs into 4x 64-bit
;     registers (Upper 32 bits = High Reg | Lower 32 bits = Low Reg).
;
; REG | LEAF | PACKING [63:32 | 31:0] | BIT  | SRC BIT | HARDWARE FEATURE
; ----+------+------------------------+------+---------+------------------------
; R8  |  1   | [ ECX        | EDX   ] |  22  | EDX[22] | ACPI / Clock Modulation
;     |      |                        |  53  | ECX[21] | x2APIC MSR Controller
;     |      |                        |  63  | ECX[31] | Hypervisor (1=VM, 0=HW)
; ----+------+------------------------+------+---------+------------------------
; R9  |  1   | [ EBX        | EAX   ] | 31:0 | EAX     | CPU Family/Model/Step
;     |      |                        | 63:56| EBX[31:24]| Initial Local APIC ID
; ----+------+------------------------+------+---------+------------------------
; R10 |  6   | [ ECX        | EAX   ] |   0  | EAX[0]  | Digital Thermal Sensor
;     |      |                        |   7  | EAX[7]  | HWP (Auto Turbo P-State)
;     |      |                        |  35  | ECX[3]  | EPB (Energy-Perf Bias)
; ----+------+------------------------+------+---------+------------------------
; R11 |  7.0 | [ EDX        | EBX   ] |   0  | EBX[0]  | FSGSBASE Instructions
;     |      |                        |   1  | EBX[1]  | IA32_TSC_ADJUST (0x3B)
;     |      |                        |  15  | EBX[15] | Intel RDT-A (CLOS Cache)
;     |      |                        |  58  | EDX[26] | SPEC_CTRL (Spectre IBRS)
;     |      |                        |  61  | EDX[29] | IA32_ARCH_CAPABILITIES
; ==============================================================================

apply_cpu_speed_laws:
    cli

    mov eax, 1
    cpuid
    mov r8d, edx                    ; R8[31:0]  = Leaf 1 EDX
    shl rcx, 32
    or  r8, rcx                     ; R8[63:32] = Leaf 1 ECX
    mov r9d, eax                    ; R9[31:0]  = Leaf 1 EAX
    shl rbx, 32
    or  r9, rbx                     ; R9[63:32] = Leaf 1 EBX

    mov eax, 6
    cpuid
    mov r10d, eax                   ; R10[31:0]  = Leaf 6 EAX
    shl rcx, 32
    or  r10, rcx                    ; R10[63:32] = Leaf 6 ECX

    mov eax, 7
    xor ecx, ecx                    ; Subleaf 0
    cpuid
    mov r11d, ebx                   ; R11[31:0]  = Leaf 7 EBX
    shl rdx, 32
    or  r11, rdx                    ; R11[63:32] = Leaf 7 EDX


; -----------------------------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
;     SILICON CLOCK, TURBO & ZERO-SLEEP LATENCY
;     Purpose: Eliminates hardware clock throttling, deep C-state wake delays,
;              and power-saving frequency drops at the silicon PCU level.
; ------------------------------------------------------------------------------

    ; 1.1 IA32_CLOCK_MODULATION (0x19A) -> Force 100% Silicon Clock Duty-Cycle
    ;     * Checked:    R8 Bit 22 (Leaf 1 EDX[22] ACPI ClockMod supported)
    ;     * Bit 4:      On-Demand Clock Modulation Enable (0 = Disabled / Full Speed)
    ;     * Bits [3:1]: Duty Cycle Ratio (000b = No throttling)
    ;     * Bits [63:5]: Reserved (Must be 0)
    bt  r8, 22
    jnc .no_clk_mod
    mov ecx, IA32_CLOCK_MODULATION
    xor eax, eax                    ; Clear Bit 4 -> Disable throttling (100% clock)
    xor edx, edx
    wrmsr
.no_clk_mod:

    ; 1.2 MSR_PKG_CST_CONFIG_CONTROL (0xE2) -> Lock Package to C0/C1 (Zero Wake Latency)
    ;     * Checked:    R8 Bit 63 == 0 (Bare-metal only; virtual CPUs #GP on 0xE2)
    ;     * Bits [3:0]: Package C-State Limit (0000b = C0/C1 only, blocks C3/C6/C7)
    ;     * Bit 15:     CFG Lock (1 = Locked by BIOS -> WRMSR causes #GP)
    bt  r8, 63
    jc  .no_pkg_cst
    mov ecx, MSR_PKG_CST_CONFIG_CONTROL
    rdmsr
    bt  eax, 15                     ; Verify BIOS has not locked C-State config
    jc  .no_pkg_cst
    and al, 0xF0                    ; Clear [3:0] -> Prevent deep core power-gating
    wrmsr
.no_pkg_cst:

    ; 1.3 IA32_ENERGY_PERF_BIAS (0x1B0) -> Maximum Performance Hint to PCU
    ;     * Checked:    R10 Bit 35 (Leaf 6 ECX[3] EPB supported)
    ;     * Bits [3:0]: Policy Hint (0 = Max Performance, 6 = Balanced, 15 = Power Save)
    ;     * Bits [63:4]: Reserved (Must be 0)
    bt  r10, 35
    jnc .no_epb
    mov ecx, IA32_ENERGY_PERF_BIAS
    xor eax, eax                    ; Policy 0x0 = Maximum frequency/voltage priority
    xor edx, edx
    wrmsr
.no_epb:

    ; 1.4 IA32_PM_ENABLE (0x770) & IA32_HWP_REQUEST (0x774) -> Lock Max Silicon Turbo
    ;     * Checked:    R10D Bit 7 (Leaf 6 EAX[7] HWP supported)
    ;     * 0x770 Bit 0: Enable HWP autonomous silicon P-state engine (Write-Once)
    ;     * 0x771 [7:0]:  Highest_Performance (Max single-core turbo ratio)
    ;     * 0x771 [15:8]: Guaranteed_Performance (Sustained all-core base/turbo)
    ;     * 0x774 [7:0]:   Minimum_Performance (Floor = Highest -> Never downclocks)
    ;     * 0x774 [15:8]:  Maximum_Performance (Ceiling = Highest)
    ;     * 0x774 [23:16]: Desired_Performance (Explicit target = Highest)
    ;     * 0x774 [31:24]: EPP / Energy-Performance Preference (0x00 = Max Turbo)
    ;     * 0x774 [63:32]: Activity Window & Package Control (0 = Per-core control)
    bt  r10d, 7
    jnc .no_hwp
    mov ecx, IA32_PM_ENABLE
    mov eax, 1                      ; Bit 0 = Activate HWP engine
    xor edx, edx
    wrmsr

    mov ecx, IA32_HWP_CAPABILITIES
    rdmsr                           ; AL = Highest_Perf, AH = Guaranteed_Perf
    movzx r14d, al                  ; Isolate Highest_Perf ratio
    mov eax, r14d
    shl eax, 8
    or  eax, r14d                   ; Pack [15:8] Max = Highest
    shl eax, 8
    or  eax, r14d                   ; Pack [23:16] Desired = Highest, [7:0] Min = Highest, [31:24] EPP = 0x00
    xor edx, edx                    ; Clear upper 32 bits (Per-core control, auto window)
    mov ecx, IA32_HWP_REQUEST
    wrmsr
.no_hwp:


; -----------------------------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
;     MEMORY & CACHE ACCELERATION (PAT, MTRR, FAST-STRINGS)
;     Purpose: Configures hardware page-level and physical-range caching rules
;              to maximize L1/L2/L3 cache hits and 64-byte cache-line transfers.
; ------------------------------------------------------------------------------

    ; 2.1 IA32_PAT (0x277) -> Page Attribute Table Memory Type Matrix
    ;     * Hardware Encoding (3-bit type per 8-bit slot; upper 5 bits Reserved = 0):
    ;         0x00 = UC  (Uncacheable - Strict ordering for MMIO / APIC / PCIe)
    ;         0x01 = WC  (Write-Combining - Burst writes for Framebuffer / DMA)
    ;         0x04 = WT  (Write-Through - Writes go to cache and RAM simultaneously)
    ;         0x05 = WP  (Write-Protected - Reads cached, writes invalidate cache)
    ;         0x06 = WB  (Write-Back - Fastest; reads/writes served from L1/L2/L3)
    ;         0x07 = UC- (Uncached Minus - UC unless overridden by MTRR to WC)
    ;     * Slot Mapping (Indexed by PTE bits: [PAT | PCD | PWT]):
    ;         EAX [7:0]   PAT0 (000b) = 0x06 (WB)   | EDX [7:0]   PAT4 (100b) = 0x06 (WB)
    ;         EAX [15:8]  PAT1 (001b) = 0x04 (WT)   | EDX [15:8]  PAT5 (101b) = 0x04 (WT)
    ;         EAX [23:16] PAT2 (010b) = 0x07 (UC-)  | EDX [23:16] PAT6 (110b) = 0x07 (UC-)
    ;         EAX [31:24] PAT3 (011b) = 0x00 (UC)   | EDX [31:24] PAT7 (111b) = 0x00 (UC)
    mov ecx, MSR_IA32_PAT
    mov eax, 0x00070406
    mov edx, eax                    ; Mirror PAT0..3 into PAT4..7 in 1 instruction
    wrmsr

    ; 2.2 IA32_MTRR_DEF_TYPE (0x2FF) -> Physical Address Range Cacheability Default
    ;     * Bits [2:0]: Default Memory Type (0x06 = Write-Back for all unmapped RAM)
    ;     * Bits [7:3]: Reserved (Must be 0)
    ;     * Bit 10:     Fixed-Range MTRRs Enable (Preserved via RMW for legacy 0x0..0xFFFFF)
    ;     * Bit 11:     MTRR Global Enable (1 = Active; 0 = Forces entire RAM to UC!)
    ;     * Bits [63:12]: Reserved (Must be 0)
    mov ecx, MSR_IA32_MTRR_DEF_TYPE
    rdmsr
    mov al, MTRR_DEF_WB_CLEAN & 0xFF        ; Set Default Type [2:0] = 0x06 (WB), clear [7:3]
    and ah, 0xF0                            ; Clear upper nibble [11:8], preserve Bit 10 (Fixed MTRR)
    or  ah, (MTRR_DEF_WB_CLEAN >> 8)        ; Set Bit 11 (Global MTRR Enable = 1)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 2.3 IA32_MISC_ENABLE (0x1A0) -> Fast-Strings & All 4 L1/L2 Prefetchers
    ;     Note: Prefetcher flags are active-low Disable bits (0 = ENABLED).
    ;
    ; REG | BIT(S) | NAME                     | ACTION | HARDWARE EFFECT
    ; ----+--------+--------------------------+--------+------------------------
    ; EAX |   0    | Fast-Strings Enable      |   1    | 64B ERMSB cache-line ops
    ;     |   9    | HW Prefetcher Disable    |   0    | Unlock L2 Streamer
    ;     |  19    | Adj Cacheline Disable    |   0    | Unlock 128B Pair Fetch
    ;     | Others | Turbo / EIST / XD-Bit    |  RMW   | Preserved intact
    ; ----+--------+--------------------------+--------+------------------------
    ; EDX |   5    | DCU Streamer Disable     |   0    | Unlock L1 Data Streamer
    ;     |   7    | DCU IP Prefetch Disable  |   0    | Unlock L1 IP Predictor
    ; --------------------------------------------------------------------------
    mov ecx, MSR_IA32_MISC_ENABLE
    rdmsr
    bts eax, 0                                  ; Enable 64B Fast-Strings (ERMSB)
    btr eax, 9                                  ; Enable L2 Hardware Prefetcher
    bt  r8, 63                                  ; Bare-Metal check (QEMU may #GP on Bit 19 & EDX)
    jc  .write_misc
    btr eax, 19                                 ; Enable 128B Adjacent Cache-Line Prefetch
    and edx, MISC_EDX_PREFETCH_ENABLE_MASK      ; Enable L1 DCU Streamer (EDX[5]) & IP (EDX[7])
.write_misc:
    wrmsr


; -----------------------------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
;     CLEAN 64-BIT BASES & CYCLE-EXACT TSC
;     Purpose: Purges firmware/BIOS residual pointers from Host segment MSRs and
;              eliminates artificial TSC clock skews for deterministic timing.
; ------------------------------------------------------------------------------

    ; 3.1 Zero Host FS_BASE (0xC0000100), GS_BASE (0xC0000101), KERNEL_GS_BASE (0xC0000102)
    ;     & IA32_TSC_ADJUST (0x3B)
    ;     * FS/GS/KERNEL_GS [63:0]: Canonical 64-bit base addresses (0x0 = clean Ring -1 state)
    ;     * IA32_TSC_ADJUST [63:0]: Signed 64-bit hardware offset added to RDTSC/RDTSCP
    ;       (Checked via R11D Bit 1 = Leaf 7 EBX[1]; 0 = raw unmodified silicon cycle counter)
    xor eax, eax
    xor edx, edx
    mov ecx, MSR_IA32_FS_BASE
    wrmsr
    mov ecx, MSR_IA32_GS_BASE
    wrmsr
    mov ecx, MSR_IA32_KERNEL_GS_BASE
    wrmsr

    bt  r11d, 1                     ; Verify IA32_TSC_ADJUST (0x3B) hardware support
    jnc .no_tsc_adj
    mov ecx, IA32_TSC_ADJUST
    wrmsr                           ; Clear BIOS TSC offset (EAX:EDX already 0)
.no_tsc_adj:

    ; 3.2 IA32_TSC_AUX (0xC0000103) -> Logical Processor Signature for RDTSCP
    ;     * Checked:    Extended CPUID 0x80000001 EDX Bit 27 (RDTSCP supported)
    ;     * Bits [31:0]: Auxiliary signature loaded into ECX upon RDTSCP (0 = Core #0)
    ;     * Bits [63:32]: Reserved (Must be 0)
    mov eax, 0x80000001
    cpuid
    bt  edx, 27                     ; Bit 27 = RDTSCP instruction supported
    jnc .no_tsc_aux
    mov ecx, MSR_IA32_TSC_AUX
    xor eax, eax                    ; Core Signature = 0
    xor edx, edx
    wrmsr
.no_tsc_aux:


; -----------------------------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
;     INTEL RDT / CACHE ALLOCATION (DYNAMIC WAY-MASK, ZERO-#GP)
;     Purpose: Hardware-enforces physical L2/L3 cache way isolation via Class of
;              Service (CLOS) to block Guest cache-flooding and Prime+Probe attacks.
; ------------------------------------------------------------------------------
    ; * Checked: R11D Bit 15 (Leaf 7 EBX[15] RDT-A Resource Director Technology)
    ; * Leaf 0x10, Subleaf 0 EBX: Resource capability bitmask
    ;     - Bit 1: L3 Cache Allocation Technology (CAT) supported
    ;     - Bit 2: L2 Cache Allocation Technology (CAT) supported
    bt  r11d, 15
    jnc .no_rdt

    mov eax, 0x10
    xor ecx, ecx
    cpuid
    mov r14d, ebx                   ; Cache RDT resource support flags

    ; 4.1 L3 Cache Allocation (CPUID Leaf 0x10, Subleaf 1)
    ;     * Subleaf 1 EAX[4:0]: Capacity Bitmask (CBM) Length - 1 (e.g. 19 -> 20 L3 ways)
    ;     * Dynamic Mask Formula: (1 << (EAX[4:0] + 1)) - 1 -> Exact silicon mask (Zero-#GP)
    ;     * IA32_L3_QOS_MASK_0 (0xC90): CLOS 0 (Host)  -> 100% L3 Ways unlocked
    ;     * IA32_L3_QOS_MASK_1 (0xC91): CLOS 1 (Guest) -> 0x03 (Locked to 2 L3 Ways only)
    bt  r14d, 1
    jnc .check_l2_cat
    mov eax, 0x10
    mov ecx, 1
    cpuid
    and eax, 0x1F                   ; Isolate CBM Length - 1
    inc eax                         ; Exact count of physical L3 cache ways
    mov ecx, eax
    mov r15d, 1
    shl r15, cl
    dec r15                         ; Build exact bitmask of all valid L3 ways

    mov ecx, IA32_L3_QOS_MASK_0
    mov eax, r15d                   ; CLOS 0 (Host): Full L3 cache access
    xor edx, edx
    wrmsr

    mov ecx, IA32_L3_QOS_MASK_1
    mov eax, 0x03                   ; CLOS 1 (Guest): Restricted to Ways 0 & 1 (Anti-Side-Channel)
    wrmsr

.check_l2_cat:
    ; 4.2 L2 Cache Allocation (CPUID Leaf 0x10, Subleaf 2)
    ;     * Subleaf 2 EAX[4:0]: L2 Capacity Bitmask (CBM) Length - 1
    ;     * IA32_L2_QOS_MASK_0 (0xD10): CLOS 0 (Host)  -> 100% L2 Ways unlocked
    ;     * IA32_L2_QOS_MASK_1 (0xD11): CLOS 1 (Guest) -> 0x03 (Locked to 2 L2 Ways only)
    bt  r14d, 2
    jnc .bind_clos0
    mov eax, 0x10
    mov ecx, 2
    cpuid
    and eax, 0x1F
    inc eax                         ; Exact count of physical L2 cache ways
    mov ecx, eax
    mov r15d, 1
    shl r15, cl
    dec r15                         ; Build exact bitmask of all valid L2 ways

    mov ecx, IA32_L2_QOS_MASK_0
    mov eax, r15d                   ; CLOS 0 (Host): Full L2 cache access
    xor edx, edx
    wrmsr

    mov ecx, IA32_L2_QOS_MASK_1
    mov eax, 0x03                   ; CLOS 1 (Guest): Restricted to Ways 0 & 1
    wrmsr

.bind_clos0:
    ; 4.3 IA32_PQR_ASSOC (0xC8F) -> Bind Active Logical Core to CLOS 0
    ;     * Bits [9:0]:   RMID (Resource Monitoring ID = 0)
    ;     * Bits [31:10]: Reserved (Must be 0)
    ;     * Bits [63:32] (EDX): CLOS (Class of Service = 0 -> Host Full Cache)
    mov ecx, MSR_IA32_PQR_ASSOC
    xor eax, eax                    ; RMID = 0
    xor edx, edx                    ; CLOS = 0
    wrmsr
.no_rdt:


; -----------------------------------------------------------------------------------------------------


; ------------------------------------------------------------------------------
;     THERMAL INTERRUPT SILENCING & MSR-SPEED X2APIC CONTROLLER
;     Purpose: Eliminates software thermal IRQ stalls and switches the Local
;              APIC from slow uncacheable MMIO (xAPIC) to direct MSRs (x2APIC).
;     Note:    IA32_TSC_ADJUST (0x3B) already zeroed in Section [3.1].
; ------------------------------------------------------------------------------

    ; 5.1 IA32_THERM_INTERRUPT (0x19B) -> Silence Software Thermal Threshold IRQs
    ;     * Checked:    R8D Bit 22 (Leaf 1 EDX[22] ACPI / Thermal Monitor supported)
    ;     * Bit 0:      High-Temp Interrupt Enable (0 = Masked)
    ;     * Bit 1:      Low-Temp Interrupt Enable (0 = Masked)
    ;     * Bit 2:      PROCHOT# Interrupt Enable (0 = Masked; hardware PROCHOT# safety stays active)
    ;     * Bit 4:      Critical Temp Interrupt Enable (0 = Masked)
    ;     * Bit 15:     Threshold #1 Interrupt Enable (0 = Masked)
    ;     * Bit 23:     Threshold #2 Interrupt Enable (0 = Masked)
    ;     * Bit 24:     Power Limit Notification Enable (0 = Masked)
    bt  r8d, 22
    jnc .no_therm_irq
    mov ecx, IA32_THERM_INTERRUPT
    xor eax, eax                    ; Clear all thermal IRQ masks -> Zero IRQ latency overhead
    xor edx, edx
    wrmsr
.no_therm_irq:

    ; 5.2 IA32_APIC_BASE (0x1B) -> Transition Local APIC to Register-Speed x2APIC Mode
    ;     * Checked:    R8 Bit 53 (Leaf 1 ECX[21] x2APIC hardware supported)
    ;     * Bit 8:      BSP Flag (1 = Bootstrap Processor, Read-Only; preserved via RMW)
    ;     * Bit 10:     EXTD (1 = Enable x2APIC MSR interface 0x800..0x83F; disables 0xFEE00000 MMIO)
    ;     * Bit 11:     EN (1 = APIC Global Enable; must already be 1 before setting Bit 10)
    ;     * Bits [35:12]: APIC Base Physical Page Frame (Preserved via RMW)
    bt  r8, 53
    jnc .no_x2apic
    mov ecx, IA32_APIC_BASE
    rdmsr
    or  eax, APIC_BASE_X2APIC_ENABLE        ; Set Bit 11 (Global EN) | Bit 10 (x2APIC EXTD)
    wrmsr

    ; 5.3 IA32_X2APIC_SIVR (0x80F) -> Spurious Interrupt Vector Register
    ;     * Bits [7:0]: Spurious Vector (0xFF = Highest-priority vector, bits [3:0] hardwired 1s)
    ;     * Bit 8:      APIC Software Enable/Disable (1 = Enable Local APIC unit)
    ;     * Bit 9:      Focus Processor Checking (0 = Enabled)
    ;     * Bit 12:     EOI-Broadcast Suppression (0 = Standard EOI broadcast to I/O APIC)
    mov ecx, IA32_X2APIC_SIVR
    mov eax, (X2APIC_SIVR_ENABLE_BIT | 0xFF)
    xor edx, edx
    wrmsr

    ; 5.4 IA32_X2APIC_LVT_LINT0 (0x835) -> Mask Legacy 8259 PIC Pass-Through Pin
    ;     * Bits [7:0]:   Interrupt Vector (0x00 when masked)
    ;     * Bits [10:8]:  Delivery Mode (000b = Fixed)
    ;     * Bit 16:       Mask Bit (1 = Masked; blocks legacy external 8259 PIC ExtINT signals)
    mov ecx, IA32_X2APIC_LVT_LINT0
    mov eax, X2APIC_LVT_MASKED_BIT          ; Bit 16 = 1 (Masked)
    xor edx, edx
    wrmsr

    ; 5.5 IA32_X2APIC_TPR (0x808) -> Task Priority Register (Zero Interrupt Masking)
    ;     * Bits [3:0]: Task Priority Sub-Class (0 = Accept all sub-classes)
    ;     * Bits [7:4]: Task Priority Class (0 = Accept all interrupt vectors 0x10..0xFF)
    mov ecx, IA32_X2APIC_TPR
    xor eax, eax
    xor edx, edx
    wrmsr

    ; 5.6 IA32_X2APIC_ESR (0x828) -> Clear APIC Error Status Register
    ;     * Write Semantics: Any write to 0x828 arms/clears internal APIC error latches
    ;       (Bit 0: Send Checksum, Bit 1: Receive Checksum, Bit 2: Send Accept, Bit 3: Recv Accept,
    ;        Bit 5: Send Illegal Vector, Bit 6: Recv Illegal Vector, Bit 7: Illegal Reg Address)
    ;     * Note: Must write 0 to EDX:EAX; non-zero write causes #GP(0) in x2APIC mode
    mov ecx, IA32_X2APIC_ESR
    wrmsr                                   ; EAX:EDX already 0 from step 5.5
.no_x2apic:


; -----------------------------------------------------------------------------------------------------


; ==============================================================================
;     C1E FREQUENCY LOCK, UNTHROTTLED IPC & MPERF/APERF BASELINE
;     Prevents idle voltage/clock drops (C1E), clears speculative execution
;     barriers for peak IPC, and zeroes hardware frequency ratio counters.
;
; MSR / REG            | ADDR  | BIT(S) | ACTION | HARDWARE EFFECT
; ---------------------+-------+--------+--------+------------------------------
; MSR_POWER_CTL        | 0x1FC |   1    |   0    | Disable C1E auto-downclock
; IA32_SPEC_CTRL       | 0x048 |  2:0   |   0    | Clear IBRS/STIBP/SSBD (Max IPC)
; IA32_MPERF           | 0x0E7 |  63:0  |   0    | Reset Max-Freq ref counter
; IA32_APERF           | 0x0E8 |  63:0  |   0    | Reset Actual-Freq cycle counter
; ==============================================================================

    ; 6.1 MSR_POWER_CTL (0x1FC) -> Disable C1E Auto-Downclocking (Bare-Metal Only)
    bt  r8, 63                      ; Skip if Hypervisor Present (R8[63] == 1)
    jc  .no_power_ctl
    mov ecx, MSR_POWER_CTL
    rdmsr
    btr eax, 1                      ; Clear Bit 1 (C1E Enable = 0) -> Lock peak V/F
    wrmsr
.no_power_ctl:

    ; 6.2 IA32_SPEC_CTRL (0x048) -> Unthrottle Speculative Pipeline (Max IPC)
    bt  r11, 58                     ; Check Leaf 7 EDX[26] (SPEC_CTRL supported)
    jnc .no_spec_ctrl
    mov ecx, IA32_SPEC_CTRL
    xor eax, eax                    ; Bit 0 (IBRS)=0, Bit 1 (STIBP)=0, Bit 2 (SSBD)=0
    xor edx, edx
    wrmsr
.no_spec_ctrl:

    ; 6.3 IA32_MPERF (0x0E7) & IA32_APERF (0x0E8) -> Zero Frequency Ratio Counters
    bt  r10d, 0                     ; Check Leaf 6 EAX[0] (APERF/MPERF feedback)
    jnc .no_aperf_mperf
    xor eax, eax                    ; Zero 64-bit baseline (Effective Freq = TSC * APERF/MPERF)
    xor edx, edx
    mov ecx, IA32_MPERF
    wrmsr
    mov ecx, IA32_APERF
    wrmsr
.no_aperf_mperf:


; -----------------------------------------------------------------------------------------------------


; ==============================================================================
;     SILENCE BACKGROUND PMU COUNTERS & BRANCH TRACE PIPELINE (MAXIMUM SPEED)
;     Purpose: Eliminates background hardware event counting (PMU) and branch
;              recording (LBR/BTS) to prevent PMI interrupts and cache pollution.
;
; MSR / REG             | ADDR  | BIT(S) | ACTION | HARDWARE EFFECT
; ----------------------+-------+--------+--------+-----------------------------
; IA32_PERF_GLOBAL_CTRL | 0x38F |  63:0  |   0    | Stop all PMC/Fixed counters
; IA32_DEBUGCTL         | 0x1D9 |  63:0  |   0    | Disable LBR, BTS, TR, BTF
; ==============================================================================

; ------------------------------------------------------------------------------
;   EXECUTION BLOCK (FLAT, ZERO-GP, BAREMETAL SAFE)
; ------------------------------------------------------------------------------
    ; 8.1 IA32_DEBUGCTL (0x1D9) -> Zero Branch Trace / LBR Pipeline Overhead
    mov ecx, MSR_IA32_DEBUGCTL
    xor eax, eax                    ; Clear LBR (Bit 0), BTF (Bit 1), TR (Bit 6), BTS (Bit 7)
    xor edx, edx
    wrmsr

    ; 8.2 IA32_PERF_GLOBAL_CTRL (0x38F) -> Silence PMU Counters (Checked via CPUID 0x0A)
    mov eax, 0x0A                   ; Query Architectural Performance Monitoring Leaf
    cpuid
    test al, al                     ; AL = PMU Version ID (0 = No PMU / Virtualized)
    jz  .no_pmu
    mov ecx, MSR_IA32_PERF_GLOBAL_CTRL
    xor eax, eax                    ; Disable General PMCs (EAX[31:0] = 0)
    xor edx, edx                    ; Disable Fixed Counters (EDX[31:0] = 0)
    wrmsr
.no_pmu:

;                            The Structure of Vectors (YMM, ZMM, XMM, TMM)
; -----------------------------------------------------------------------------------------------------
; ==============================================================================
;        EXTREME VECTOR & PIPELINE ACCELERATION (CR4 & XCR0 EQU)
; ==============================================================================

; CR4 Performance Acceleration Bits:
CR4_PGE                         EQU (1 << 7)    ; Bit 7:  Page Global Enable (Keep Hypervisor TLB Cached!)
CR4_OSFXSR                      EQU (1 << 9)    ; Bit 9:  Enable SSE / 128-Bit XMM Fast Instructions
CR4_OSXMMEXCPT                  EQU (1 << 10)   ; Bit 10: Unmasked SIMD Floating-Point Exceptions
CR4_FSGSBASE                    EQU (1 << 16)   ; Bit 16: Enable RDFSBASE/WRFSBASE (Zero-MSR Segment Speed)
CR4_PCIDE                       EQU (1 << 17)   ; Bit 17: Process-Context Identifiers (Zero-Flush TLB Switch)
CR4_OSXSAVE                     EQU (1 << 18)   ; Bit 18: Enable XSAVE / XSETBV Extended Vector States

; XCR0 (Extended Control Register 0 - Controlled via XSETBV with ECX = 0):
XCR0_X87                        EQU (1 << 0)    ; Bit 0: x87 FPU State (Mandatory 1)
XCR0_SSE                        EQU (1 << 1)    ; Bit 1: 128-Bit SSE (XMM0-XMM15)
XCR0_AVX                        EQU (1 << 2)    ; Bit 2: 256-Bit AVX / AVX2 (YMM0-YMM15)
XCR0_AVX512_OPMASK              EQU (1 << 5)    ; Bit 5: AVX-512 Opmask Registers (K0-K7)
XCR0_AVX512_ZMM_HI256           EQU (1 << 6)    ; Bit 6: AVX-512 Upper 256-Bit ZMM0-ZMM15
XCR0_AVX512_HI16_ZMM            EQU (1 << 7)    ; Bit 7: AVX-512 Upper 16 Registers (ZMM16-ZMM31)

XCR0_AVX2_FULL_MASK             EQU (XCR0_X87 | XCR0_SSE | XCR0_AVX) ; 0x07 (256-Bit Vectors)
XCR0_AVX512_FULL_MASK           EQU (XCR0_AVX2_FULL_MASK | XCR0_AVX512_OPMASK | XCR0_AVX512_ZMM_HI256 | XCR0_AVX512_HI16_ZMM) ; 0xE7 (512-Bit Vectors!)
; ==============================================================================

; ==============================================================================
; [7] EXTREME VECTOR & PIPELINE ACCELERATION (CR0, CR4 & XCR0)
;     Unlocks 256-bit YMM / 512-bit ZMM vector units, zero-MSR FS/GS base ops,
;     and global/PCID TLB pinning without pipeline flushes.
;
; REG  | BIT(S) | NAME           | HARDWARE EFFECT
; -----+--------+----------------+----------------------------------------------
; CR0  |   1    | MP             | Monitor Coprocessor = 1 (Required for SIMD)
;      |  3:2   | TS / EM        | Task Switched = 0, Emulation = 0 (No #NM/#UD)
; -----+--------+----------------+----------------------------------------------
; CR4  |   7    | PGE            | Page Global Enable (Pin Ring -1 TLB entries)
;      |  10:9  | OSXMMEXCPT/FX  | Enable 128-bit XMM & native SIMD exceptions
;      |   16   | FSGSBASE       | Enable RDFSBASE/WRFSBASE (Zero-MSR speed)
;      |   17   | PCIDE          | Process-Context ID (Requires CR3[11:0] == 0)
;      |   18   | OSXSAVE        | Unlock XGETBV/XSETBV & AVX/AVX-512 states
; -----+--------+----------------+----------------------------------------------
; XCR0 |  1:0   | SSE | X87      | Mandatory base FPU + 128-bit XMM state (0x03)
;      |   2    | AVX            | 256-bit YMM0-YMM15 vector state (0x07)
;      |  7:5   | AVX-512        | Opmask K0-K7 + ZMM0-ZMM31 (0xE7 = 512-bit)
; ==============================================================================

    ; 7.1 Prepare CR0: Clear EM (Bit 2) & TS (Bit 3), Set MP (Bit 1)
    mov rax, cr0
    and al, 0xF3                    ; Clear Bit 2 (EM) & Bit 3 (TS) in 1 byte op
    or  al, 0x02                    ; Set Bit 1 (MP = 1)
    mov cr0, rax

    ; 7.2 Build CR4 Acceleration Mask (PGE | OSFXSR | OSXMMEXCPT)
    mov rax, cr4
    or  rax, (CR4_PGE | CR4_OSFXSR | CR4_OSXMMEXCPT)

    bt  r11d, 0                     ; Leaf 7 EBX[0] = FSGSBASE supported?
    jnc .no_fsgsbase
    or  rax, CR4_FSGSBASE           ; Bit 16 = Fast user/supervisor FS/GS access
.no_fsgsbase:

    bt  r8, 49                      ; Leaf 1 ECX[17] = PCID supported?
    jnc .no_pcide
    mov rcx, cr3
    test cx, 0x0FFF                 ; Mandatory hardware check: CR3[11:0] MUST be 0
    jnz .no_pcide
    or  rax, CR4_PCIDE              ; Bit 17 = Zero-flush TLB context tagging
.no_pcide:

    bt  r8, 58                      ; Leaf 1 ECX[26] = XSAVE / XSETBV supported?
    jnc .commit_cr4
    or  rax, CR4_OSXSAVE            ; Bit 18 = Unlock XSETBV & extended vectors
    mov cr4, rax

    ; 7.3 Query Silicon XCR0 Mask (CPUID 0x0D.0) & Enable AVX / AVX-512
    mov eax, 0x0D
    xor ecx, ecx
    cpuid                           ; EAX = Hardware-supported XCR0 bitmask
    and eax, XCR0_AVX512_FULL_MASK  ; Intersect requested (0xE7) with silicon mask
    or  eax, (XCR0_X87 | XCR0_SSE)  ; Guarantee mandatory x87 (Bit 0) + SSE (Bit 1)
    xor ecx, ecx                    ; ECX = 0 selects XCR0
    xor edx, edx                    ; Upper 32 bits = 0
    xsetbv                          ; Commit active vector width to hardware
    jmp .done_vectors

.commit_cr4:
    mov cr4, rax
.done_vectors:

    ; Note on Remaining EQU Constants in Groups 1E/1F:
    ;   - IA32_TSC_DEADLINE (0x6E0): Armed dynamically later when scheduling cycle-exact timer IRQs.
    ;   - MSR_RAPL_POWER_UNIT (0x606): Read-Only hardware telemetry (never written).
    ;   - MSR_PKG_POWER_LIMIT (0x610): Left untouched to avoid #GP if BIOS locked Bit 63.
    ;   - IA32_RTIT_CTL (0x570): Left disabled (0) & trapped (1) inside MEM_MSR_BITMAP_BASE (0xD000).


    
; ==============================================================================
;        ESSENTIAL X2APIC INTERRUPT & TIMER MSRs (32-BIT PM & ACCESS MAP)
; =; ==============================================================================
;        ESSENTIAL X2APIC INTERRUPT & TIMER MSRs (32-BIT PM & ACCESS MAP)
; ==============================================================================
; Legend:
;   [32-Bit PM: YES] = Works natively in 32-Bit Protected Mode (Ring 0) & 64-Bit
;   [R/O] = Read-Only (WRMSR causes #GP)
;   [R/W] = Read / Write
;   [W/O] = Write-Only (RDMSR causes #GP)
; ==============================================================================

; 1. Core x2APIC Control, Priority & End-of-Interrupt (Zero-MMIO Fast Path):
IA32_X2APIC_APICID                      EQU 0x00000802 ; [32-Bit PM: YES] [R/O] x2APIC ID Register
IA32_X2APIC_TPR                         EQU 0x00000808 ; [32-Bit PM: YES] [R/W] Task Priority Register (0 = Accept All IRQs)
IA32_X2APIC_EOI                         EQU 0x0000080B ; [32-Bit PM: YES] [W/O] End of Interrupt Register (Write 0 to Ack IRQ)
IA32_X2APIC_SIVR                        EQU 0x0000080F ; [32-Bit PM: YES] [R/W] Spurious Interrupt Vector Register (Bit 8 = Enable)
IA32_X2APIC_ESR                         EQU 0x00000828 ; [32-Bit PM: YES] [R/W] Error Status Register (Write 0 to Clear Errors)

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



; 2. Inter-Processor & Self-Interrupt Injection (Ultra-Fast):
IA32_X2APIC_ICR                         EQU 0x00000830 ; [32-Bit PM: YES] [R/W] Interrupt Command Register (64-Bit EDX:EAX)
IA32_X2APIC_SELF_IPI                    EQU 0x0000083F ; [32-Bit PM: YES] [W/O] Self-IPI Register (Single-WRMSR Self Interrupt)

; 3. Local Vector Table (LVT) & High-Speed Silicon Timer:
IA32_X2APIC_LVT_TIMER                   EQU 0x00000832 ; [32-Bit PM: YES] [R/W] LVT Timer Interrupt Register (Vector & Mode)
IA32_X2APIC_LVT_LINT0                   EQU 0x00000835 ; [32-Bit PM: YES] [R/W] LVT LINT0 Register (Bit 16 = Mask Legacy PIC)
IA32_X2APIC_LVT_LINT1                   EQU 0x00000836 ; [32-Bit PM: YES] [R/W] LVT LINT1 Register (NMI Configuration)
IA32_X2APIC_LVT_ERROR                   EQU 0x00000837 ; [32-Bit PM: YES] [R/W] LVT Error Register
IA32_X2APIC_INIT_COUNT                  EQU 0x00000838 ; [32-Bit PM: YES] [R/W] Initial Count Register (Timer Reload Value)
IA32_X2APIC_CUR_COUNT                   EQU 0x00000839 ; [32-Bit PM: YES] [R/O] Current Count Register
IA32_X2APIC_DIV_CONF                    EQU 0x0000083E ; [32-Bit PM: YES] [R/W] Divide Configuration Register (0x0B = Divide by 1)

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

; Essential x2APIC Bitmasks:
X2APIC_SIVR_ENABLE_BIT                  EQU (1 << 8)   ; Enable Local APIC Software Bit
X2APIC_LVT_MASKED_BIT                   EQU (1 << 16)  ; Mask Interrupt Entry
X2APIC_TIMER_TSC_DEADLINE_MODE          EQU (2 << 17)  ; Timer Mode 10b = Cycle-Exact TSC-Deadline
X2APIC_DIV_BY_1                         EQU 0x0000000B ; Maximum Timer Clock Resolution (No Division)

IA32_TSC_DEADLINE                       EQU 0x000006E0 ; [32-Bit PM: YES] [R/W] Cycle-Exact TSC Timer Target (EDX:EAX)
X2APIC_SIVR_EOI_SUPPRESS_BIT            EQU (1 << 12)  ; Suppress external I/O APIC EOI broadcast
; ==============================================================================

; ==============================================================================
; [10] X2APIC FULL INTERRUPT & HIGH-RESOLUTION TIMER LOCKDOWN (FLAT, ZERO-GP)
;      Purpose: Switches APIC to MSR mode, suppresses external EOI broadcasts,
;               masks all background LVTs, and arms cycle-exact TSC-Deadline
;               (or 1:1 unthrottled APIC timer fallback).
;
; MSR / REG               | ADDR  | VALUE / ACTION
; ------------------------+-------+---------------------------------------------
; IA32_X2APIC_VERSION     | 0x803 | Read once -> Check EOI-Suppress & Max LVT
; IA32_X2APIC_SIVR        | 0x80F | Bit 8 (Enable) | Bit 12 (EOI Suppress) | 0xFF
; IA32_X2APIC_TPR         | 0x808 | 0x00000000 (Accept all IRQ priority classes)
; IA32_X2APIC_ESR         | 0x828 | 0x00000000 (Clear boot-time APIC error flags)
; IA32_X2APIC_LVT_*       | 82F-37| Bit 16 = 1 (Mask Thermal, PMI, LINT0/1, Err)
; IA32_X2APIC_LVT_TIMER   | 0x832 | TSC-Deadline (10b) OR One-Shot (00b) Vec 0x20
; IA32_TSC_DEADLINE       | 0x6E0 | Target 64-bit TSC cycle (Arms TSC-Deadline)
; IA32_X2APIC_DIV_CONF    | 0x83E | 0x0B (Divide-by-1: Max 1:1 timer clock res)
; IA32_X2APIC_INIT_COUNT  | 0x838 | Reload tick count (Arms 1:1 legacy timer)
; ==============================================================================

    ; --------------------------------------------------------------------------
    ; 10.1 Hardware Feature Verification (R8 Bit 53 = CPUID Leaf 1.0 ECX[21])
    ;      Checks if the physical silicon supports MSR-based x2APIC architecture.
    ;      If running on a legacy CPU without x2APIC, safely bypasses this block.
    ; --------------------------------------------------------------------------
    bt  r8, 53
    jnc .skip_x2apic_full

    ; --------------------------------------------------------------------------
    ; 10.2 Activate x2APIC Mode in IA32_APIC_BASE (MSR 0x0000001B)
    ;      * Bit 11 (0x800) = Global APIC Enable (Turns ON the Local APIC unit)
    ;      * Bit 10 (0x400) = EXTD Mode Enable   (Switches from MMIO to x2APIC MSRs)
    ;      Once WRMSR executes, 0xFEE00000 MMIO is disabled and MSRs 0x800-0x83F unlock.
    ; --------------------------------------------------------------------------
    mov ecx, IA32_APIC_BASE                 ; MSR 0x0000001B
    rdmsr
    or  eax, APIC_BASE_X2APIC_ENABLE        ; Set Bit 11 (EN) | Bit 10 (EXTD) -> 0x0C00
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.3 Initialize Spurious Interrupt Vector (0x80F) & Suppress Bus Broadcasts
    ;      * Reads IA32_X2APIC_VERSION (0x803) to inspect hardware capabilities:
    ;        - Bits [23:16] = Max LVT Entry index supported by this CPU
    ;        - Bit 24       = EOI-Broadcast Suppression support flag
    ;      * Writes IA32_X2APIC_SIVR (0x80F):
    ;        - Bits [7:0] = 0xFF (Spurious Interrupt IDT Vector)
    ;        - Bit 8      = 1    (Software Enable APIC Unit)
    ;        - Bit 12     = 1    (Suppress external EOI broadcast on system bus)
    ; --------------------------------------------------------------------------
    mov ecx, IA32_X2APIC_VERSION            ; MSR 0x00000803 (Read-Only Capability MSR)
    rdmsr
    mov r15d, eax                           ; Cache Version MSR in R15D for LVT bounds check
    mov eax, (X2APIC_SIVR_ENABLE_BIT | 0xFF); Bit 8 (Enable) | Vector 0xFF
    bt  r15d, 24                            ; Does silicon support EOI-Broadcast Suppression?
    jnc .write_sivr
    bts eax, 12                             ; Bit 12 = Prevent EOI bus traffic leakage
.write_sivr:
    xor edx, edx                            ; Clear upper 32 bits ONCE for all x2APIC WRMSRs
    mov ecx, IA32_X2APIC_SIVR               ; MSR 0x0000080F
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.4 Clear Task Priority (0x808) & Error Status Register (0x828)
    ;      * TPR = 0: Ensures zero artificial interrupt priority throttling.
    ;      * ESR = 0: Clears any stale APIC bus/checksum error flags from BIOS boot.
    ; --------------------------------------------------------------------------
    xor eax, eax
    mov ecx, IA32_X2APIC_TPR                ; MSR 0x00000808 (Task Priority Register)
    wrmsr
    mov ecx, IA32_X2APIC_ESR                ; MSR 0x00000828 (Error Status Register)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.5 Mask All Noisy Hardware Local Vector Table (LVT) Interrupts (Bit 16 = 1)
    ;      * Prevents thermal sensors, performance counters, or legacy LINT pins
    ;        from interrupting Ring -1 crypto routines or creating timing side-channels.
    ;      * Bit 16 (0x00010000) = Interrupt Masked (Hardware silenced).
    ; --------------------------------------------------------------------------
    mov eax, X2APIC_LVT_MASKED_BIT          ; 0x00010000 (Bit 16 = Masked)
    mov ecx, IA32_X2APIC_LVT_THERMAL        ; MSR 0x00000833 (Thermal Sensor IRQ -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_PMI            ; MSR 0x00000834 (Performance Monitor IRQ -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT0          ; MSR 0x00000835 (Legacy PIC LINT0 Pin -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT1          ; MSR 0x00000836 (Legacy NMI LINT1 Pin -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_ERROR          ; MSR 0x00000837 (Internal APIC Error IRQ -> Masked)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.6 Safe Bounds-Checked Masking of CMCI Vector (MSR 0x0000082F)
    ;      * Corrected Machine Check Interrupt (CMCI) only exists if Max LVT >= 6.
    ;      * Checking R15D[23:16] >= 6 prevents a #GP(0) fault on CPUs/emulators
    ;        (like Bochs) that implement fewer than 7 LVT entries.
    ; --------------------------------------------------------------------------
    shr r15d, 16                            ; Extract Max LVT Entry count from bits [23:16]
    cmp r15b, 6                             ; Is LVT index 6 (CMCI @ 0x82F) implemented?
    jb  .config_apic_timer                  ; Skip 0x82F safely if Max LVT < 6 (Avoids #GP!)
    mov ecx, IA32_X2APIC_LVT_CMCI           ; MSR 0x0000082F (EAX still = 0x00010000 Masked)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.7 Cycle-Exact Silicon Timer Arming (TSC-Deadline Primary / Div-by-1 Fallback)
    ;      * Arms a hardware preemptive timer on IDT Vector 0x20 (Unmasked, Bit 16=0)
    ;        so the Hypervisor regains deterministic control every 1,000,000 cycles.
    ; --------------------------------------------------------------------------
.config_apic_timer:
    bt  r8, 56                              ; Check R8 Bit 56 (CPUID 1.0 ECX[24] = TSC-Deadline)
    jnc .legacy_div1_timer                  ; Fallback to 1:1 countdown timer if unsupported

    ; --- FAST PATH A: Hardware TSC-Deadline Mode (Zero drift, exact cycle target) ---
    mov eax, (X2APIC_TIMER_TSC_DEADLINE_MODE | 0x20) ; Mode = 10b (TSC-Deadline) | IDT Vector 0x20
    mov ecx, IA32_X2APIC_LVT_TIMER          ; MSR 0x00000832
    wrmsr

    rdtsc                                   ; Read current 64-bit CPU Time-Stamp Counter (EDX:EAX)
    add eax, 1000000                        ; Schedule exact hardware interrupt +1,000,000 cycles ahead
    adc edx, 0                              ; Propagate 32-bit carry into upper 32 bits (EDX)
    mov ecx, IA32_TSC_DEADLINE              ; MSR 0x000006E0 (Writing non-zero arms timer immediately)
    wrmsr
    jmp .skip_x2apic_full

    ; --- FAST PATH B: Unthrottled 1:1 Legacy APIC Countdown Timer (Fallback) ---
.legacy_div1_timer:
    mov eax, X2APIC_DIV_BY_1                ; 0x0B = Divide by 1 (Full bus clock speed, zero prescaler)
    mov ecx, IA32_X2APIC_DIV_CONF           ; MSR 0x0000083E
    wrmsr

    mov eax, 0x20                           ; One-Shot Mode (00b) | Unmasked (Bit 16=0) | Vector 0x20
    mov ecx, IA32_X2APIC_LVT_TIMER          ; MSR 0x00000832
    wrmsr

    mov eax, 1000000                        ; Load initial 32-bit countdown value (starts immediately)
    mov ecx, IA32_X2APIC_INIT_COUNT         ; MSR 0x00000838
    wrmsr

.skip_x2apic_full:


;-------------------------------------------------------------------------------------------------------------------------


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

;-------------------------------------------------------------------------------------------------------------------------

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

;-------------------------------------------------------------------------------------------------------------------------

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
;-------------------------------------------------------------------------------------------------------------------------
; Note: we starting now the VMCS Im trying to organize everything so you all can read it more easily every time you see
; a lot of underscords it is for spliting them so it is going to be more easily to read and I did the files splits so it 
; will be easier for you.





































;-------------------------------------------------------------------------------------------------------------------------
;                   VMXON & VMCS Regions (Hypervisor Core Control Structures)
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

; --- CR0 Security & VMX Hardening Bits ---
CR0_PE_BIT                                      EQU (1 << 0)   ; Bit 0:  Protection Enable
CR0_MP_BIT                                      EQU (1 << 1)   ; Bit 1:  Monitor Coprocessor
CR0_NE_BIT                                      EQU (1 << 5)   ; Bit 5:  Numeric Error (Mandatory for VMXON)
CR0_WP_BIT                                      EQU (1 << 16)  ; Bit 16: Write Protect (Blocks Ring 0 Write to Read-Only Pages)
CR0_PG_BIT                                      EQU (1 << 31)  ; Bit 31: Paging Enable
CR0_EM_BIT                                      EQU (1 << 2)   ; Bit 2: Emulation (0 = Hardware FPU present, required for VMX and SSE)
CR0_NW_BIT                                      EQU (1 << 29)  ; Bit 29: Not Write-Through (0 = Write-Back caching enabled)
CR0_CD_BIT                                      EQU (1 << 30)  ; Bit 30: Cache Disable (0 = Processor caches enabled)



; --- CR4 Security & VMX Hardening Bits ---
CR4_PAE_BIT                                     EQU (1 << 5)   ; Bit 5:  Physical Address Extension (Mandatory for 64-Bit)
CR4_PGE_BIT                                     EQU (1 << 7)   ; Bit 7:  Page Global Enable (TLB Performance)
CR4_OSFXSR_BIT                                  EQU (1 << 9)   ; Bit 9:  OS Support for FXSAVE/FXRSTOR (SSE/XMM)
CR4_OSXMMEXCPT_BIT                              EQU (1 << 10)  ; Bit 10: OS Support for Unmasked SIMD Exceptions
CR4_VMXE_BIT                                    EQU (1 << 13)  ; Bit 13: VMX Enable Bit (Mandatory for VMXON)
CR4_SMEP_BIT                                    EQU (1 << 20)  ; Bit 20: Supervisor Mode Execution Prevention (Blocks Ring 0 Exec of User Pages)
CR4_SMAP_BIT                                    EQU (1 << 21)  ; Bit 21: Supervisor Mode Access Prevention (Blocks Ring 0 Read/Write of User Pages)
CR4_CET_BIT                                     EQU (1 << 23)  ; Bit 23: Control-Flow Enforcement Technology Enable
CR4_FRED_BIT                                    EQU (1 << 32)  ; Bit 32: Flexible Return and Event Delivery Enable


;Only if you want you can use them I dont use them but Im keeping them here whether you need them
; --- VMX Fixed Control Register Constraints MSRs ---
MSR_IA32_VMX_CR0_FIXED0                         EQU 0x00000486 ; Bits Allowed to be 0 in CR0 (Must be 1 if set here)
MSR_IA32_VMX_CR0_FIXED1                         EQU 0x00000487 ; Bits Allowed to be 1 in CR0 (Must be 0 if clear here)
MSR_IA32_VMX_CR4_FIXED0                         EQU 0x00000488 ; Bits Allowed to be 0 in CR4 (Must be 1 if set here)
MSR_IA32_VMX_CR4_FIXED1                         EQU 0x00000489 ; Bits Allowed to be 1 in CR4 (Must be 0 if clear here)

;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field & Lower 32 bits MSR
; rbx = The bits into the Field
; rcx = counter & MSRS field
; rdx = data & upper 32 bits MSR
;-------------------------------------------------------------------------------------------------------------------------
; 0. Hardware VMX Activation (CR4.VMXE -> VMXON -> VMCLEAR -> VMPTRLD)
;   Note: Assumes R11 = 4KB-Aligned VMXON Region (Revision ID stamped)
;    Assumes R12 = 4KB-Aligned Guest VMCS Region (Revision ID stamped)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:

Start_VMX_Activation:

  mov rax, cr0
  mov rcx, (CR0_PE_BIT | CR0_MP_BIT | CR0_NE_BIT | CR0_WP_BIT | CR0_PG_BIT)
  or  rax, rcx                                     ; Use 64-bit register since bit 31 (PG) overflows signed 32-bit immediate
  mov rcx, ~(CR0_EM_BIT | CR0_CD_BIT | CR0_NW_BIT)
  and rax, rcx                                     ; Ensure FPU emulation and cache disable bits are clear
  mov rbx, rax                                     ; Save desired CR0 value in RBX

  mov ecx, 0x00000486                              ; MSR_IA32_VMX_CR0_FIXED0
  rdmsr
  shl rdx, 32
  or  rax, rdx
  or  rbx, rax                                     ; Set bits required to be 1 by VMX

  mov ecx, 0x00000487                              ; MSR_IA32_VMX_CR0_FIXED1
  rdmsr
  shl rdx, 32
  or  rax, rdx
  and rbx, rax                                     ; Clear bits required to be 0 by VMX
  mov cr0, rbx

  ; 2. Configure CR4 (Enable VMX, SMEP, SMAP, CET - Masked by Hardware Capabilities)
  mov rax, cr4
  or  rax, (CR4_PAE_BIT | CR4_PGE_BIT | CR4_OSFXSR_BIT | CR4_OSXMMEXCPT_BIT | \
            CR4_VMXE_BIT | CR4_SMEP_BIT | CR4_SMAP_BIT | CR4_CET_BIT)
  mov rbx, rax                                     ; Save desired CR4 value in RBX

  mov ecx, 0x00000488                              ; MSR_IA32_VMX_CR4_FIXED0
  rdmsr
  shl rdx, 32
  or  rax, rdx
  or  rbx, rax                                     ; Set bits required to be 1 by VMX

  mov ecx, 0x00000489                              ; MSR_IA32_VMX_CR4_FIXED1
  rdmsr
  shl rdx, 32
  or  rax, rdx
  and rbx, rax                                     ; Mask against supported hardware bits (prevents #GP on CET/SMAP)
  mov cr4, rbx


    ; 2. Zero-Out 4KB VMXON & VMCS Regions
    cld
    xor eax, eax
    mov rdi, VMXON_REGION_BASE_ADDRESS
    mov rcx, 512
    rep stosq

    mov rdi, VMCS_REGION_BASE_ADDRESS
    mov rcx, 512
    rep stosq

    ; 3. Ensure IA32_FEATURE_CONTROL is Enabled & Locked (Skip WRMSR only if already locked to avoid #GP)
    mov ecx, MSR_IA32_FEATURE_CONTROL
    rdmsr
    test eax, FEATURE_CONTROL_LOCK_BIT
    jnz .Read_Revision_ID                           ; Already locked by BIOS/QEMU -> Safe to proceed
    ; if you not going to do this you going to get #GP and Triple Fault unless the BIOS not write on it
    or  eax, (FEATURE_CONTROL_LOCK_BIT | FEATURE_CONTROL_VMXON_OUTSIDE_SMX)
    wrmsr                                           ; Not locked yet -> Enable VMXON and lock MSR

    ; 4. Read Revision ID & Stamp Regions (R11 & R12)
    .Read_Revision_ID:
    mov ecx, MSR_IA32_VMX_BASIC
    rdmsr
    and eax, VMX_BASIC_REVISION_MASK

    mov r11, VMXON_REGION_BASE_ADDRESS
    mov [r11 + VMX_REGION_REVISION_ID_OFFSET], eax

    mov r12, VMCS_REGION_BASE_ADDRESS
    mov [r12 + VMX_REGION_REVISION_ID_OFFSET], eax

    ; 5. Execute VMXON -> VMCLEAR -> VMPTRLD (Zero Stack Usage)
    mov qword [abs 0x7FF0], VMXON_REGION_BASE_ADDRESS
    vmxon qword [abs 0x7FF0]

    mov qword [abs 0x7FF8], VMCS_REGION_BASE_ADDRESS
    vmclear qword [abs 0x7FF8]
    vmptrld qword [abs 0x7FF8]
    ;abs = absloute 


;                                             Host Mode
;-------------------------------------------------------------------------------------------------------------------------






; ==============================================================================
; HOST-STATE AREA VMCS FIELD ENCODINGS (Hostmode-Intel.asm)
; Ordered Strictly by Field Width: 16-Bit -> 32-Bit -> 64-Bit -> Natural-Width
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; 1.                    16-Bit Host-State Fields (Segment Selectors)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_ES_SELECTOR                           EQU 0x00000C00 ; Host ES Selector
VMCS_HOST_CS_SELECTOR                           EQU 0x00000C02 ; Host CS Selector
VMCS_HOST_SS_SELECTOR                           EQU 0x00000C04 ; Host SS Selector
VMCS_HOST_DS_SELECTOR                           EQU 0x00000C06 ; Host DS Selector
VMCS_HOST_FS_SELECTOR                           EQU 0x00000C08 ; Host FS Selector
VMCS_HOST_GS_SELECTOR                           EQU 0x00000C0A ; Host GS Selector
VMCS_HOST_TR_SELECTOR                           EQU 0x00000C0C ; Host TR Selector

;-------------------------------------------------------------------------------------------------------------------------
; 2.                        32-Bit Host-State Fields (SYSENTER CS)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_SYSENTER_CS                           EQU 0x00004C00 ; Host IA32_SYSENTER_CS

;-------------------------------------------------------------------------------------------------------------------------
; 3.                        64-Bit Host-State Fields (Control MSRs)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_PAT                                   EQU 0x00002C00 ; Host IA32_PAT (Page Attribute Table)
VMCS_HOST_EFER                                  EQU 0x00002C02 ; Host IA32_EFER (Extended Feature Enable)
VMCS_HOST_IA32_PERF_GLOBAL_CTRL                 EQU 0x00002C04 ; Host IA32_PERF_GLOBAL_CTRL
VMCS_HOST_IA32_PKRS                             EQU 0x00002C06 ; Host IA32_PKRS (Supervisor Protection Keys)

;-------------------------------------------------------------------------------------------------------------------------
; 4.                Natural-Width Host-State Fields (Control Registers, Bases, RSP & RIP)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_HOST_CR0                                   EQU 0x00006C00 ; Host CR0
VMCS_HOST_CR3                                   EQU 0x00006C02 ; Host CR3 (Hypervisor PML4 Page Table)
VMCS_HOST_CR4                                   EQU 0x00006C04 ; Host CR4
VMCS_HOST_FS_BASE                               EQU 0x00006C06 ; Host FS Base Address
VMCS_HOST_GS_BASE                               EQU 0x00006C08 ; Host GS Base Address
VMCS_HOST_TR_BASE                               EQU 0x00006C0A ; Host TR (Task Register) Base Address
VMCS_HOST_GDTR_BASE                             EQU 0x00006C0C ; Host GDTR Base Address
VMCS_HOST_IDTR_BASE                             EQU 0x00006C0E ; Host IDTR Base Address
VMCS_HOST_SYSENTER_ESP                          EQU 0x00006C10 ; Host IA32_SYSENTER_ESP
VMCS_HOST_SYSENTER_EIP                          EQU 0x00006C12 ; Host IA32_SYSENTER_EIP
VMCS_HOST_RSP                                   EQU 0x00006C14 ; Host RSP (Hypervisor Stack Top)
VMCS_HOST_RIP                                   EQU 0x00006C16 ; Host RIP (Entry Point of Handler-Intel.asm)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for the Host Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter / MSR Index
; rdx = data (High 32-bits from RDMSR)
;-------------------------------------------------------------------------------------------------------------------------
setup_host_state:
    ; ==========================================================================
    ; 1. 16-Bit Host-State Fields
    ; ==========================================================================
    mov rax, VMCS_HOST_ES_SELECTOR
    mov bx, es
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CS_SELECTOR
    mov bx, cs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_SS_SELECTOR
    mov bx, ss
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_DS_SELECTOR
    mov bx, ds
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_FS_SELECTOR
    mov bx, fs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_GS_SELECTOR
    mov bx, gs
    and rbx, 0xFFF8
    vmwrite rax, rbx

    mov rax, VMCS_HOST_TR_SELECTOR
    mov rbx, 0x0018                                 ; 64-Bit TSS Selector (GDT Entry 3)
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 32-Bit Host-State Fields
    ; ==========================================================================
    mov ecx, 0x00000174                             ; MSR_IA32_SYSENTER_CS
    rdmsr
    mov rax, VMCS_HOST_SYSENTER_CS
    mov ebx, eax
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit Host-State Fields
    ; ==========================================================================
    mov ecx, 0x00000277                             ; MSR_IA32_PAT
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_PAT
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000080                             ; MSR_IA32_EFER
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_EFER
    mov rbx, rdx
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width Host-State Fields
    ; ==========================================================================
    mov rax, VMCS_HOST_CR0
    mov rbx, cr0
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CR3
    mov rbx, cr3
    vmwrite rax, rbx

    mov rax, VMCS_HOST_CR4
    mov rbx, cr4
    vmwrite rax, rbx

    mov ecx, 0xC0000100                             ; MSR_IA32_FS_BASE
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_FS_BASE
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000101                             ; MSR_IA32_GS_BASE
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_HOST_GS_BASE
    mov rbx, rdx
    vmwrite rax, rbx

    ;                      it is going to get delete after I finish the first test and see everything working 
    ;-------------------------------------------------------------------------------------------------------------------------

    mov rax, VMCS_HOST_TR_BASE
    mov rbx, 0x0000B100                             ; TSS_BASE_ADDRESS (From Memory Map)
    vmwrite rax, rbx

    ; Read GDTR Base using Memory Map pointer (Zero-Stack)
    sgdt [abs GDTR_POINTER_ADDRESS]                  ; Stores 10-byte GDTR at 0x00024200
    mov rdx, [abs GDTR_POINTER_ADDRESS + 2]          ; Load 64-bit GDT Base Address
    mov eax, VMCS_HOST_GDTR_BASE                     ; 0x00006C0C
    vmwrite rax, rdx

    ; Read IDTR Base using Memory Map pointer (Zero-Stack)
    sidt [abs IDTR_POINTER_ADDRESS]                  ; Stores 10-byte IDTR at 0x00024210
    mov rdx, [abs IDTR_POINTER_ADDRESS + 2]          ; Load 64-bit IDT Base Address
    mov eax, VMCS_HOST_IDTR_BASE                     ; 0x00006C0E
    vmwrite rax, rdx

    ;-------------------------------------------------------------------------------------------------------------------------

     mov rax, VMCS_HOST_SYSENTER_ESP
    xor ebx, ebx
    vmwrite rax, rbx

    mov rax, VMCS_HOST_SYSENTER_EIP
    xor ebx, ebx
    vmwrite rax, rbx

    ; VMCS_HOST_RSP (0x6C14) -> Keep 0 for Zero-Stack architecture (or point to top of MEM_HOST_LOW_SCRATCH_BASE + 0x28000)
    mov rax, VMCS_HOST_RSP
    xor ebx, ebx
    vmwrite rax, rbx

    ; VMCS_HOST_RIP (0x6C16) -> MUST point to the VM-Exit Handler entry point!
    mov rax, VMCS_HOST_RIP
    lea rbx, [abs Handler_Hypervisor]
    vmwrite rax, rbx

    ; VMCS_HOST_RIP (0x6C16) -> Point to Handler-Intel.asm Entry Address on file Handler-Intel.asm






;                                           Guest Mode       
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; GUEST-STATE AREA VMCS FIELD ENCODINGS (Guestmode-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit Guest-State Fields (Selectors & Interrupt Status)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_SELECTOR                          EQU 0x00000800 ; Guest ES Selector
VMCS_GUEST_CS_SELECTOR                          EQU 0x00000802 ; Guest CS Selector
VMCS_GUEST_SS_SELECTOR                          EQU 0x00000804 ; Guest SS Selector
VMCS_GUEST_DS_SELECTOR                          EQU 0x00000806 ; Guest DS Selector
VMCS_GUEST_FS_SELECTOR                          EQU 0x00000808 ; Guest FS Selector
VMCS_GUEST_GS_SELECTOR                          EQU 0x0000080A ; Guest GS Selector
VMCS_GUEST_LDTR_SELECTOR                        EQU 0x0000080C ; Guest LDTR Selector
VMCS_GUEST_TR_SELECTOR                          EQU 0x0000080E ; Guest TR Selector
VMCS_GUEST_INTERRUPT_STATUS                     EQU 0x00000810 ; Guest Interrupt Status (RVI / SVI)

; ------------------------------------------------------------------------------
; 2. 32-Bit Guest-State Fields (Limits, Access Rights & Activity State)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_LIMIT                             EQU 0x00004800 ; Guest ES Segment Limit
VMCS_GUEST_CS_LIMIT                             EQU 0x00004802 ; Guest CS Segment Limit
VMCS_GUEST_SS_LIMIT                             EQU 0x00004804 ; Guest SS Segment Limit
VMCS_GUEST_DS_LIMIT                             EQU 0x00004806 ; Guest DS Segment Limit
VMCS_GUEST_FS_LIMIT                             EQU 0x00004808 ; Guest FS Segment Limit
VMCS_GUEST_GS_LIMIT                             EQU 0x0000480A ; Guest GS Segment Limit
VMCS_GUEST_LDTR_LIMIT                           EQU 0x0000480C ; Guest LDTR Segment Limit
VMCS_GUEST_TR_LIMIT                             EQU 0x0000480E ; Guest TR Segment Limit
VMCS_GUEST_GDTR_LIMIT                           EQU 0x00004810 ; Guest GDTR Limit
VMCS_GUEST_IDTR_LIMIT                           EQU 0x00004812 ; Guest IDTR Limit
VMCS_GUEST_ES_ACCESS_RIGHTS                     EQU 0x00004814 ; Guest ES Access Rights
VMCS_GUEST_CS_ACCESS_RIGHTS                     EQU 0x00004816 ; Guest CS Access Rights
VMCS_GUEST_SS_ACCESS_RIGHTS                     EQU 0x00004818 ; Guest SS Access Rights
VMCS_GUEST_DS_ACCESS_RIGHTS                     EQU 0x0000481A ; Guest DS Access Rights
VMCS_GUEST_FS_ACCESS_RIGHTS                     EQU 0x0000481C ; Guest FS Access Rights
VMCS_GUEST_GS_ACCESS_RIGHTS                     EQU 0x0000481E ; Guest GS Access Rights
VMCS_GUEST_LDTR_ACCESS_RIGHTS                   EQU 0x00004820 ; Guest LDTR Access Rights
VMCS_GUEST_TR_ACCESS_RIGHTS                     EQU 0x00004822 ; Guest TR Access Rights
VMCS_GUEST_INTERRUPTIBILITY_STATE               EQU 0x00004824 ; Guest Interruptibility State
VMCS_GUEST_ACTIVITY_STATE                       EQU 0x00004826 ; Guest Activity State (0 = Active)
VMCS_GUEST_SMBASE                               EQU 0x00004828 ; Guest SMBASE
VMCS_GUEST_SYSENTER_CS                          EQU 0x0000482A ; Guest IA32_SYSENTER_CS
VMCS_GUEST_VMX_PREEMPTION_TIMER_VALUE           EQU 0x0000482E ; Guest VMX-Preemption Timer Value

; ------------------------------------------------------------------------------
; 3. 64-Bit Guest-State Fields (Link Pointer, MSRs & PDPTEs)
; ------------------------------------------------------------------------------
VMCS_GUEST_VMCS_LINK_POINTER                    EQU 0x00002800 ; VMCS Link Pointer (Set to 0xFFFFFFFFFFFFFFFF)
VMCS_GUEST_DEBUGCTL                             EQU 0x00002802 ; Guest IA32_DEBUGCTL
VMCS_GUEST_PAT                                  EQU 0x00002804 ; Guest IA32_PAT
VMCS_GUEST_EFER                                 EQU 0x00002806 ; Guest IA32_EFER
VMCS_GUEST_PERF_GLOBAL_CTRL                     EQU 0x00002808 ; Guest IA32_PERF_GLOBAL_CTRL
VMCS_GUEST_PDPTE0                               EQU 0x0000280A ; Guest PDPTE0 (For PAE Paging)
VMCS_GUEST_PDPTE1                               EQU 0x0000280C ; Guest PDPTE1
VMCS_GUEST_PDPTE2                               EQU 0x0000280E ; Guest PDPTE2
VMCS_GUEST_PDPTE3                               EQU 0x00002810 ; Guest PDPTE3
VMCS_GUEST_IA32_BNDCFGS                         EQU 0x00002812 ; Guest IA32_BNDCFGS
VMCS_GUEST_IA32_RTIT_CTL                        EQU 0x00002814 ; Guest IA32_RTIT_CTL
VMCS_GUEST_IA32_LBR_CTL                         EQU 0x00002816 ; Guest IA32_LBR_CTL
VMCS_GUEST_IA32_PKRS                            EQU 0x00002818 ; Guest IA32_PKRS (Supervisor Protection Keys)

; ------------------------------------------------------------------------------
; 4. Natural-Width Guest-State Fields (Control Registers, Bases, RSP, RIP, RFLAGS)
; ------------------------------------------------------------------------------
VMCS_GUEST_CR0                                  EQU 0x00006800 ; Guest CR0
VMCS_GUEST_CR3                                  EQU 0x00006802 ; Guest CR3 (Guest Page Tables)
VMCS_GUEST_CR4                                  EQU 0x00006804 ; Guest CR4
VMCS_GUEST_ES_BASE                              EQU 0x00006806 ; Guest ES Base Address
VMCS_GUEST_CS_BASE                              EQU 0x00006808 ; Guest CS Base Address
VMCS_GUEST_SS_BASE                              EQU 0x0000680A ; Guest SS Base Address
VMCS_GUEST_DS_BASE                              EQU 0x0000680C ; Guest DS Base Address
VMCS_GUEST_FS_BASE                              EQU 0x0000680E ; Guest FS Base Address
VMCS_GUEST_GS_BASE                              EQU 0x00006810 ; Guest GS Base Address
VMCS_GUEST_LDTR_BASE                            EQU 0x00006812 ; Guest LDTR Base Address
VMCS_GUEST_TR_BASE                              EQU 0x00006814 ; Guest TR Base Address
VMCS_GUEST_GDTR_BASE                            EQU 0x00006816 ; Guest GDTR Base Address
VMCS_GUEST_IDTR_BASE                            EQU 0x00006818 ; Guest IDTR Base Address
VMCS_GUEST_DR7                                  EQU 0x0000681A ; Guest DR7
VMCS_GUEST_RSP                                  EQU 0x0000681C ; Guest RSP
VMCS_GUEST_RIP                                  EQU 0x0000681E ; Guest RIP
VMCS_GUEST_RFLAGS                               EQU 0x00006820 ; Guest RFLAGS (Bit 1 must be 1)
VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS             EQU 0x00006822 ; Guest Pending Debug Exceptions
VMCS_GUEST_SYSENTER_ESP                         EQU 0x00006824 ; Guest IA32_SYSENTER_ESP
VMCS_GUEST_SYSENTER_EIP                         EQU 0x00006826 ; Guest IA32_SYSENTER_EIP

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for the Guest Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Value / Bitmask
; rcx = MSR Index
; rdx = MSR High 32-Bits
;-------------------------------------------------------------------------------------------------------------------------
setup_guest_state:
    ; ==========================================================================
    ; 1. 16-Bit Guest-State Fields (Selectors & Interrupt Status)
    ; ==========================================================================
    mov rax, VMCS_GUEST_CS_SELECTOR
    mov rbx, 0x0008                                 ; 64-Bit Guest Code Selector
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_DS_SELECTOR
    mov rbx, 0x0010                                 ; 64-Bit Guest Data Selector
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_ES_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_SELECTOR
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_SELECTOR
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_LDTR_SELECTOR
    vmwrite rax, rbx                                ; LDTR Unused (0)

    mov rax, VMCS_GUEST_TR_SELECTOR
    mov rbx, 0x0018                                 ; 64-Bit Guest TSS Selector (Must be non-zero)
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_INTERRUPT_STATUS
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 32-Bit Guest-State Fields (Limits, Access Rights & Activity State)
    ; ==========================================================================
    mov rbx, 0xFFFFFFFF                             ; Flat 4GB Limit (Ignored in 64-bit, required valid)
    mov rax, VMCS_GUEST_CS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_DS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ES_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_LIMIT
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_LIMIT
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_LDTR_LIMIT
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_TR_LIMIT
    mov rbx, 0x00000067                             ; Minimum 64-Bit TSS Limit (104 Bytes - 1)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_GDTR_LIMIT
    mov rbx, 0x0000003F
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_IDTR_LIMIT
    mov rbx, 0x00000FFF
    vmwrite rax, rbx

    ; --- Access Rights (Mandatory Valid Descriptors for VMLAUNCH) ---
    mov rax, VMCS_GUEST_CS_ACCESS_RIGHTS
    mov rbx, 0x0000A09B                             ; 64-Bit Code: Present, Ring 0, Exec/Read, L=1, D=0, G=1
    vmwrite rax, rbx

    mov rbx, 0x0000C093                             ; 64-Bit Data: Present, Ring 0, Read/Write, D/B=1, G=1
    mov rax, VMCS_GUEST_DS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ES_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_ACCESS_RIGHTS
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_ACCESS_RIGHTS
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_LDTR_ACCESS_RIGHTS
    mov rbx, 0x00010000                             ; Bit 16 = 1 (Unusable LDTR - Mandatory when unused)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_TR_ACCESS_RIGHTS
    mov rbx, 0x0000008B                             ; 64-Bit Busy TSS: Present, Ring 0, Type=11 (0xB)
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_INTERRUPTIBILITY_STATE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_ACTIVITY_STATE
    vmwrite rax, rbx                                ; 0 = Active State
    mov rax, VMCS_GUEST_SMBASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_CS
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit Guest-State Fields (Link Pointer & MSRs)
    ; ==========================================================================
    mov rax, VMCS_GUEST_VMCS_LINK_POINTER
    mov rbx, 0xFFFFFFFFFFFFFFFF                     ; Mandatory -1 when VMCS Shadowing is not linked
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_DEBUGCTL
    vmwrite rax, rbx

    mov ecx, 0x00000277                             ; Copy PAT from Host
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_GUEST_PAT
    mov rbx, rdx
    vmwrite rax, rbx

    mov ecx, 0xC0000080                             ; Copy EFER (LME + LMA) from Host for 64-Bit Guest
    rdmsr
    shl rdx, 32
    or  rdx, rax
    mov rax, VMCS_GUEST_EFER
    mov rbx, rdx
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width Guest-State Fields (Control Registers, Bases, RSP, RIP, RFLAGS)
    ; ==========================================================================
    mov rax, VMCS_GUEST_CR0
    mov rbx, cr0
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_CR3
    mov rbx, GPT_PML4_BASE_ADDRESS                  ; 0x00A00000 (Dedicated Guest Page Tables)
    vmwrite rax, rbx

   mov rax, VMCS_GUEST_CR4
    mov rbx, (CR4_PAE_BIT | CR4_PGE_BIT | CR4_OSFXSR_BIT | CR4_OSXMMEXCPT_BIT | CR4_VMXE_BIT)

    mov ecx, 0x00000488                              ; MSR_IA32_VMX_CR4_FIXED0
    rdmsr
    shl rdx, 32
    or  rax, rdx
    or  rbx, rax                                     ; Enforce mandatory 1-bits (VMXE bit 13 MUST be 1 in Guest CR4)

    mov ecx, 0x00000489                              ; MSR_IA32_VMX_CR4_FIXED1
    rdmsr
    shl rdx, 32
    or  rax, rdx
    and rbx, rax                                     ; Clear unsupported 0-bits

    mov eax, VMCS_GUEST_CR4
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_GUEST_ES_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_CS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_DS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_FS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GS_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_LDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_TR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_GDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_IDTR_BASE
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_ESP
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_SYSENTER_EIP
    vmwrite rax, rbx
    mov rax, VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_DR7
    mov rbx, 0x00000400                             ; Mandatory Architectural Default for DR7
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_RFLAGS
    mov rbx, 0x00000002                             ; Bit 1 MUST be 1, IF=0 (Interrupts disabled for 1st test)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_RSP
    mov rbx, (MEM_Mapping_Digital + 0x000FFFF0)     ; Dedicated Guest Stack inside Guest Physical RAM (20MB+)
    vmwrite rax, rbx

    mov rax, VMCS_GUEST_RIP
    mov rbx, Guest_Entry_Point                      ; Entry label of your Guest payload
    vmwrite rax, rbx








;                                            VM-ENTRY
;-------------------------------------------------------------------------------------------------------------------------


; ==============================================================================
; VM-ENTRY CONTROL FIELDS & BITMASKS (VM-Entry-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012 ; Primary VM-Entry Controls
VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT                EQU 0x00004014 ; Number of MSRs to Load on VM-Entry
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016 ; VM-Entry Interruption-Information Field
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018 ; VM-Entry Exception Error Code
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A ; VM-Entry Instruction Length

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR                 EQU 0x0000200A ; Physical Addr of VM-Entry MSR-Load Area

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSRs for VM-Entry Controls (Allowed-0 / Allowed-1)
; ------------------------------------------------------------------------------
MSR_IA32_VMX_BASIC                              EQU 0x00000480 ; Bit 55: Indicates if TRUE_ENTRY_CTLS is supported
MSR_IA32_VMX_ENTRY_CTLS                         EQU 0x00000484 ; Legacy VM-Entry Controls Capability MSR
MSR_IA32_VMX_TRUE_ENTRY_CTLS                    EQU 0x00000490 ; True VM-Entry Controls Capability MSR (Modern CPUs)

VMX_BASIC_TRUE_CTLS_BIT                         EQU (1 << 23)  ; Bit 23 of EDX (Bit 55 of MSR_IA32_VMX_BASIC)

; ==============================================================================
; VMCS_CTRL_VMENTRY_CONTROLS (0x00004012) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_DEBUG_CONTROLS                  EQU (1 << 2)   ; Bit 2  (0x00000004): Load DR7 & IA32_DEBUGCTL on VM-Entry
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_IA32E_MODE_GUEST                     EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Guest Enters in 64-Bit Long Mode (Mandatory!)
ENTRY_CTRL_ENTRY_TO_SMM                         EQU (1 << 10)  ; Bit 10 (0x00000400): Entry to SMM (Keep 0 for Normal Guest)
ENTRY_CTRL_DEACTIVATE_DUAL_MONITOR              EQU (1 << 11)  ; Bit 11 (0x00000800): Deactivate Dual-Monitor Treatment (Keep 0)
; Bit 12     - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL           EQU (1 << 13)  ; Bit 13 (0x00002000): Load Guest IA32_PERF_GLOBAL_CTRL on VM-Entry
ENTRY_CTRL_LOAD_IA32_PAT                        EQU (1 << 14)  ; Bit 14 (0x00004000): Load Guest IA32_PAT on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_EFER                       EQU (1 << 15)  ; Bit 15 (0x00008000): Load Guest IA32_EFER on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_BNDCFGS                    EQU (1 << 16)  ; Bit 16 (0x00010000): Load Guest IA32_BNDCFGS (Intel MPX - Deprecated, Keep 0)
ENTRY_CTRL_CONCEAL_VMX_FROM_PT                  EQU (1 << 17)  ; Bit 17 (0x00020000): Conceal VMX Non-Root from Intel Processor Trace (Stealth)
ENTRY_CTRL_LOAD_IA32_RTIT_CTL                   EQU (1 << 18)  ; Bit 18 (0x00040000): Load Guest IA32_RTIT_CTL on VM-Entry
; Bit 19     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_CET_STATE                       EQU (1 << 20)  ; Bit 20 (0x00100000): Load Guest CET State (SSP & S_CET) on VM-Entry
; Bit 21     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_PKRS                            EQU (1 << 22)  ; Bit 22 (0x00400000): Load Guest IA32_PKRS (Supervisor Keys) on VM-Entry
ENTRY_CTRL_LOAD_FRED                            EQU (1 << 23)  ; Bit 23 (0x00800000): Load Guest IA32_FRED MSRs on VM-Entry
; Bits 31:24 - Reserved                 : Must be 0

; --- Pre-Built Configuration Masks ---
ENTRY_CTRL_BASE_64BIT_MASK                      EQU (ENTRY_CTRL_LOAD_DEBUG_CONTROLS | ENTRY_CTRL_IA32E_MODE_GUEST | \
                                                     ENTRY_CTRL_LOAD_IA32_PAT | ENTRY_CTRL_LOAD_IA32_EFER | \
                                                     ENTRY_CTRL_CONCEAL_VMX_FROM_PT)
ENTRY_CTRL_FULL_HARDENED_MASK                   EQU (ENTRY_CTRL_BASE_64BIT_MASK | ENTRY_CTRL_LOAD_CET_STATE | \
                                                     ENTRY_CTRL_LOAD_PKRS | ENTRY_CTRL_LOAD_FRED)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Entry Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index
; rdx = MSR High 32-Bits (Allowed-1 Mask)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmentry_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Entry Control Fields
    ; ==========================================================================
    ; Adjust against Hardware TRUE_ENTRY_CTLS (Forces mandatory reserved 1-bits)
    mov rbx, ENTRY_CTRL_BASE_64BIT_MASK
    mov ecx, MSR_IA32_VMX_TRUE_ENTRY_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits

    mov rax, VMCS_CTRL_VMENTRY_CONTROLS
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR load entries active yet

    mov rax, VMCS_CTRL_VMENTRY_INTERRUPTION_INFO
    vmwrite rax, rbx                                ; Bit 31 = 0 (No pending event injection)

    mov rax, VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 64-Bit VM-Entry Control Fields
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR
    mov rbx, VMCS_ENTRY_MSR_LOAD_ADDR               ; 0x00038200 (Anchored to System Memory Map)
    vmwrite rax, rbx













;                                           VM-Exit
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; 3. VM-EXIT CONTROLS (Host Transition & MSR Save/Load) (VM-Exit-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_CONTROLS                       EQU 0x0000400C ; Primary VM-Exit Controls
VMCS_CTRL_VMEXIT_MSR_STORE_COUNT                EQU 0x0000400E ; Number of MSRs to Store on VM-Exit
VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT                 EQU 0x00004010 ; Number of MSRs to Load on VM-Exit

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_MSR_STORE_ADDR                 EQU 0x00002006 ; Physical Addr of VM-Exit MSR-Store Area
VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR                  EQU 0x00002008 ; Physical Addr of VM-Exit MSR-Load Area
VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS            EQU 0x00002044 ; Secondary VM-Exit Controls (64-Bit)

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSR for VM-Exit Controls
; ------------------------------------------------------------------------------
MSR_IA32_VMX_TRUE_EXIT_CTLS                     EQU 0x0000048F ; True VM-Exit Controls Capability MSR (Allowed-0 / Allowed-1)

; ==============================================================================
; VMCS_CTRL_VMEXIT_CONTROLS (0x0000400C) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_DEBUG_CONTROLS                   EQU (1 << 2)   ; Bit 2  (0x00000004): Save Guest DR7 & IA32_DEBUGCTL on VM-Exit
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_HOST_ADDR_SPACE_SIZE                  EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Host Enters in 64-Bit Long Mode (Mandatory!)
; Bits 11:10 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL            EQU (1 << 12)  ; Bit 12 (0x00001000): Load Host IA32_PERF_GLOBAL_CTRL on VM-Exit
; Bits 14:13 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_ACK_INTERRUPT_ON_EXIT                 EQU (1 << 15)  ; Bit 15 (0x00008000): Acknowledge External Interrupt on VM-Exit
; Bits 17:16 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_IA32_PAT                         EQU (1 << 18)  ; Bit 18 (0x00040000): Save Guest IA32_PAT on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_PAT                         EQU (1 << 19)  ; Bit 19 (0x00080000): Load Host IA32_PAT on VM-Exit (Active)
EXIT_CTRL_SAVE_IA32_EFER                        EQU (1 << 20)  ; Bit 20 (0x00100000): Save Guest IA32_EFER on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_EFER                        EQU (1 << 21)  ; Bit 21 (0x00200000): Load Host IA32_EFER on VM-Exit (Active)
EXIT_CTRL_SAVE_PREEMPTION_TIMER                 EQU (1 << 22)  ; Bit 22 (0x00400000): Save VMX-Preemption Timer Value on VM-Exit
EXIT_CTRL_CLEAR_IA32_BNDCFGS                    EQU (1 << 23)  ; Bit 23 (0x00800000): Clear IA32_BNDCFGS on VM-Exit
EXIT_CTRL_CONCEAL_VMX_FROM_PT                   EQU (1 << 24)  ; Bit 24 (0x01000000): Conceal VMX Non-Root from Intel Processor Trace
EXIT_CTRL_CLEAR_IA32_RTIT_CTL                   EQU (1 << 25)  ; Bit 25 (0x02000000): Clear IA32_RTIT_CTL on VM-Exit
; Bits 27:26 - Reserved                 : Must be 0
EXIT_CTRL_LOAD_CET_STATE                        EQU (1 << 28)  ; Bit 28 (0x10000000): Load Host CET State on VM-Exit
EXIT_CTRL_LOAD_PKRS                             EQU (1 << 29)  ; Bit 29 (0x20000000): Load Host IA32_PKRS on VM-Exit
; Bit 30     - Reserved                 : Must be 0
EXIT_CTRL_ACTIVATE_SECONDARY_CONTROLS           EQU (1 << 31)  ; Bit 31 (0x80000000): Activate 64-Bit Secondary VM-Exit Controls

; --- Pre-Built Configuration Masks ---
EXIT_CTRL_BASE_64BIT_MASK                       EQU (EXIT_CTRL_SAVE_DEBUG_CONTROLS | EXIT_CTRL_HOST_ADDR_SPACE_SIZE | \
                                                     EXIT_CTRL_ACK_INTERRUPT_ON_EXIT | EXIT_CTRL_SAVE_IA32_PAT | \
                                                     EXIT_CTRL_LOAD_IA32_PAT | EXIT_CTRL_SAVE_IA32_EFER | \
                                                     EXIT_CTRL_LOAD_IA32_EFER | EXIT_CTRL_CONCEAL_VMX_FROM_PT)
EXIT_CTRL_FULL_HARDENED_MASK                    EQU (EXIT_CTRL_BASE_64BIT_MASK | EXIT_CTRL_LOAD_CET_STATE | \
                                                     EXIT_CTRL_LOAD_PKRS | EXIT_CTRL_ACTIVATE_SECONDARY_CONTROLS)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Exit Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index (0x48F)
; rdx = MSR Allowed-1 Bits (High 32-Bits)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmexit_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Exit Control Fields
    ; ==========================================================================
    mov rbx, EXIT_CTRL_BASE_64BIT_MASK              ; 64-Bit Host + Debug/PAT/EFER + Ack Intr + Stealth
    mov ecx, MSR_IA32_VMX_TRUE_EXIT_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits
    mov r8d, ebx                                    ; Save final Exit Controls to verify bit 31

    mov rax, VMCS_CTRL_VMEXIT_CONTROLS
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR store entries active yet

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR load entries active yet

    ; ==========================================================================
    ; 2. 64-Bit VM-Exit Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_ADDR
    mov rbx, VMCS_EXIT_MSR_STORE_ADDR               ; 0x00038000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR
    mov rbx, VMCS_EXIT_MSR_LOAD_ADDR                ; 0x00038100
    vmwrite rax, rbx

    ; Only write Secondary VM-Exit Controls (0x2044) if bit 31 was permitted by hardware/Bochs
    bt r8d, 31
    jnc .skip_secondary_exit
    xor ebx, ebx
    mov rax, VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS
    vmwrite rax, rbx
.skip_secondary_exit:







;                                               VM-Execution
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; VM-EXECUTION CONTROL FIELDS & BITMASKS (VM-Execution-Controls.asm)
; Ordered Strictly by Field Width: 16-Bit -> 32-Bit -> 64-Bit -> Natural-Width
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VPID                                  EQU 0x00000000 ; Virtual-Processor Identifier (VPID)
VMCS_CTRL_POSTED_INTR_NV                        EQU 0x00000002 ; Posted-Interrupt Notification Vector

; ------------------------------------------------------------------------------
; 2. 32-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_PIN_BASED_VM_EXEC                     EQU 0x00004000 ; Pin-Based VM-Execution Controls
VMCS_CTRL_PROC_BASED_VM_EXEC                    EQU 0x00004002 ; Primary Processor-Based VM-Execution Controls
VMCS_CTRL_EXCEPTION_BITMAP                      EQU 0x00004004 ; Exception Bitmap (Bits 0..31 -> #DE..#VE)
VMCS_CTRL_PF_ERROR_CODE_MASK                    EQU 0x00004006 ; Page-Fault Error-Code Mask
VMCS_CTRL_PF_ERROR_CODE_MATCH                   EQU 0x00004008 ; Page-Fault Error-Code Match
VMCS_CTRL_CR3_TARGET_COUNT                      EQU 0x0000400A ; CR3-Target Count (0 = Exit on All CR3 Writes)
VMCS_CTRL_PROC_BASED_VM_EXEC2                   EQU 0x0000401E ; Secondary Processor-Based VM-Execution Controls
VMCS_CTRL_PLE_GAP                               EQU 0x00004020 ; Pause-Loop Exiting (PLE) Gap
VMCS_CTRL_PLE_WINDOW                            EQU 0x00004022 ; Pause-Loop Exiting (PLE) Window

; ------------------------------------------------------------------------------
; 3. 64-Bit VM-Execution Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_IO_BITMAP_A                           EQU 0x00002000 ; 64-Bit I/O Bitmap A Address (Ports 0x0000-0x7FFF)
VMCS_CTRL_IO_BITMAP_B                           EQU 0x00002002 ; 64-Bit I/O Bitmap B Address (Ports 0x8000-0xFFFF)
VMCS_CTRL_MSR_BITMAP                            EQU 0x00002004 ; 64-Bit MSR Permission Bitmap Address
VMCS_CTRL_EXECUTIVE_VMCS_PTR                    EQU 0x0000200C ; Executive-VMCS Pointer (SMM Dual-Monitor)
VMCS_CTRL_TSC_OFFSET                            EQU 0x00002010 ; 64-Bit TSC Offset
VMCS_CTRL_VIRTUAL_APIC_ADDR                     EQU 0x00002012 ; Virtual-APIC Page Address
VMCS_CTRL_APIC_ACCESS_ADDR                      EQU 0x00002014 ; APIC-Access Page Address
VMCS_CTRL_POSTED_INTR_DESC_ADDR                 EQU 0x00002016 ; Posted-Interrupt Descriptor Address
VMCS_CTRL_VM_FUNCTION_CONTROLS                  EQU 0x00002018 ; VM-Function Controls (Bit 0 = EPTP Switching)
VMCS_CTRL_EOI_EXIT_BITMAP_0                     EQU 0x0000201C ; EOI-Exit Bitmap 0 (Vectors 0..63)
VMCS_CTRL_EOI_EXIT_BITMAP_1                     EQU 0x0000201E ; EOI-Exit Bitmap 1 (Vectors 64..127)
VMCS_CTRL_EOI_EXIT_BITMAP_2                     EQU 0x00002020 ; EOI-Exit Bitmap 2 (Vectors 128..191)
VMCS_CTRL_EOI_EXIT_BITMAP_3                     EQU 0x00002022 ; EOI-Exit Bitmap 3 (Vectors 192..255)
VMCS_CTRL_EPTP_LIST_ADDR                        EQU 0x00002024 ; EPTP-List Address (For VMFUNC Switching)
VMCS_CTRL_VMREAD_BITMAP_ADDR                    EQU 0x00002026 ; VMREAD-Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VMWRITE_BITMAP_ADDR                   EQU 0x00002028 ; VMWRITE-Bitmap Address (VMCS Shadowing)
VMCS_CTRL_VE_INFO_ADDR                          EQU 0x0000202A ; Virtualization-Exception (#VE) Info Address
VMCS_CTRL_XSS_EXITING_BITMAP                    EQU 0x0000202C ; XSS-Exiting Bitmap
VMCS_CTRL_ENCLS_EXITING_BITMAP                  EQU 0x0000202E ; ENCLS-Exiting Bitmap
VMCS_CTRL_TSC_MULTIPLIER                        EQU 0x00002032 ; TSC Multiplier
VMCS_CTRL_PROC_BASED_VM_EXEC3                   EQU 0x00002034 ; Tertiary Processor-Based VM-Execution Controls (HLAT)
VMCS_CTRL_SPPT_POINTER                          EQU 0x00002030 ; 64-Bit Sub-Page Permission Table Pointer (SPPT)

; ------------------------------------------------------------------------------
; 4. Natural-Width VM-Execution Control Fields (CR0/CR4 Guest/Host Masks)
; ------------------------------------------------------------------------------
VMCS_CTRL_CR0_GUEST_HOST_MASK                   EQU 0x00006000 ; CR0 Guest/Host Mask (1 = Host Owns Bit)
VMCS_CTRL_CR4_GUEST_HOST_MASK                   EQU 0x00006002 ; CR4 Guest/Host Mask (1 = Host Owns Bit)
VMCS_CTRL_CR0_READ_SHADOW                       EQU 0x00006004 ; CR0 Read Shadow (Value Guest Sees on Read)
VMCS_CTRL_CR4_READ_SHADOW                       EQU 0x00006006 ; CR4 Read Shadow (Value Guest Sees on Read)
VMCS_CTRL_CR3_TARGET_VALUE_0                    EQU 0x00006008 ; CR3-Target Value 0
VMCS_CTRL_CR3_TARGET_VALUE_1                    EQU 0x0000600A ; CR3-Target Value 1
VMCS_CTRL_CR3_TARGET_VALUE_2                    EQU 0x0000600C ; CR3-Target Value 2
VMCS_CTRL_CR3_TARGET_VALUE_3                    EQU 0x0000600E ; CR3-Target Value 3

; ------------------------------------------------------------------------------
; 5. Hardware Capability MSRs for Execution Controls (Allowed-0 / Allowed-1)
; ------------------------------------------------------------------------------
MSR_IA32_VMX_TRUE_PINBASED_CTLS                 EQU 0x0000048D ; True Pin-Based Execution Controls MSR
MSR_IA32_VMX_TRUE_PROCBASED_CTLS                EQU 0x0000048E ; True Primary Processor-Based Controls MSR
MSR_IA32_VMX_PROCBASED_CTLS2                    EQU 0x0000048B ; Secondary Processor-Based Controls MSR
MSR_IA32_VMX_PROCBASED_CTLS3                    EQU 0x00000492 ; Tertiary Processor-Based Controls MSR

; ------------------------------------------------------------------------------
; 6. Control Bitmasks (Pin-Based, Primary, Secondary, Tertiary)
; ------------------------------------------------------------------------------
PIN_EXEC_EXTERNAL_INTR_EXITING                  EQU (1 << 0)   ; Exit on External Hardware Interrupts
PIN_EXEC_NMI_EXITING                            EQU (1 << 3)   ; Exit on Non-Maskable Interrupts (NMI)
PIN_EXEC_PREEMPTION_TIMER                       EQU (1 << 6)   ; Activate VMX-Preemption Timer

CPU_EXEC_HLT_EXITING                            EQU (1 << 7)   ; Exit on Guest HLT Instruction
CPU_EXEC_INVLPG_EXITING                         EQU (1 << 9)   ; Exit on Guest INVLPG Instruction
CPU_EXEC_MWAIT_EXITING                          EQU (1 << 10)  ; Exit on Guest MWAIT Instruction
CPU_EXEC_RDPMC_EXITING                          EQU (1 << 11)  ; Exit on Guest RDPMC Instruction
CPU_EXEC_RDTSC_EXITING                          EQU (1 << 12)  ; Exit on Guest RDTSC Instruction
CPU_EXEC_CR3_LOAD_EXITING                       EQU (1 << 15)  ; Exit on Guest MOV to CR3
CPU_EXEC_CR3_STORE_EXITING                      EQU (1 << 16)  ; Exit on Guest MOV from CR3
CPU_EXEC_ACTIVATE_TERTIARY_CONTROLS             EQU (1 << 17)  ; Activate Tertiary Processor-Based Controls (Proc3)
CPU_EXEC_CR8_LOAD_EXITING                       EQU (1 << 19)  ; Exit on Guest MOV to CR8
CPU_EXEC_CR8_STORE_EXITING                      EQU (1 << 20)  ; Exit on Guest MOV from CR8
CPU_EXEC_USE_TPR_SHADOW                         EQU (1 << 21)  ; Use Virtual-APIC TPR Shadow
CPU_EXEC_MOV_DR_EXITING                         EQU (1 << 23)  ; Exit on Guest Debug Register Access (MOV DRx)
CPU_EXEC_UNCONDITIONAL_IO_EXITING               EQU (1 << 24)  ; Exit on All IN/OUT I/O Port Instructions
CPU_EXEC_USE_IO_BITMAPS                         EQU (1 << 25)  ; Use I/O Bitmaps A & B (Overrides Unconditional)
CPU_EXEC_USE_MSR_BITMAPS                        EQU (1 << 28)  ; Use 4KB MSR Permission Bitmap
CPU_EXEC_MONITOR_EXITING                        EQU (1 << 29)  ; Exit on Guest MONITOR Instruction
CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS            EQU (1 << 31)  ; Activate Secondary Processor-Based Controls

CPU_EXEC2_ENABLE_EPT                            EQU (1 << 1)   ; Enable Extended Page Tables (EPT)
CPU_EXEC2_DESC_TABLE_EXITING                    EQU (1 << 2)   ; Exit on LGDT, LIDT, SGDT, SIDT
CPU_EXEC2_ENABLE_RDTSCP                         EQU (1 << 3)   ; Allow Guest RDTSCP Instruction
CPU_EXEC2_ENABLE_VPID                           EQU (1 << 5)   ; Enable VPID (Tagged TLB)
CPU_EXEC2_UNRESTRICTED_GUEST                    EQU (1 << 7)   ; Allow Guest Unpaged / Real Mode
CPU_EXEC2_ENABLE_INVPCID                        EQU (1 << 12)  ; Allow Guest INVPCID Instruction
CPU_EXEC2_ENABLE_VM_FUNCTIONS                   EQU (1 << 13)  ; Enable VMFUNC (EPTP Switching)
CPU_EXEC2_VMCS_SHADOWING                        EQU (1 << 14)  ; Enable VMCS Shadowing
CPU_EXEC2_ENABLE_ENCLS_EXITING                  EQU (1 << 15)  ; Exit on Guest SGX ENCLS Instruction (Ring 0)
CPU_EXEC2_ENABLE_PML                            EQU (1 << 17)  ; Enable Page Modification Logging (PML)
CPU_EXEC2_EPT_VIOLATION_VE                      EQU (1 << 18)  ; Convert EPT Violations to #VE
CPU_EXEC2_ENABLE_XSAVES_XRSTORS                 EQU (1 << 20)  ; Allow Guest XSAVES/XRSTORS
CPU_EXEC2_MODE_BASED_EXEC_CTRL                  EQU (1 << 22)  ; Enable MBEC (Separate User/Kernel Execute in EPT)
CPU_EXEC2_SPP                                   EQU (1 << 23)  ; Enable Sub-Page Write Permissions (128-Byte EPT)
CPU_EXEC2_ENABLE_USR_WAIT_PAUSE                 EQU (1 << 26)  ; Allow TPAUSE / UMONITOR / UMWAIT
CPU_EXEC2_ENABLE_PCONFIG                        EQU (1 << 27)  ; Allow Guest PCONFIG Instruction (MKTME KeyIDs)
CPU_EXEC2_ENABLE_ENCLV_EXITING                  EQU (1 << 28)  ; Exit on Guest Virtual SGX ENCLV Instruction

CPU_EXEC3_LOADIWKEY_EXITING                     EQU (1 << 0)   ; Exit on Guest Key Locker LOADIWKEY Instruction
CPU_EXEC3_ENABLE_HLAT                           EQU (1 << 1)   ; Enable Hypervisor-Managed Linear Address Translation (HLAT)
;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Execution Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index
; rdx = MSR Allowed-1 Bits (High 32-Bits)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmexec_controls:
    ; ==========================================================================
    ; 1. 16-Bit VM-Execution Control Fields
    ; ==========================================================================
    mov rax, VMCS_CTRL_VPID
    mov rbx, 1                                      ; VPID = 1 (Must be non-zero when ENABLE_VPID is active)
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_POSTED_INTR_NV
    vmwrite rax, rbx                                ; Posted-Interrupt Vector = 0

    ; ==========================================================================
    ; 2. 32-Bit VM-Execution Control Fields
    ; ==========================================================================
    ; --- A. Pin-Based Controls (External Interrupts + NMI Exiting) ---
    mov rbx, (PIN_EXEC_EXTERNAL_INTR_EXITING | PIN_EXEC_NMI_EXITING)
    mov ecx, MSR_IA32_VMX_TRUE_PINBASED_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits
    mov rax, VMCS_CTRL_PIN_BASED_VM_EXEC
    vmwrite rax, rbx

    ; --- B. Primary Processor-Based Controls ---
    mov rbx, (CPU_EXEC_HLT_EXITING | CPU_EXEC_INVLPG_EXITING | CPU_EXEC_MWAIT_EXITING | \
              CPU_EXEC_RDPMC_EXITING | CPU_EXEC_RDTSC_EXITING | CPU_EXEC_CR3_LOAD_EXITING | \
              CPU_EXEC_CR3_STORE_EXITING | CPU_EXEC_MOV_DR_EXITING | CPU_EXEC_USE_IO_BITMAPS | \
              CPU_EXEC_USE_MSR_BITMAPS | CPU_EXEC_MONITOR_EXITING | CPU_EXEC_ACTIVATE_SECONDARY_CONTROLS)
    mov ecx, MSR_IA32_VMX_TRUE_PROCBASED_CTLS
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC   
    vmwrite rax, rbx

    ; --- C. Secondary Processor-Based Controls (EPT, MBEC, VPID, Unrestricted Guest, SGX Trap) ---
    mov rbx, (CPU_EXEC2_ENABLE_EPT | CPU_EXEC2_DESC_TABLE_EXITING | CPU_EXEC2_ENABLE_RDTSCP | \
              CPU_EXEC2_ENABLE_VPID | CPU_EXEC2_UNRESTRICTED_GUEST | CPU_EXEC2_ENABLE_INVPCID | \
              CPU_EXEC2_ENABLE_ENCLS_EXITING | CPU_EXEC2_MODE_BASED_EXEC_CTRL | \
              CPU_EXEC2_ENABLE_ENCLV_EXITING)
    mov ecx, MSR_IA32_VMX_PROCBASED_CTLS2
    rdmsr
    or  ebx, eax
    and ebx, edx
    mov r8d, ebx                                    ; Save masked Proc2 controls to check optional fields
    mov rax, VMCS_CTRL_PROC_BASED_VM_EXEC2
    vmwrite rax, rbx


    ; --- D. Exception Bitmap (Trap #DF=8, #GP=13, #PF=14, #MC=18, #CP=21) ---
    mov rbx, ((1 << 8) | (1 << 13) | (1 << 14) | (1 << 18) | (1 << 21))
    mov rax, VMCS_CTRL_EXCEPTION_BITMAP
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_PF_ERROR_CODE_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PF_ERROR_CODE_MATCH
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR3_TARGET_COUNT
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PLE_GAP
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_PLE_WINDOW
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit VM-Execution Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_IO_BITMAP_A
    mov rbx, IO_BITMAP_A_ADDRESS                    ; 0x00030000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_IO_BITMAP_B
    mov rbx, IO_BITMAP_B_ADDRESS                    ; 0x00034000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_MSR_BITMAP
    mov rbx, MSR_BITMAP_ADDRESS                     ; 0x0002C000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_EXECUTIVE_VMCS_PTR
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_TSC_OFFSET
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VIRTUAL_APIC_ADDR
    mov rbx, VIRTUAL_APIC_PAGE_ADDRESS              ; 0x00052000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_APIC_ACCESS_ADDR
    mov rbx, APIC_ACCESS_PAGE_ADDRESS               ; 0x00053000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_POSTED_INTR_DESC_ADDR
    mov rbx, POSTED_INTERRUPT_DESC_ADDRESS          ; 0x00054000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VM_FUNCTION_CONTROLS
    vmwrite rax, rbx

    ; --- ENCLS Exiting Bitmap (Only written if CPU/Bochs permitted bit 15 in Proc2) ---
    bt r8d, 15
    jnc .skip_encls_bitmap
    mov rax, VMCS_CTRL_ENCLS_EXITING_BITMAP
    mov rbx, 0xFFFFFFFFFFFFFFFF
    vmwrite rax, rbx
.skip_encls_bitmap:


    ; ==========================================================================
    ; 4. Natural-Width VM-Execution Control Fields (Lock CR0 & CR4 Security Bits)
    ; ==========================================================================
    ; Lock CR0: PE (bit 0), WP (Write Protect = bit 16), PG (Paging = bit 31)
    mov rbx, ((1 << 0) | (1 << 16) | (1 << 31))
    mov rax, VMCS_CTRL_CR0_GUEST_HOST_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR0_READ_SHADOW
    vmwrite rax, rbx

    ; Lock CR4: UMIP (11), VMXE (13), SMEP (20), SMAP (21), PKS (24) - Masked against FIXED1
    mov ecx, 0x00000489                             ; IA32_VMX_CR4_FIXED1
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rbx, ((1 << 11) | (1 << 13) | (1 << 20) | (1 << 21) | (1 << 24))
    and rbx, rax                                    ; Lock only hardware-supported bits
    mov rax, VMCS_CTRL_CR4_GUEST_HOST_MASK
    vmwrite rax, rbx

    ; Read Shadow: Guest sees SMEP/SMAP/UMIP as 1, while VMXE (bit 13) is concealed as 0
    btr rbx, 13
    mov rax, VMCS_CTRL_CR4_READ_SHADOW
    vmwrite rax, rbx

    ; ==========================================================================
    ; 3. 64-Bit VM-Execution Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_IO_BITMAP_A
    mov rbx, IO_BITMAP_A_ADDRESS                    ; 0x00030000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_IO_BITMAP_B
    mov rbx, IO_BITMAP_B_ADDRESS                    ; 0x00034000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_MSR_BITMAP
    mov rbx, MSR_BITMAP_ADDRESS                     ; 0x0002C000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_EXECUTIVE_VMCS_PTR
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_TSC_OFFSET
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VIRTUAL_APIC_ADDR
    mov rbx, VIRTUAL_APIC_PAGE_ADDRESS              ; 0x00052000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_APIC_ACCESS_ADDR
    mov rbx, APIC_ACCESS_PAGE_ADDRESS               ; 0x00053000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_POSTED_INTR_DESC_ADDR
    mov rbx, POSTED_INTERRUPT_DESC_ADDRESS          ; 0x00054000
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VM_FUNCTION_CONTROLS
    vmwrite rax, rbx

    ; ==========================================================================
    ; 4. Natural-Width VM-Execution Control Fields (Lock CR0 & CR4 Security Bits)
    ; ==========================================================================
    ; Lock CR0: PE (bit 0), WP (Write Protect = bit 16), PG (Paging = bit 31)
    mov rbx, ((1 << 0) | (1 << 16) | (1 << 31))
    mov rax, VMCS_CTRL_CR0_GUEST_HOST_MASK
    vmwrite rax, rbx
    mov rax, VMCS_CTRL_CR0_READ_SHADOW
    vmwrite rax, rbx

    ; Lock CR4: UMIP (11), VMXE (13), SMEP (20), SMAP (21), PKS (24) - Masked against FIXED1
    mov ecx, 0x00000489                             ; IA32_VMX_CR4_FIXED1
    rdmsr
    shl rdx, 32
    or  rax, rdx
    mov rbx, ((1 << 11) | (1 << 13) | (1 << 20) | (1 << 21) | (1 << 24))
    and rbx, rax                                    ; Lock only hardware-supported bits
    mov rax, VMCS_CTRL_CR4_GUEST_HOST_MASK
    vmwrite rax, rbx

    ; Read Shadow: Guest sees SMEP/SMAP/UMIP as 1, while VMXE (bit 13) is concealed as 0
    btr rbx, 13
    mov rax, VMCS_CTRL_CR4_READ_SHADOW
    vmwrite rax, rbx

        ; --- Sub-Page Permission Table Pointer (4KB-Aligned SPPT Root) ---
    mov rax, VMCS_CTRL_SPPT_POINTER
    mov rbx, MEM_HOST_LOW_SCRATCH_BASE              ; 0x00058000 (4KB-aligned SPPT root page)
    vmwrite rax, rbx

        ; EPTP = EPT_PML4_BASE_ADDRESS (0x00400000) | Page-Walk Length 4 (3 << 3 = 0x18) | Memory Type WB (6)
    mov eax, 0x0000201A                              ; VMCS_CTRL_EPT_POINTER
    mov rdx, (EPT_PML4_BASE_ADDRESS | (3 << 3) | 6)  ; 0x0040001E
    vmwrite rax, rdx



    vmlaunch 



  
; ==============================================================================
; VM-EXIT INFORMATION FIELDS & EXIT REASON CONSTANTS (Handler-Intel.asm)
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; 1.					 64-Bit Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_GUEST_PHYSICAL_ADDRESS                     EQU 0x00002400 ; Guest Physical Address (On EPT Violation/Misconfig)

;-------------------------------------------------------------------------------------------------------------------------
; 2.					 32-Bit Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_VM_INSTRUCTION_ERROR                       EQU 0x00004400 ; VM-Instruction Error Number (On VMfailValid)
VMCS_EXIT_REASON                                EQU 0x00004402 ; Basic Exit Reason (Bits 15:0) & Flags
VMCS_VMEXIT_INTERRUPTION_INFORMATION            EQU 0x00004404 ; VM-Exit Interruption Information
VMCS_VMEXIT_INTERRUPTION_ERROR_CODE             EQU 0x00004406 ; VM-Exit Interruption Error Code
VMCS_IDT_VECTORING_INFORMATION                  EQU 0x00004408 ; IDT-Vectoring Information Field
VMCS_IDT_VECTORING_ERROR_CODE                   EQU 0x0000440A ; IDT-Vectoring Error Code
VMCS_VMEXIT_INSTRUCTION_LENGTH                  EQU 0x0000440C ; VM-Exit Instruction Length (Bytes to Advance RIP)
VMCS_VMEXIT_INSTRUCTION_INFO                    EQU 0x0000440E ; VM-Exit Instruction Information
VMCS_VMEXIT_MTF_QUALIFICATION                   EQU 0x00004410 ; Monitor Trap Flag Debug Detail
VMCS_VMEXIT_TERTIARY_EXIT_REASON                EQU 0x00004412 ; Tertiary Exit Condition Classification

;-------------------------------------------------------------------------------------------------------------------------
; 3.					Natural-Width Read-Only Data Fields (VM-Exit Information)
;-------------------------------------------------------------------------------------------------------------------------
VMCS_EXIT_QUALIFICATION                         EQU 0x00006400 ; Exit Qualification (CR Access, EPT, I/O, Debug)
VMCS_VMEXIT_IO_RCX                              EQU 0x00006402 ; I/O RCX (String I/O Repeat Count)
VMCS_VMEXIT_IO_RSI                              EQU 0x00006404 ; I/O RSI (String I/O Source Index - Fixed from RSX)
VMCS_VMEXIT_IO_RDI                              EQU 0x00006406 ; I/O RDI (String I/O Destination Index)
VMCS_VMEXIT_IO_RIP                              EQU 0x00006408 ; I/O RIP (Instruction Pointer before I/O)
VMCS_EXIT_GUEST_LINEAR_ADDRESS                  EQU 0x0000640A ; Guest Linear Address (On #PF / EPT Violation)

;-------------------------------------------------------------------------------------------------------------------------
; 4.					Core Basic VM-Exit Reasons (For Dispatcher Comparison in Handler)
;-------------------------------------------------------------------------------------------------------------------------
EXIT_REASON_EXCEPTION_NMI                       EQU 0          ; Exception or Non-Maskable Interrupt (NMI)
EXIT_REASON_EXTERNAL_INTERRUPT                  EQU 1          ; External Interrupt
EXIT_REASON_TRIPLE_FAULT                        EQU 2          ; Triple Fault
EXIT_REASON_CPUID                               EQU 10         ; CPUID Instruction Executed
EXIT_REASON_HLT                                 EQU 12         ; HLT Instruction Executed
EXIT_REASON_INVLPG                              EQU 14         ; INVLPG Instruction Executed
EXIT_REASON_RDPMC                               EQU 15         ; RDPMC Instruction Executed
EXIT_REASON_RDTSC                               EQU 16         ; RDTSC Instruction Executed
EXIT_REASON_VMCALL                              EQU 18         ; VMCALL Hypercall Executed
EXIT_REASON_VMCLEAR                             EQU 19         ; VMCLEAR Executed in Guest
EXIT_REASON_VMLAUNCH                            EQU 20         ; VMLAUNCH Executed in Guest
EXIT_REASON_VMPTRLD                             EQU 21         ; VMPTRLD Executed in Guest
EXIT_REASON_VMPTRST                             EQU 22         ; VMPTRST Executed in Guest
EXIT_REASON_VMREAD                              EQU 23         ; VMREAD Executed in Guest
EXIT_REASON_VMRESUME                            EQU 24         ; VMRESUME Executed in Guest
EXIT_REASON_VMWRITE                             EQU 25         ; VMWRITE Executed in Guest
EXIT_REASON_VMXOFF                              EQU 26         ; VMXOFF Executed in Guest
EXIT_REASON_VMXON                               EQU 27         ; VMXON Executed in Guest
EXIT_REASON_CR_ACCESS                           EQU 28         ; Control-Register Access (MOV CR0/CR3/CR4/CR8)
EXIT_REASON_DR_ACCESS                           EQU 29         ; Debug-Register Access (MOV DR0-DR7)
EXIT_REASON_IO_INSTRUCTION                      EQU 30         ; I/O Instruction (IN/OUT/INS/OUTS)
EXIT_REASON_MSR_READ                            EQU 31         ; RDMSR Instruction Executed
EXIT_REASON_MSR_WRITE                           EQU 32         ; WRMSR Instruction Executed
EXIT_REASON_INVALID_GUEST_STATE                 EQU 33         ; VM-Entry Failure due to Invalid Guest State
EXIT_REASON_MSR_LOADING                         EQU 34         ; VM-Entry Failure due to MSR Loading
EXIT_REASON_MWAIT                               EQU 36         ; MWAIT Instruction Executed
EXIT_REASON_MONITOR_TRAP_FLAG                   EQU 37         ; Monitor Trap Flag (MTF)
EXIT_REASON_MONITOR                             EQU 39         ; MONITOR Instruction Executed
EXIT_REASON_PAUSE                               EQU 40         ; PAUSE Instruction Executed
EXIT_REASON_EPT_VIOLATION                       EQU 48         ; EPT Violation (W^X / Unauthorized Memory Access)
EXIT_REASON_EPT_MISCONFIGURATION                EQU 49         ; EPT Misconfiguration
EXIT_REASON_INVEPT                              EQU 50         ; INVEPT Instruction Executed
EXIT_REASON_RDTSCP                              EQU 51         ; RDTSCP Instruction Executed
EXIT_REASON_PREEMPTION_TIMER                    EQU 52         ; VMX-Preemption Timer Expired
EXIT_REASON_INVVPID                             EQU 53         ; INVVPID Instruction Executed
EXIT_REASON_WBINVD                              EQU 54         ; WBINVD / WBNOINVD Instruction Executed
EXIT_REASON_XSETBV                              EQU 55         ; XSETBV Instruction Executed


;-------------------------------------------------------------------------------------------------------------------------

Handler_Hypervisor:






vmresume
































































Guest_Entry_Point:
    hlt
    jmp Guest_Entry_Point

