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
; SECTION: PP0 & PP1 RAPL Energy / Power Domain MSRs
; ------------------------------------------------------------------------------
MSR_PP0_ENERGY_STATUS                   EQU 0x00000639 ; PP0 Energy Status Counter (R/O)
MSR_PP0_POLICY                          EQU 0x0000063A ; PP0 Balance Policy Control (R/W)
MSR_PP1_POWER_LIMIT                     EQU 0x00000640 ; PP1 RAPL Power Limit Control (R/W)
MSR_PP1_ENERGY_STATUS                   EQU 0x00000641 ; PP1 Energy Status Counter (R/O)
MSR_PP1_POLICY                          EQU 0x00000642 ; PP1 Balance Policy Control (R/W)

; ------------------------------------------------------------------------------
; SECTION: Core & Package Thermal / Power Management MSRs
; ------------------------------------------------------------------------------
IA32_THERM_INTERRUPT                    EQU 0x0000019B ; Thermal Interrupt Control Register (R/W) [Core]
IA32_THERM_STATUS                       EQU 0x0000019C ; Thermal Monitor Status Register (R/W) [Core]
MSR_MISC_PWR_MGMT                       EQU 0x000001AA ; Miscellaneous Power Management Control (R/W) [Core]
IA32_ENERGY_PERF_BIAS                   EQU 0x000001B0 ; Energy Performance Bias Control (R/W) [Package]
IA32_PACKAGE_THERM_STATUS               EQU 0x000001B1 ; Package Thermal Status Register (R/O) [Package]
IA32_PACKAGE_THERM_INTERRUPT            EQU 0x000001B2 ; Package Thermal Interrupt Control (R/W) [Package]
MSR_POWER_CTL                           EQU 0x000001FC ; Power Control Register (R/W) [Core]

; ------------------------------------------------------------------------------
; SECTION: Package & Core C-State Residency Counters (R/O - Read Only)
; ------------------------------------------------------------------------------
MSR_PKG_C3_RESIDENCY                    EQU 0x000003F8 ; Package C3 Residency Counter [Package]
MSR_PKG_C6_RESIDENCY                    EQU 0x000003F9 ; Package C6 Residency Counter [Package]
MSR_PKG_C7_RESIDENCY                    EQU 0x000003FA ; Package C7 Residency Counter [Package]
MSR_CORE_C3_RESIDENCY                   EQU 0x000003FC ; Core C3 Residency Counter [Core]
MSR_CORE_C6_RESIDENCY                   EQU 0x000003FD ; Core C6 Residency Counter [Core]
MSR_CORE_C7_RESIDENCY                   EQU 0x000003FE ; Core C7 Residency Counter [Core]

; ------------------------------------------------------------------------------
; SECTION: RAPL Units & Package C-State Interrupt Response Limits
; ------------------------------------------------------------------------------
MSR_RAPL_POWER_UNIT                     EQU 0x00000606 ; RAPL Unit Multipliers (R/O) [Package]
MSR_PKGC3_IRTL                          EQU 0x0000060A ; Package C3 Interrupt Response Limit (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Package & PP0 RAPL Energy / Power Domain MSRs
; ------------------------------------------------------------------------------
MSR_PKG_ENERGY_STATUS                   EQU 0x00000611 ; Package Energy Status Counter (R/O) [Package]
MSR_PKG_POWER_INFO                      EQU 0x00000614 ; Package RAPL Parameter Limits (R/W) [Package]
MSR_PP0_POWER_LIMIT                     EQU 0x00000638 ; PP0 RAPL Power Limit Control (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Package Throttling & DRAM RAPL Power Domains
; ------------------------------------------------------------------------------
MSR_PKG_PERF_STATUS                     EQU 0x00000613 ; Package RAPL Performance Throttling Status (R/O) [Package]
MSR_DRAM_POWER_LIMIT                    EQU 0x00000618 ; DRAM RAPL Power Limit Control (R/W) [Package]
MSR_DRAM_ENERGY_STATUS                  EQU 0x00000619 ; DRAM Energy Consumption Status Counter (R/O) [Package]
MSR_DRAM_PERF_STATUS                    EQU 0x0000061B ; DRAM Performance Throttling Status (R/O) [Package]
MSR_DRAM_POWER_INFO                     EQU 0x0000061C ; DRAM RAPL Parameter Range Information (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: C-State Config, Configurable TDP & Thermal Target MSRs
; ------------------------------------------------------------------------------
MSR_PKG_CST_CONFIG_CONTROL              EQU 0x000000E2 ; C-State Configuration Control Register (R/W) [Core]
MSR_TEMPERATURE_TARGET                  EQU 0x000001A2 ; Processor Temperature Target / TjMax Value (R/O) [Package]
MSR_TURBO_RATIO_LIMIT1                  EQU 0x000001AE ; Maximum Core Ratio Limit for Turbo Mode (R/O or R/W) [Package]
MSR_CONFIG_TDP_NOMINAL                  EQU 0x00000648 ; Base TDP Ratio Profile (R/O) [Package]
MSR_CONFIG_TDP_LEVEL1                   EQU 0x00000649 ; ConfigTDP Level 1 Ratio and Power Level (R/O) [Package]
MSR_CONFIG_TDP_LEVEL2                   EQU 0x0000064A ; ConfigTDP Level 2 Ratio and Power Level (R/O) [Package]
MSR_CONFIG_TDP_CONTROL                  EQU 0x0000064B ; ConfigTDP Ratio & Frequency Profile Control (R/W) [Package]
MSR_TURBO_ACTIVATION_RATIO              EQU 0x0000064C ; Turbo Activation Ratio Control (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Package C6/C7 Interrupt Response Limits (IRTL)
; ------------------------------------------------------------------------------
MSR_PKGC_IRTL1                          EQU 0x0000060B ; Package C6/C7 Interrupt Response Limit 1 (R/W) [Package]
MSR_PKGC_IRTL2                          EQU 0x0000060C ; Package C6/C7 Interrupt Response Limit 2 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Turbo Ratio Limit & Frequency Clipping / Throttling Reasons
; ------------------------------------------------------------------------------
MSR_TURBO_RATIO_LIMIT                   EQU 0x000001AD ; Maximum Ratio Limit of Turbo Mode (R/O or R/W) [Package]
MSR_CORE_PERF_LIMIT_REASONS             EQU 0x00000690 ; Frequency Clipping / Throttling in Cores (R/W) [Package]
MSR_GRAPHICS_PERF_LIMIT_REASONS         EQU 0x000006B0 ; Frequency Clipping in Processor Graphics (R/W) [Package]
MSR_RING_PERF_LIMIT_REASONS             EQU 0x000006B1 ; Frequency Clipping in Ring Interconnect (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: High Package C-State Residency (C8-C10) & Secondary Turbo Limit
; ------------------------------------------------------------------------------
MSR_TURBO_RATIO_LIMIT2                  EQU 0x000001AF ; Secondary Core Ratio Limit for Turbo Mode (R/O or R/W) [Package]
MSR_PKG_C8_RESIDENCY                    EQU 0x00000630 ; Package C8 Residency Counter (TSC Frequency) [Package]
MSR_PKG_C9_RESIDENCY                    EQU 0x00000631 ; Package C9 Residency Counter (TSC Frequency) [Package]
MSR_PKG_C10_RESIDENCY                   EQU 0x00000632 ; Package C10 Residency Counter (TSC Frequency) [Package]

; ------------------------------------------------------------------------------
; SECTION: PCIe PLL & Uncore Ratio Limits
; ------------------------------------------------------------------------------
MSR_PCIE_PLL_RATIO                      EQU 0x0000061E ; Configuration of PCIE PLL Relative to BCLK (R/W) [Package]
MSR_UNCORE_RATIO_LIMIT                  EQU 0x00000620 ; Uncore Minimum and Maximum Ratio Limits (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Intel Hardware Controlled P-States (HWP) Management MSRs
; ------------------------------------------------------------------------------
IA32_PM_ENABLE                          EQU 0x00000770 ; Activates Hardware Controlled P-States (R/W) [Package]
IA32_HWP_CAPABILITIES                   EQU 0x00000771 ; HWP Performance Ranges & Capabilities (R/O) [Thread]
IA32_HWP_REQUEST                        EQU 0x00000774 ; Thread-Level Performance Request Profile (R/W) [Thread]
IA32_HWP_STATUS                         EQU 0x00000777 ; Feedback Loop Telemetry for Active HWP State (R/W) [Thread]
MSR_TURBO_RATIO_LIMIT3                  EQU 0x000001AC ; Configurable Ratio Limit of Turbo Mode (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Platform Energy Counter, Productive Perf & Power Limit
; ------------------------------------------------------------------------------
MSR_PLATFORM_ENERGY_COUNTER             EQU 0x0000064D ; Platform Energy Counter Tracking (R/O) [Package]
MSR_PPERF                               EQU 0x0000064E ; Productive Performance Count Register (R/O) [Thread]
MSR_PLATFORM_POWER_LIMIT                EQU 0x0000065C ; Platform Power Limit Control via BIOS (R/W-L) [Package]

; ------------------------------------------------------------------------------
; SECTION: Hardware Duty Cycling (HDC) & C0 Context Residency MSRs
; ------------------------------------------------------------------------------
MSR_PKG_HDC_CONFIG                      EQU 0x00000652 ; Package HDC Configuration Control (R/W) [Package]
MSR_CORE_HDC_RESIDENCY                  EQU 0x00000653 ; Core HDC Idle Residency Telemetry (R/O) [Core]
MSR_PKG_HDC_SHALLOW_RESIDENCY           EQU 0x00000655 ; Accumulated Cycles in Package C2 Forced Idle (R/O) [Package]
MSR_PKG_HDC_DEEP_RESIDENCY              EQU 0x00000656 ; Package Cx HDC Idle Residency Telemetry (R/O) [Package]
MSR_WEIGHTED_CORE_C0                    EQU 0x00000658 ; Core-Count Weighted C0 Residency Telemetry (R/O) [Package]
MSR_ANY_CORE_C0                         EQU 0x00000659 ; Any Core C0 Residency Telemetry (R/O) [Package]
MSR_ANY_GFXE_C0                         EQU 0x0000065A ; Any Graphics Engine C0 Residency Telemetry (R/O) [Package]
MSR_CORE_GFXE_OVERLAP_C0                EQU 0x0000065B ; Core & Graphics Engine Overlapped C0 Residency (R/O) [Package]

; ------------------------------------------------------------------------------
; SECTION: Extended HWP Controls & Hardware Duty Cycling (HDC) Registers
; ------------------------------------------------------------------------------
IA32_HWP_REQUEST_PKG                    EQU 0x00000772 ; Package-Level HWP Performance Requests (R/W) [Package]
IA32_HWP_INTERRUPT                      EQU 0x00000773 ; HWP Notification Interrupt Control (R/W) [Thread]
IA32_PKG_HDC_CTL                        EQU 0x00000DB0 ; Package-Level HDC Control Configurations (R/W) [Package]
IA32_PM_CTL1                            EQU 0x00000DB1 ; Logical-Processor Level HDC Control (R/W) [Thread]
IA32_THREAD_STALL                       EQU 0x00000DB2 ; Execution Core Latency Cycle Tracking (R/O) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Core-Level C1 & C3 State Residency Counters (0x660 Range)
; ------------------------------------------------------------------------------
MSR_CORE_C1_RESIDENCY                   EQU 0x00000660 ; Core C1 State Residency Counter (R/O) [Core]
MSR_CORE_C3_RESIDENCY                   EQU 0x00000662 ; Core C3 State Residency Counter (R/O) [Core]

; ------------------------------------------------------------------------------
; SECTION: L1 Data Cache Hardware Flush Command MSR
; ------------------------------------------------------------------------------
IA32_FLUSH_CMD                          EQU 0x0000010B ; L1D Flush Command Register (W/O) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Voltage Regulator Limits & Hardware Accelerator Status MSRs
; ------------------------------------------------------------------------------
MSR_VR_CURRENT_CONFIG                   EQU 0x00000601 ; Voltage Regulator Current & Power Limits (R/W) [Package]
IA32_COPY_STATUS1                       EQU 0x00000990 ; High-Speed Hardware Block Moves Status (R/O) [Thread]
IA32_IWKEYBACKUP_STATUS1                EQU 0x00000991 ; Key Locker Cryptographic Key Backup Status (R/O) [Package]

; ------------------------------------------------------------------------------
; SECTION: UMWAIT Control, Secondary Turbo, Module C6 & Overclocking Status
; ------------------------------------------------------------------------------
IA32_OVERCLOCKING_STATUS                EQU 0x00000195 ; Hardware Overclocking Status Telemetry (R/O) [Package]
MSR_SECONDARY_TURBO_RATIO_LIMIT         EQU 0x00000650 ; Secondary Maximum Turbo Ratio Limit Bounds (R/W) [Package]
MSR_MC6_RESIDENCY_COUNTER               EQU 0x00000664 ; Module C6 State Residency Counter Telemetry (R/O) [Package]
IA32_HWP_CTL                            EQU 0x00000776 ; Fast Autonomous HWP Override Interface (R/W) [Thread]
IA32_UMWAIT_CONTROL                     EQU 0x00000E11 ; Low-Power User-Mode Thread Waiting Control (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Hardware Prefetcher Disable & Thread Feedback Telemetry MSRs
; ------------------------------------------------------------------------------
MSR_PREFETCH_CONTROL                    EQU 0x000001A4 ; L1/L2 Hardware Prefetcher Disable Bits (R/W) [Core]
IA32_THREAD_FEEDBACK_CHAR               EQU 0x000017D2 ; Thread Feedback Characteristics Telemetry (R/O) [Thread]
IA32_HW_FEEDBACK_THREAD_CONFIG          EQU 0x000017D4 ; Hardware Feedback Thread Config (R/W) [Thread]
IA32_HRESET_ENABLE                      EQU 0x000017DA ; History Reset Enable Control (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Package Energy-Time Status Telemetry
; ------------------------------------------------------------------------------
MSR_PACKAGE_ENERGY_TIME_STATUS          EQU 0x00000612 ; Package Energy Consumed & Time Status (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Clock Modulation & Thermal Control Overrides (Anti-Rootkit Throttling)
; ------------------------------------------------------------------------------
IA32_THERM_CONTROL                      EQU 0x0000019A ; Software Clock Modulation Control (R/W) [Thread]
MSR_THERM2_CTL                          EQU 0x0000019D ; Hardware Clock Modulation Control (R/W) [Package]













