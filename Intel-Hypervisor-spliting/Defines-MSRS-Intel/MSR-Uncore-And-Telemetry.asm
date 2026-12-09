[bits 64]

; ==============================================================================
; Intel Uncore Arbiter & C-Box Cache Slice Telemetry MSRs
; File: MSR-Uncore-And-Telemetry.asm
; NOTE: Guard runtime RDMSR/WRMSR access with CPUID check (Not emulated in QEMU)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Uncore Arbiter Unit (ARB) MSRs (System Agent / Ring Interconnect)
; ------------------------------------------------------------------------------
MSR_UNC_ARB_PERFCTR0                    EQU 0x000003B0 ; Uncore Arbiter Performance Counter 0 (R/W)
MSR_UNC_ARB_PERFCTR1                    EQU 0x000003B1 ; Uncore Arbiter Performance Counter 1 (R/W)
MSR_UNC_ARB_PERFEVTSEL0                 EQU 0x000003B2 ; Uncore Arbiter Counter 0 Event Select (R/W)
MSR_UNC_ARB_PERFEVTSEL1                 EQU 0x000003B3 ; Uncore Arbiter Counter 1 Event Select (R/W)

; ------------------------------------------------------------------------------
; 2. Uncore C-Box 0 (LLC Cache Slice 0) MSRs
; ------------------------------------------------------------------------------
MSR_UNC_CBO_0_PERFEVTSEL0               EQU 0x00000700 ; Uncore C-Box 0 Counter 0 Event Select (R/W)
MSR_UNC_CBO_0_PERFEVTSEL1               EQU 0x00000701 ; Uncore C-Box 0 Counter 1 Event Select (R/W)
MSR_UNC_CBO_0_PERFEVTSEL2               EQU 0x00000702 ; Uncore C-Box 0 Counter 2 Event Select (R/W)
MSR_UNC_CBO_0_PERFEVTSEL3               EQU 0x00000703 ; Uncore C-Box 0 Counter 3 Event Select (R/W)
MSR_UNC_CBO_0_UNIT_STATUS               EQU 0x00000705 ; Uncore C-Box 0 Unit Status Counters 0-3 (R/O)
MSR_UNC_CBO_0_PERFCTR0                  EQU 0x00000706 ; Uncore C-Box 0 Performance Counter 0 (R/W)
MSR_UNC_CBO_0_PERFCTR1                  EQU 0x00000707 ; Uncore C-Box 0 Performance Counter 1 (R/W)
MSR_UNC_CBO_0_PERFCTR2                  EQU 0x00000708 ; Uncore C-Box 0 Performance Counter 2 (R/W)
MSR_UNC_CBO_0_PERFCTR3                  EQU 0x00000709 ; Uncore C-Box 0 Performance Counter 3 (R/W)

; ------------------------------------------------------------------------------
; 3. Uncore C-Box 1 (LLC Cache Slice 1) MSRs
; ------------------------------------------------------------------------------
MSR_UNC_CBO_1_PERFEVTSEL0               EQU 0x00000710 ; Uncore C-Box 1 Counter 0 Event Select (R/W)
MSR_UNC_CBO_1_PERFEVTSEL1               EQU 0x00000711 ; Uncore C-Box 1 Counter 1 Event Select (R/W)
MSR_UNC_CBO_1_PERFEVTSEL2               EQU 0x00000712 ; Uncore C-Box 1 Counter 2 Event Select (R/W)
MSR_UNC_CBO_1_PERFEVTSEL3               EQU 0x00000713 ; Uncore C-Box 1 Counter 3 Event Select (R/W)
MSR_UNC_CBO_1_UNIT_STATUS               EQU 0x00000715 ; Uncore C-Box 1 Unit Status Counters 0-3 (R/O)
MSR_UNC_CBO_1_PERFCTR0                  EQU 0x00000716 ; Uncore C-Box 1 Performance Counter 0 (R/W)
MSR_UNC_CBO_1_PERFCTR1                  EQU 0x00000717 ; Uncore C-Box 1 Performance Counter 1 (R/W)
MSR_UNC_CBO_1_PERFCTR2                  EQU 0x00000718 ; Uncore C-Box 1 Performance Counter 2 (R/W)
MSR_UNC_CBO_1_PERFCTR3                  EQU 0x00000719 ; Uncore C-Box 1 Performance Counter 3 (R/W)

; ------------------------------------------------------------------------------
; 4. Uncore C-Box 2 (LLC Cache Slice 2) MSRs
; ------------------------------------------------------------------------------
MSR_UNC_CBO_2_PERFEVTSEL0               EQU 0x00000720 ; Uncore C-Box 2 Counter 0 Event Select (R/W)
MSR_UNC_CBO_2_PERFEVTSEL1               EQU 0x00000721 ; Uncore C-Box 2 Counter 1 Event Select (R/W)
MSR_UNC_CBO_2_PERFEVTSEL2               EQU 0x00000722 ; Uncore C-Box 2 Counter 2 Event Select (R/W)
MSR_UNC_CBO_2_PERFEVTSEL3               EQU 0x00000723 ; Uncore C-Box 2 Counter 3 Event Select (R/W)
MSR_UNC_CBO_2_UNIT_STATUS               EQU 0x00000725 ; Uncore C-Box 2 Unit Status Counters 0-3 (R/O)
MSR_UNC_CBO_2_PERFCTR0                  EQU 0x00000726 ; Uncore C-Box 2 Performance Counter 0 (R/W)
MSR_UNC_CBO_2_PERFCTR1                  EQU 0x00000727 ; Uncore C-Box 2 Performance Counter 1 (R/W)
MSR_UNC_CBO_2_PERFCTR2                  EQU 0x00000728 ; Uncore C-Box 2 Performance Counter 2 (R/W)
MSR_UNC_CBO_2_PERFCTR3                  EQU 0x00000729 ; Uncore C-Box 2 Performance Counter 3 (R/W)

; ------------------------------------------------------------------------------
; 5. Uncore C-Box 3 (LLC Cache Slice 3) MSRs
; ------------------------------------------------------------------------------
MSR_UNC_CBO_3_PERFEVTSEL0               EQU 0x00000730  ; Uncore C-Box 3 Counter 0 Event Select MSR (R/W)
MSR_UNC_CBO_3_PERFEVTSEL1               EQU 0x00000731  ; Uncore C-Box 3 Counter 1 Event Select MSR (R/W)
MSR_UNC_CBO_3_PERFEVTSEL2               EQU 0x00000732  ; Uncore C-Box 3 Counter 2 Event Select MSR (R/W)
MSR_UNC_CBO_3_PERFEVTSEL3               EQU 0x00000733  ; Uncore C-Box 3 Counter 3 Event Select MSR (R/W)
MSR_UNC_CBO_3_UNIT_STATUS               EQU 0x00000735  ; Uncore C-Box 3 Unit Status for Counters 0-3 (R/O)
MSR_UNC_CBO_3_PERFCTR0                  EQU 0x00000736  ; Uncore C-Box 3 Performance Counter 0 (R/W)
MSR_UNC_CBO_3_PERFCTR1                  EQU 0x00000737  ; Uncore C-Box 3 Performance Counter 1 (R/W)
MSR_UNC_CBO_3_PERFCTR2                  EQU 0x00000738  ; Uncore C-Box 3 Performance Counter 2 (R/W)
MSR_UNC_CBO_3_PERFCTR3                  EQU 0x00000739  ; Uncore C-Box 3 Performance Counter 3 (R/W)
; ------------------------------------------------------------------------------
; 6. SECTION: Uncore C-Box 4 (CBO 4) MSRs
; ------------------------------------------------------------------------------
MSR_UNC_CBO_4_PERFEVTSEL0               EQU 0x00000740  ; Uncore C-Box 4 Counter 0 Event Select MSR (R/W)
MSR_UNC_CBO_4_PERFEVTSEL1               EQU 0x00000741  ; Uncore C-Box 4 Counter 1 Event Select MSR (R/W)
MSR_UNC_CBO_4_PERFEVTSEL2               EQU 0x00000742  ; Uncore C-Box 4 Counter 2 Event Select MSR (R/W)
MSR_UNC_CBO_4_PERFEVTSEL3               EQU 0x00000743  ; Uncore C-Box 4 Counter 3 Event Select MSR (R/W)
MSR_UNC_CBO_4_UNIT_STATUS               EQU 0x00000745  ; Uncore C-Box 4 Unit Status for Counters 0-3 (R/O)
MSR_UNC_CBO_4_PERFCTR0                  EQU 0x00000746  ; Uncore C-Box 4 Performance Counter 0 (R/W)
MSR_UNC_CBO_4_PERFCTR1                  EQU 0x00000747  ; Uncore C-Box 4 Performance Counter 1 (R/W)
MSR_UNC_CBO_4_PERFCTR2                  EQU 0x00000748  ; Uncore C-Box 4 Performance Counter 2 (R/W)
MSR_UNC_CBO_4_PERFCTR3                  EQU 0x00000749  ; Uncore C-Box 4 Performance Counter 3 (R/W)

; ------------------------------------------------------------------------------
; SECTION: Thread & Core Architectural Performance Counters (PMC)
; ------------------------------------------------------------------------------
IA32_PMC0                               EQU 0x000000C1 ; Performance Counter Register 0 (R/W) [Thread]
IA32_PMC1                               EQU 0x000000C2 ; Performance Counter Register 1 (R/W) [Thread]
IA32_PMC2                               EQU 0x000000C3 ; Performance Counter Register 2 (R/W) [Thread]
IA32_PMC3                               EQU 0x000000C4 ; Performance Counter Register 3 (R/W) [Thread]
IA32_PMC4                               EQU 0x000000C5 ; Performance Counter Register 4 (R/W) [Core]
IA32_PMC5                               EQU 0x000000C6 ; Performance Counter Register 5 (R/W) [Core]
IA32_PMC6                               EQU 0x000000C7 ; Performance Counter Register 6 (R/W) [Core]
IA32_PMC7                               EQU 0x000000C8 ; Performance Counter Register 7 (R/W) [Core]
MSR_OFFCORE_RSP_0                       EQU 0x000001A6 ; Offcore Response Event Select 0 (R/W) [Thread]
MSR_OFFCORE_RSP_1                       EQU 0x000001A7 ; Offcore Response Event Select 1 (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural Fixed Performance Counters & Capabilities
; ------------------------------------------------------------------------------
IA32_FIXED_CTR0                         EQU 0x00000309 ; Fixed Performance Counter 0 (R/W) [Thread]
IA32_FIXED_CTR1                         EQU 0x0000030A ; Fixed Performance Counter 1 (R/W) [Thread]
IA32_FIXED_CTR2                         EQU 0x0000030B ; Fixed Performance Counter 2 (R/W) [Thread]
IA32_PERF_CAPABILITIES                  EQU 0x00000345 ; Performance Capabilities Enumeration (R/O) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Global Performance Counter Control & PEBS MSRs
; ------------------------------------------------------------------------------
IA32_FIXED_CTR_CTRL                     EQU 0x0000038D ; Fixed-Function-Counter Control Register (R/W) [Thread]
IA32_PERF_GLOBAL_STATUS                 EQU 0x0000038E ; Global Performance Counter Status Register (R/O) [Thread]
IA32_PERF_GLOBAL_CTRL                   EQU 0x0000038F ; Global Performance Counter Control Register (R/W) [Thread]
IA32_PERF_GLOBAL_OVF_CTRL               EQU 0x00000390 ; Global Performance Counter Overflow Control Register (R/W) [Thread]
IA32_PEBS_ENABLE                        EQU 0x000003F1 ; Processor Event Based Sampling Enable Register (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Alias Performance Counters (Full-Width PMC)
; ------------------------------------------------------------------------------
IA32_A_PMC0                             EQU 0x000004C1 ; Alias Performance Counter 0 (R/W) [Thread]
IA32_A_PMC1                             EQU 0x000004C2 ; Alias Performance Counter 1 (R/W) [Thread]
IA32_A_PMC2                             EQU 0x000004C3 ; Alias Performance Counter 2 (R/W) [Thread]
IA32_A_PMC3                             EQU 0x000004C4 ; Alias Performance Counter 3 (R/W) [Thread]
IA32_A_PMC4                             EQU 0x000004C5 ; Alias Performance Counter 4 (R/W) [Core]
IA32_A_PMC5                             EQU 0x000004C6 ; Alias Performance Counter 5 (R/W) [Core]
IA32_A_PMC6                             EQU 0x000004C7 ; Alias Performance Counter 6 (R/W) [Core]
IA32_A_PMC7                             EQU 0x000004C8 ; Alias Performance Counter 7 (R/W) [Core]

MSR_PEBS_NUM_ALT                        EQU 0x0000039C ; Alternate PEBS Counting Logic Configuration (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore U-Box Performance Monitoring MSRs
; ------------------------------------------------------------------------------
MSR_U_PMON_UCLK_FIXED_CTL               EQU 0x00000C08 ; Uncore U-box UCLK Fixed Counter Control (R/W) [Package]
MSR_U_PMON_UCLK_FIXED_CTR               EQU 0x00000C09 ; Uncore U-box UCLK Fixed Counter (R/W) [Package]
MSR_U_PMON_EVNTSEL0                     EQU 0x00000C10 ; Uncore U-box Event Select Counter 0 (R/W) [Package]
MSR_U_PMON_EVNTSEL1                     EQU 0x00000C11 ; Uncore U-box Event Select Counter 1 (R/W) [Package]
MSR_U_PMON_CTR0                         EQU 0x00000C16 ; Uncore U-box Performance Counter 0 (R/W) [Package]
MSR_U_PMON_CTR1                         EQU 0x00000C17 ; Uncore U-box Performance Counter 1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore PCU (Power Control Unit) Performance Monitoring MSRs
; ------------------------------------------------------------------------------
MSR_PCU_PMON_BOX_CTL                    EQU 0x00000C24 ; Uncore PCU Box-wide Control Register (R/W) [Package]
MSR_PCU_PMON_EVNTSEL0                   EQU 0x00000C30 ; Uncore PCU Event Select Counter 0 (R/W) [Package]
MSR_PCU_PMON_EVNTSEL1                   EQU 0x00000C31 ; Uncore PCU Event Select Counter 1 (R/W) [Package]
MSR_PCU_PMON_EVNTSEL2                   EQU 0x00000C32 ; Uncore PCU Event Select Counter 2 (R/W) [Package]
MSR_PCU_PMON_EVNTSEL3                   EQU 0x00000C33 ; Uncore PCU Event Select Counter 3 (R/W) [Package]
MSR_PCU_PMON_BOX_FILTER                 EQU 0x00000C34 ; Uncore PCU Box-wide Filter Register (R/W) [Package]
MSR_PCU_PMON_CTR0                       EQU 0x00000C36 ; Uncore PCU Performance Counter 0 (R/W) [Package]
MSR_PCU_PMON_CTR1                       EQU 0x00000C37 ; Uncore PCU Performance Counter 1 (R/W) [Package]
MSR_PCU_PMON_CTR2                       EQU 0x00000C38 ; Uncore PCU Performance Counter 2 (R/W) [Package]
MSR_PCU_PMON_CTR3                       EQU 0x00000C39 ; Uncore PCU Performance Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 0 Extended PMON MSRs (0xD00 Range)
; ------------------------------------------------------------------------------
MSR_C0_PMON_BOX_CTL                     EQU 0x00000D04 ; Uncore C-box 0 Box-wide Control Register (R/W) [Package]
MSR_C0_PMON_EVNTSEL0                    EQU 0x00000D10 ; Uncore C-box 0 Event Select Counter 0 (R/W) [Package]
MSR_C0_PMON_EVNTSEL1                    EQU 0x00000D11 ; Uncore C-box 0 Event Select Counter 1 (R/W) [Package]
MSR_C0_PMON_EVNTSEL2                    EQU 0x00000D12 ; Uncore C-box 0 Event Select Counter 2 (R/W) [Package]
MSR_C0_PMON_EVNTSEL3                    EQU 0x00000D13 ; Uncore C-box 0 Event Select Counter 3 (R/W) [Package]
MSR_C0_PMON_BOX_FILTER                  EQU 0x00000D14 ; Uncore C-box 0 Box-wide Filter Register (R/W) [Package]
MSR_C0_PMON_CTR0                        EQU 0x00000D16 ; Uncore C-box 0 Performance Counter 0 (R/W) [Package]
MSR_C0_PMON_CTR1                        EQU 0x00000D17 ; Uncore C-box 0 Performance Counter 1 (R/W) [Package]
MSR_C0_PMON_CTR2                        EQU 0x00000D18 ; Uncore C-box 0 Performance Counter 2 (R/W) [Package]
MSR_C0_PMON_CTR3                        EQU 0x00000D19 ; Uncore C-box 0 Performance Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 1 Extended PMON MSRs (0xD20 Range)
; ------------------------------------------------------------------------------
MSR_C1_PMON_BOX_CTL                     EQU 0x00000D24 ; Uncore C-box 1 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C1_PMON_EVNTSEL0                    EQU 0x00000D30 ; Uncore C-box 1 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C1_PMON_EVNTSEL1                    EQU 0x00000D31 ; Uncore C-box 1 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C1_PMON_EVNTSEL2                    EQU 0x00000D32 ; Uncore C-box 1 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C1_PMON_EVNTSEL3                    EQU 0x00000D33 ; Uncore C-box 1 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C1_PMON_BOX_FILTER                  EQU 0x00000D34 ; Uncore C-box 1 Perfmon Box Wide Filter (R/W) [Package]
MSR_C1_PMON_CTR0                        EQU 0x00000D36 ; Uncore C-box 1 Perfmon Counter 0 (R/W) [Package]
MSR_C1_PMON_CTR1                        EQU 0x00000D37 ; Uncore C-box 1 Perfmon Counter 1 (R/W) [Package]
MSR_C1_PMON_CTR2                        EQU 0x00000D38 ; Uncore C-box 1 Perfmon Counter 2 (R/W) [Package]
MSR_C1_PMON_CTR3                        EQU 0x00000D39 ; Uncore C-box 1 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 2 Extended PMON MSRs (0xD40 Range)
; ------------------------------------------------------------------------------
MSR_C2_PMON_BOX_CTL                     EQU 0x00000D44 ; Uncore C-box 2 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C2_PMON_EVNTSEL0                    EQU 0x00000D50 ; Uncore C-box 2 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C2_PMON_EVNTSEL1                    EQU 0x00000D51 ; Uncore C-box 2 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C2_PMON_EVNTSEL2                    EQU 0x00000D52 ; Uncore C-box 2 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C2_PMON_EVNTSEL3                    EQU 0x00000D53 ; Uncore C-box 2 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C2_PMON_BOX_FILTER                  EQU 0x00000D54 ; Uncore C-box 2 Perfmon Box Wide Filter (R/W) [Package]
MSR_C2_PMON_CTR0                        EQU 0x00000D56 ; Uncore C-box 2 Perfmon Counter 0 (R/W) [Package]
MSR_C2_PMON_CTR1                        EQU 0x00000D57 ; Uncore C-box 2 Perfmon Counter 1 (R/W) [Package]
MSR_C2_PMON_CTR2                        EQU 0x00000D58 ; Uncore C-box 2 Perfmon Counter 2 (R/W) [Package]
MSR_C2_PMON_CTR3                        EQU 0x00000D59 ; Uncore C-box 2 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 3 Extended PMON MSRs (0xD60 Range)
; ------------------------------------------------------------------------------
MSR_C3_PMON_BOX_CTL                     EQU 0x00000D64 ; Uncore C-box 3 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C3_PMON_EVNTSEL0                    EQU 0x00000D70 ; Uncore C-box 3 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C3_PMON_EVNTSEL1                    EQU 0x00000D71 ; Uncore C-box 3 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C3_PMON_EVNTSEL2                    EQU 0x00000D72 ; Uncore C-box 3 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C3_PMON_EVNTSEL3                    EQU 0x00000D73 ; Uncore C-box 3 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C3_PMON_BOX_FILTER                  EQU 0x00000D74 ; Uncore C-box 3 Perfmon Box Wide Filter (R/W) [Package]
MSR_C3_PMON_CTR0                        EQU 0x00000D76 ; Uncore C-box 3 Perfmon Counter 0 (R/W) [Package]
MSR_C3_PMON_CTR1                        EQU 0x00000D77 ; Uncore C-box 3 Perfmon Counter 1 (R/W) [Package]
MSR_C3_PMON_CTR2                        EQU 0x00000D78 ; Uncore C-box 3 Perfmon Counter 2 (R/W) [Package]
MSR_C3_PMON_CTR3                        EQU 0x00000D79 ; Uncore C-box 3 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 4 Extended PMON MSRs (0xD80 Range)
; ------------------------------------------------------------------------------
MSR_C4_PMON_BOX_CTL                     EQU 0x00000D84 ; Uncore C-box 4 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C4_PMON_EVNTSEL0                    EQU 0x00000D90 ; Uncore C-box 4 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C4_PMON_EVNTSEL1                    EQU 0x00000D91 ; Uncore C-box 4 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C4_PMON_EVNTSEL2                    EQU 0x00000D92 ; Uncore C-box 4 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C4_PMON_EVNTSEL3                    EQU 0x00000D93 ; Uncore C-box 4 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C4_PMON_BOX_FILTER                  EQU 0x00000D94 ; Uncore C-box 4 Perfmon Box Wide Filter (R/W) [Package]
MSR_C4_PMON_CTR0                        EQU 0x00000D96 ; Uncore C-box 4 Perfmon Counter 0 (R/W) [Package]
MSR_C4_PMON_CTR1                        EQU 0x00000D97 ; Uncore C-box 4 Perfmon Counter 1 (R/W) [Package]
MSR_C4_PMON_CTR2                        EQU 0x00000D98 ; Uncore C-box 4 Perfmon Counter 2 (R/W) [Package]
MSR_C4_PMON_CTR3                        EQU 0x00000D99 ; Uncore C-box 4 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 5 Extended PMON MSRs (0xDA0 Range)
; ------------------------------------------------------------------------------
MSR_C5_PMON_BOX_CTL                     EQU 0x00000DA4 ; Uncore C-box 5 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C5_PMON_EVNTSEL0                    EQU 0x00000DB0 ; Uncore C-box 5 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C5_PMON_EVNTSEL1                    EQU 0x00000DB1 ; Uncore C-box 5 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C5_PMON_EVNTSEL2                    EQU 0x00000DB2 ; Uncore C-box 5 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C5_PMON_EVNTSEL3                    EQU 0x00000DB3 ; Uncore C-box 5 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C5_PMON_BOX_FILTER                  EQU 0x00000DB4 ; Uncore C-box 5 Perfmon Box Wide Filter (R/W) [Package]
MSR_C5_PMON_CTR0                        EQU 0x00000DB6 ; Uncore C-box 5 Perfmon Counter 0 (R/W) [Package]
MSR_C5_PMON_CTR1                        EQU 0x00000DB7 ; Uncore C-box 5 Perfmon Counter 1 (R/W) [Package]
MSR_C5_PMON_CTR2                        EQU 0x00000DB8 ; Uncore C-box 5 Perfmon Counter 2 (R/W) [Package]
MSR_C5_PMON_CTR3                        EQU 0x00000DB9 ; Uncore C-box 5 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 6 Extended PMON MSRs (0xDC0 Range)
; ------------------------------------------------------------------------------
MSR_C6_PMON_BOX_CTL                     EQU 0x00000DC4 ; Uncore C-box 6 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C6_PMON_EVNTSEL0                    EQU 0x00000DD0 ; Uncore C-box 6 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C6_PMON_EVNTSEL1                    EQU 0x00000DD1 ; Uncore C-box 6 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C6_PMON_EVNTSEL2                    EQU 0x00000DD2 ; Uncore C-box 6 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C6_PMON_EVNTSEL3                    EQU 0x00000DD3 ; Uncore C-box 6 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C6_PMON_BOX_FILTER                  EQU 0x00000DD4 ; Uncore C-box 6 Perfmon Box Wide Filter (R/W) [Package]
MSR_C6_PMON_CTR0                        EQU 0x00000DD6 ; Uncore C-box 6 Perfmon Counter 0 (R/W) [Package]
MSR_C6_PMON_CTR1                        EQU 0x00000DD7 ; Uncore C-box 6 Perfmon Counter 1 (R/W) [Package]
MSR_C6_PMON_CTR2                        EQU 0x00000DD8 ; Uncore C-box 6 Perfmon Counter 2 (R/W) [Package]
MSR_C6_PMON_CTR3                        EQU 0x00000DD9 ; Uncore C-box 6 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 7 Extended PMON MSRs (0xDE0 Range)
; ------------------------------------------------------------------------------
MSR_C7_PMON_BOX_CTL                     EQU 0x00000DE4 ; Uncore C-box 7 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C7_PMON_EVNTSEL0                    EQU 0x00000DF0 ; Uncore C-box 7 Perfmon Event Select for Counter 0 (R/W) [Package]
MSR_C7_PMON_EVNTSEL1                    EQU 0x00000DF1 ; Uncore C-box 7 Perfmon Event Select for Counter 1 (R/W) [Package]
MSR_C7_PMON_EVNTSEL2                    EQU 0x00000DF2 ; Uncore C-box 7 Perfmon Event Select for Counter 2 (R/W) [Package]
MSR_C7_PMON_EVNTSEL3                    EQU 0x00000DF3 ; Uncore C-box 7 Perfmon Event Select for Counter 3 (R/W) [Package]
MSR_C7_PMON_BOX_FILTER                  EQU 0x00000DF4 ; Uncore C-box 7 Perfmon Box Wide Filter (R/W) [Package]
MSR_C7_PMON_CTR0                        EQU 0x00000DF6 ; Uncore C-box 7 Perfmon Counter 0 (R/W) [Package]
MSR_C7_PMON_CTR1                        EQU 0x00000DF7 ; Uncore C-box 7 Perfmon Counter 1 (R/W) [Package]
MSR_C7_PMON_CTR2                        EQU 0x00000DF8 ; Uncore C-box 7 Perfmon Counter 2 (R/W) [Package]
MSR_C7_PMON_CTR3                        EQU 0x00000DF9 ; Uncore C-box 7 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore Perfmon Per-Socket Global Control & Box Status
; ------------------------------------------------------------------------------
MSR_PMON_GLOBAL_CTL                     EQU 0x00000C00 ; Uncore Perfmon Per-Socket Global Control (R/W) [Package]
MSR_PMON_GLOBAL_STATUS                  EQU 0x00000C01 ; Uncore Perfmon Per-Socket Global Status (R/O) [Package]
MSR_PMON_GLOBAL_CONFIG                  EQU 0x00000C06 ; Uncore Perfmon Per-Socket Global Configuration (R/W) [Package]
MSR_U_PMON_BOX_STATUS                   EQU 0x00000C15 ; Uncore U-box Perfmon U-Box Wide Status (R/O) [Package]
MSR_PCU_PMON_BOX_STATUS                 EQU 0x00000C35 ; Uncore PCU Perfmon Box Wide Status (R/O) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 0-7 Extended Box Wide Filter1 Registers
; ------------------------------------------------------------------------------
MSR_C0_PMON_BOX_FILTER1                 EQU 0x00000D1A ; Uncore C-Box 0 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C1_PMON_BOX_FILTER1                 EQU 0x00000D3A ; Uncore C-Box 1 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C2_PMON_BOX_FILTER1                 EQU 0x00000D5A ; Uncore C-Box 2 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C3_PMON_BOX_FILTER1                 EQU 0x00000D7A ; Uncore C-Box 3 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C4_PMON_BOX_FILTER1                 EQU 0x00000D9A ; Uncore C-Box 4 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C5_PMON_BOX_FILTER1                 EQU 0x00000DBA ; Uncore C-Box 5 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C6_PMON_BOX_FILTER1                 EQU 0x00000DDA ; Uncore C-Box 6 Perfmon Box Wide Filter1 (R/W) [Package]
MSR_C7_PMON_BOX_FILTER1                 EQU 0x00000DFA ; Uncore C-Box 7 Perfmon Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 8 Extended PMON MSRs (0xE00 Range)
; ------------------------------------------------------------------------------
MSR_C8_PMON_BOX_CTL                     EQU 0x00000E04 ; Uncore C-Box 8 Local Box Wide Control (R/W) [Package]
MSR_C8_PMON_EVNTSEL0                    EQU 0x00000E10 ; Uncore C-Box 8 Event Select Counter 0 (R/W) [Package]
MSR_C8_PMON_EVNTSEL1                    EQU 0x00000E11 ; Uncore C-Box 8 Event Select Counter 1 (R/W) [Package]
MSR_C8_PMON_EVNTSEL2                    EQU 0x00000E12 ; Uncore C-Box 8 Event Select Counter 2 (R/W) [Package]
MSR_C8_PMON_EVNTSEL3                    EQU 0x00000E13 ; Uncore C-Box 8 Event Select Counter 3 (R/W) [Package]
MSR_C8_PMON_BOX_FILTER                  EQU 0x00000E14 ; Uncore C-Box 8 Box Wide Filter (R/W) [Package]
MSR_C8_PMON_CTR0                        EQU 0x00000E16 ; Uncore C-Box 8 Performance Counter 0 (R/W) [Package]
MSR_C8_PMON_CTR1                        EQU 0x00000E17 ; Uncore C-Box 8 Performance Counter 1 (R/W) [Package]
MSR_C8_PMON_CTR2                        EQU 0x00000E18 ; Uncore C-Box 8 Performance Counter 2 (R/W) [Package]
MSR_C8_PMON_CTR3                        EQU 0x00000E19 ; Uncore C-Box 8 Performance Counter 3 (R/W) [Package]
MSR_C8_PMON_BOX_FILTER1                 EQU 0x00000E1A ; Uncore C-Box 8 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 9 Extended PMON MSRs (0xE20 Range)
; ------------------------------------------------------------------------------
MSR_C9_PMON_BOX_CTL                     EQU 0x00000E24 ; Uncore C-Box 9 Local Box Wide Control (R/W) [Package]
MSR_C9_PMON_EVNTSEL0                    EQU 0x00000E30 ; Uncore C-Box 9 Event Select Counter 0 (R/W) [Package]
MSR_C9_PMON_EVNTSEL1                    EQU 0x00000E31 ; Uncore C-Box 9 Event Select Counter 1 (R/W) [Package]
MSR_C9_PMON_EVNTSEL2                    EQU 0x00000E32 ; Uncore C-Box 9 Event Select Counter 2 (R/W) [Package]
MSR_C9_PMON_EVNTSEL3                    EQU 0x00000E33 ; Uncore C-Box 9 Event Select Counter 3 (R/W) [Package]
MSR_C9_PMON_BOX_FILTER                  EQU 0x00000E34 ; Uncore C-Box 9 Box Wide Filter (R/W) [Package]
MSR_C9_PMON_CTR0                        EQU 0x00000E36 ; Uncore C-Box 9 Performance Counter 0 (R/W) [Package]
MSR_C9_PMON_CTR1                        EQU 0x00000E37 ; Uncore C-Box 9 Performance Counter 1 (R/W) [Package]
MSR_C9_PMON_CTR2                        EQU 0x00000E38 ; Uncore C-Box 9 Performance Counter 2 (R/W) [Package]
MSR_C9_PMON_CTR3                        EQU 0x00000E39 ; Uncore C-Box 9 Performance Counter 3 (R/W) [Package]
MSR_C9_PMON_BOX_FILTER1                 EQU 0x00000E3A ; Uncore C-Box 9 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 10 Extended PMON MSRs (0xE40 Range)
; ------------------------------------------------------------------------------
MSR_C10_PMON_BOX_CTL                    EQU 0x00000E44 ; Uncore C-Box 10 Local Box Wide Control (R/W) [Package]
MSR_C10_PMON_EVNTSEL0                   EQU 0x00000E50 ; Uncore C-Box 10 Event Select Counter 0 (R/W) [Package]
MSR_C10_PMON_EVNTSEL1                   EQU 0x00000E51 ; Uncore C-Box 10 Event Select Counter 1 (R/W) [Package]
MSR_C10_PMON_EVNTSEL2                   EQU 0x00000E52 ; Uncore C-Box 10 Event Select Counter 2 (R/W) [Package]
MSR_C10_PMON_EVNTSEL3                   EQU 0x00000E53 ; Uncore C-Box 10 Event Select Counter 3 (R/W) [Package]
MSR_C10_PMON_BOX_FILTER                 EQU 0x00000E54 ; Uncore C-Box 10 Box Wide Filter (R/W) [Package]
MSR_C10_PMON_CTR0                       EQU 0x00000E56 ; Uncore C-Box 10 Performance Counter 0 (R/W) [Package]
MSR_C10_PMON_CTR1                       EQU 0x00000E57 ; Uncore C-Box 10 Performance Counter 1 (R/W) [Package]
MSR_C10_PMON_CTR2                       EQU 0x00000E58 ; Uncore C-Box 10 Performance Counter 2 (R/W) [Package]
MSR_C10_PMON_CTR3                       EQU 0x00000E59 ; Uncore C-Box 10 Performance Counter 3 (R/W) [Package]
MSR_C10_PMON_BOX_FILTER1                EQU 0x00000E5A ; Uncore C-Box 10 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 11 Extended PMON MSRs (0xE60 Range)
; ------------------------------------------------------------------------------
MSR_C11_PMON_BOX_CTL                    EQU 0x00000E64 ; Uncore C-Box 11 Local Box Wide Control (R/W) [Package]
MSR_C11_PMON_EVNTSEL0                   EQU 0x00000E70 ; Uncore C-Box 11 Event Select Counter 0 (R/W) [Package]
MSR_C11_PMON_EVNTSEL1                   EQU 0x00000E71 ; Uncore C-Box 11 Event Select Counter 1 (R/W) [Package]
MSR_C11_PMON_EVNTSEL2                   EQU 0x00000E72 ; Uncore C-Box 11 Event Select Counter 2 (R/W) [Package]
MSR_C11_PMON_EVNTSEL3                   EQU 0x00000E73 ; Uncore C-Box 11 Event Select Counter 3 (R/W) [Package]
MSR_C11_PMON_BOX_FILTER                 EQU 0x00000E74 ; Uncore C-Box 11 Box Wide Filter (R/W) [Package]
MSR_C11_PMON_CTR0                       EQU 0x00000E76 ; Uncore C-Box 11 Performance Counter 0 (R/W) [Package]
MSR_C11_PMON_CTR1                       EQU 0x00000E77 ; Uncore C-Box 11 Performance Counter 1 (R/W) [Package]
MSR_C11_PMON_CTR2                       EQU 0x00000E78 ; Uncore C-Box 11 Performance Counter 2 (R/W) [Package]
MSR_C11_PMON_CTR3                       EQU 0x00000E79 ; Uncore C-Box 11 Performance Counter 3 (R/W) [Package]
MSR_C11_PMON_BOX_FILTER1                EQU 0x00000E7A ; Uncore C-Box 11 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 12 Extended PMON MSRs (0xE80 Range)
; ------------------------------------------------------------------------------
MSR_C12_PMON_BOX_CTL                    EQU 0x00000E84 ; Uncore C-Box 12 Local Box Wide Control (R/W) [Package]
MSR_C12_PMON_EVNTSEL0                   EQU 0x00000E90 ; Uncore C-Box 12 Event Select Counter 0 (R/W) [Package]
MSR_C12_PMON_EVNTSEL1                   EQU 0x00000E91 ; Uncore C-Box 12 Event Select Counter 1 (R/W) [Package]
MSR_C12_PMON_EVNTSEL2                   EQU 0x00000E92 ; Uncore C-Box 12 Event Select Counter 2 (R/W) [Package]
MSR_C12_PMON_EVNTSEL3                   EQU 0x00000E93 ; Uncore C-Box 12 Event Select Counter 3 (R/W) [Package]
MSR_C12_PMON_BOX_FILTER                 EQU 0x00000E94 ; Uncore C-Box 12 Box Wide Filter (R/W) [Package]
MSR_C12_PMON_CTR0                       EQU 0x00000E96 ; Uncore C-Box 12 Performance Counter 0 (R/W) [Package]
MSR_C12_PMON_CTR1                       EQU 0x00000E97 ; Uncore C-Box 12 Performance Counter 1 (R/W) [Package]
MSR_C12_PMON_CTR2                       EQU 0x00000E98 ; Uncore C-Box 12 Performance Counter 2 (R/W) [Package]
MSR_C12_PMON_CTR3                       EQU 0x00000E99 ; Uncore C-Box 12 Performance Counter 3 (R/W) [Package]
MSR_C12_PMON_BOX_FILTER1                EQU 0x00000E9A ; Uncore C-Box 12 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 13 Extended PMON MSRs (0xEA0 Range)
; ------------------------------------------------------------------------------
MSR_C13_PMON_BOX_CTL                    EQU 0x00000EA4 ; Uncore C-Box 13 Local Box Wide Control (R/W) [Package]
MSR_C13_PMON_EVNTSEL0                   EQU 0x00000EB0 ; Uncore C-Box 13 Event Select Counter 0 (R/W) [Package]
MSR_C13_PMON_EVNTSEL1                   EQU 0x00000EB1 ; Uncore C-Box 13 Event Select Counter 1 (R/W) [Package]
MSR_C13_PMON_EVNTSEL2                   EQU 0x00000EB2 ; Uncore C-Box 13 Event Select Counter 2 (R/W) [Package]
MSR_C13_PMON_EVNTSEL3                   EQU 0x00000EB3 ; Uncore C-Box 13 Event Select Counter 3 (R/W) [Package]
MSR_C13_PMON_BOX_FILTER                 EQU 0x00000EB4 ; Uncore C-Box 13 Box Wide Filter (R/W) [Package]
MSR_C13_PMON_CTR0                       EQU 0x00000EB6 ; Uncore C-Box 13 Performance Counter 0 (R/W) [Package]
MSR_C13_PMON_CTR1                       EQU 0x00000EB7 ; Uncore C-Box 13 Performance Counter 1 (R/W) [Package]
MSR_C13_PMON_CTR2                       EQU 0x00000EB8 ; Uncore C-Box 13 Performance Counter 2 (R/W) [Package]
MSR_C13_PMON_CTR3                       EQU 0x00000EB9 ; Uncore C-Box 13 Performance Counter 3 (R/W) [Package]
MSR_C13_PMON_BOX_FILTER1                EQU 0x00000EBA ; Uncore C-Box 13 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 14 Extended PMON MSRs (0xEC0 Range)
; ------------------------------------------------------------------------------
MSR_C14_PMON_BOX_CTL                    EQU 0x00000EC4 ; Uncore C-Box 14 Local Box Wide Control (R/W) [Package]
MSR_C14_PMON_EVNTSEL0                   EQU 0x00000ED0 ; Uncore C-Box 14 Event Select Counter 0 (R/W) [Package]
MSR_C14_PMON_EVNTSEL1                   EQU 0x00000ED1 ; Uncore C-Box 14 Event Select Counter 1 (R/W) [Package]
MSR_C14_PMON_EVNTSEL2                   EQU 0x00000ED2 ; Uncore C-Box 14 Event Select Counter 2 (R/W) [Package]
MSR_C14_PMON_EVNTSEL3                   EQU 0x00000ED3 ; Uncore C-Box 14 Event Select Counter 3 (R/W) [Package]
MSR_C14_PMON_BOX_FILTER                 EQU 0x00000ED4 ; Uncore C-Box 14 Box Wide Filter (R/W) [Package]
MSR_C14_PMON_CTR0                       EQU 0x00000ED6 ; Uncore C-Box 14 Performance Counter 0 (R/W) [Package]
MSR_C14_PMON_CTR1                       EQU 0x00000ED7 ; Uncore C-Box 14 Performance Counter 1 (R/W) [Package]
MSR_C14_PMON_CTR2                       EQU 0x00000ED8 ; Uncore C-Box 14 Performance Counter 2 (R/W) [Package]
MSR_C14_PMON_CTR3                       EQU 0x00000ED9 ; Uncore C-Box 14 Performance Counter 3 (R/W) [Package]
MSR_C14_PMON_BOX_FILTER1                EQU 0x00000EDA ; Uncore C-Box 14 Box Wide Filter1 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Architectural Performance Event Select MSRs (With TSX Filtering)
; ------------------------------------------------------------------------------
IA32_PERFEVTSEL0                        EQU 0x00000186 ; Performance Event Select for Counter 0 (R/W) [Thread]
IA32_PERFEVTSEL1                        EQU 0x00000187 ; Performance Event Select for Counter 1 (R/W) [Thread]
IA32_PERFEVTSEL2                        EQU 0x00000188 ; Performance Event Select for Counter 2 (R/W) [Thread]
IA32_PERFEVTSEL3                        EQU 0x00000189 ; Performance Event Select for Counter 3 (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Uncore PMU Global Control, Fixed Counters & C-Box Config
; ------------------------------------------------------------------------------
MSR_UNC_PERF_GLOBAL_CTRL                EQU 0x00000391 ; Uncore PMU Global Control Register (R/W) [Package]
MSR_UNC_PERF_GLOBAL_STATUS              EQU 0x00000392 ; Uncore PMU Main Status Register (R/O) [Package]
MSR_UNC_PERF_FIXED_CTRL                 EQU 0x00000394 ; Uncore Fixed Counter Control (R/W) [Package]
MSR_UNC_PERF_FIXED_CTR                  EQU 0x00000395 ; Uncore Fixed Counter Register (R/W) [Package]
MSR_UNC_CBO_CONFIG                      EQU 0x00000396 ; Uncore C-Box Configuration Information (R/O) [Package]

; ------------------------------------------------------------------------------
; SECTION: Intel Resource Director Technology (RDT) & Cache Monitoring (CMT)
; ------------------------------------------------------------------------------
IA32_QM_EVTSEL                          EQU 0x00000C8D ; Quality Monitoring Event Select Register (R/W) [Thread]
IA32_QM_CTR                             EQU 0x00000C8E ; Quality Monitoring Counter Register (R/O) [Thread]
IA32_PQR_ASSOC                          EQU 0x00000C8F ; Resource Association Register / RMID Assignment (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Uncore SBo (System Interconnect Box 0-3) Performance Monitoring MSRs
; ------------------------------------------------------------------------------
; SBo Bank 0
MSR_S0_PMON_BOX_CTL                     EQU 0x00000720 ; Uncore SBo 0 Perfmon Box-Wide Control (R/W) [Package]
MSR_S0_PMON_EVNTSEL0                    EQU 0x00000721 ; Uncore SBo 0 Perfmon Event Select Counter 0 (R/W) [Package]
MSR_S0_PMON_EVNTSEL1                    EQU 0x00000722 ; Uncore SBo 0 Perfmon Event Select Counter 1 (R/W) [Package]
MSR_S0_PMON_EVNTSEL2                    EQU 0x00000723 ; Uncore SBo 0 Perfmon Event Select Counter 2 (R/W) [Package]
MSR_S0_PMON_EVNTSEL3                    EQU 0x00000724 ; Uncore SBo 0 Perfmon Event Select Counter 3 (R/W) [Package]
MSR_S0_PMON_BOX_FILTER                  EQU 0x00000725 ; Uncore SBo 0 Perfmon Box-Wide Filter (R/W) [Package]
MSR_S0_PMON_CTR0                        EQU 0x00000726 ; Uncore SBo 0 Perfmon Counter 0 (R/W) [Package]
MSR_S0_PMON_CTR1                        EQU 0x00000727 ; Uncore SBo 0 Perfmon Counter 1 (R/W) [Package]
MSR_S0_PMON_CTR2                        EQU 0x00000728 ; Uncore SBo 0 Perfmon Counter 2 (R/W) [Package]
MSR_S0_PMON_CTR3                        EQU 0x00000729 ; Uncore SBo 0 Perfmon Counter 3 (R/W) [Package]

; SBo Bank 1
MSR_S1_PMON_BOX_CTL                     EQU 0x0000072A ; Uncore SBo 1 Perfmon Box-Wide Control (R/W) [Package]
MSR_S1_PMON_EVNTSEL0                    EQU 0x0000072B ; Uncore SBo 1 Perfmon Event Select Counter 0 (R/W) [Package]
MSR_S1_PMON_EVNTSEL1                    EQU 0x0000072C ; Uncore SBo 1 Perfmon Event Select Counter 1 (R/W) [Package]
MSR_S1_PMON_EVNTSEL2                    EQU 0x0000072D ; Uncore SBo 1 Perfmon Event Select Counter 2 (R/W) [Package]
MSR_S1_PMON_EVNTSEL3                    EQU 0x0000072E ; Uncore SBo 1 Perfmon Event Select Counter 3 (R/W) [Package]
MSR_S1_PMON_BOX_FILTER                  EQU 0x0000072F ; Uncore SBo 1 Perfmon Box-Wide Filter (R/W) [Package]
MSR_S1_PMON_CTR0                        EQU 0x00000730 ; Uncore SBo 1 Perfmon Counter 0 (R/W) [Package]
MSR_S1_PMON_CTR1                        EQU 0x00000731 ; Uncore SBo 1 Perfmon Counter 1 (R/W) [Package]
MSR_S1_PMON_CTR2                        EQU 0x00000732 ; Uncore SBo 1 Perfmon Counter 2 (R/W) [Package]
MSR_S1_PMON_CTR3                        EQU 0x00000733 ; Uncore SBo 1 Perfmon Counter 3 (R/W) [Package]

; SBo Bank 2
MSR_S2_PMON_BOX_CTL                     EQU 0x00000734 ; Uncore SBo 2 Perfmon Box-Wide Control (R/W) [Package]
MSR_S2_PMON_EVNTSEL0                    EQU 0x00000735 ; Uncore SBo 2 Perfmon Event Select Counter 0 (R/W) [Package]
MSR_S2_PMON_EVNTSEL1                    EQU 0x00000736 ; Uncore SBo 2 Perfmon Event Select Counter 1 (R/W) [Package]
MSR_S2_PMON_EVNTSEL2                    EQU 0x00000737 ; Uncore SBo 2 Perfmon Event Select Counter 2 (R/W) [Package]
MSR_S2_PMON_EVNTSEL3                    EQU 0x00000738 ; Uncore SBo 2 Perfmon Event Select Counter 3 (R/W) [Package]
MSR_S2_PMON_BOX_FILTER                  EQU 0x00000739 ; Uncore SBo 2 Perfmon Box-Wide Filter (R/W) [Package]
MSR_S2_PMON_CTR0                        EQU 0x0000073A ; Uncore SBo 2 Perfmon Counter 0 (R/W) [Package]
MSR_S2_PMON_CTR1                        EQU 0x0000073B ; Uncore SBo 2 Perfmon Counter 1 (R/W) [Package]
MSR_S2_PMON_CTR2                        EQU 0x0000073C ; Uncore SBo 2 Perfmon Counter 2 (R/W) [Package]
MSR_S2_PMON_CTR3                        EQU 0x0000073D ; Uncore SBo 2 Perfmon Counter 3 (R/W) [Package]

; SBo Bank 3
MSR_S3_PMON_BOX_CTL                     EQU 0x0000073E ; Uncore SBo 3 Perfmon Box-Wide Control (R/W) [Package]
MSR_S3_PMON_EVNTSEL0                    EQU 0x0000073F ; Uncore SBo 3 Perfmon Event Select Counter 0 (R/W) [Package]
MSR_S3_PMON_EVNTSEL1                    EQU 0x00000740 ; Uncore SBo 3 Perfmon Event Select Counter 1 (R/W) [Package]
MSR_S3_PMON_EVNTSEL2                    EQU 0x00000741 ; Uncore SBo 3 Perfmon Event Select Counter 2 (R/W) [Package]
MSR_S3_PMON_EVNTSEL3                    EQU 0x00000742 ; Uncore SBo 3 Perfmon Event Select Counter 3 (R/W) [Package]
MSR_S3_PMON_BOX_FILTER                  EQU 0x00000743 ; Uncore SBo 3 Perfmon Box-Wide Filter (R/W) [Package]
MSR_S3_PMON_CTR0                        EQU 0x00000744 ; Uncore SBo 3 Perfmon Counter 0 (R/W) [Package]
MSR_S3_PMON_CTR1                        EQU 0x00000745 ; Uncore SBo 3 Perfmon Counter 1 (R/W) [Package]
MSR_S3_PMON_CTR2                        EQU 0x00000746 ; Uncore SBo 3 Perfmon Counter 2 (R/W) [Package]
MSR_S3_PMON_CTR3                        EQU 0x00000747 ; Uncore SBo 3 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 15 Extended PMON MSRs (0xEF0 Range)
; ------------------------------------------------------------------------------
MSR_C15_PMON_BOX_CTL                    EQU 0x00000EF0 ; Uncore C-Box 15 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C15_PMON_EVNTSEL0                   EQU 0x00000EF1 ; Uncore C-Box 15 Event Select Counter 0 (R/W) [Package]
MSR_C15_PMON_EVNTSEL1                   EQU 0x00000EF2 ; Uncore C-Box 15 Event Select Counter 1 (R/W) [Package]
MSR_C15_PMON_EVNTSEL2                   EQU 0x00000EF3 ; Uncore C-Box 15 Event Select Counter 2 (R/W) [Package]
MSR_C15_PMON_EVNTSEL3                   EQU 0x00000EF4 ; Uncore C-Box 15 Event Select Counter 3 (R/W) [Package]
MSR_C15_PMON_BOX_FILTER0                EQU 0x00000EF5 ; Uncore C-Box 15 Perfmon Box Wide Filter 0 (R/W) [Package]
MSR_C15_PMON_BOX_FILTER1                EQU 0x00000EF6 ; Uncore C-Box 15 Perfmon Box Wide Filter 1 (R/W) [Package]
MSR_C15_PMON_BOX_STATUS                 EQU 0x00000EF7 ; Uncore C-Box 15 Perfmon Box Wide Status (R/O) [Package]
MSR_C15_PMON_CTR0                       EQU 0x00000EF8 ; Uncore C-Box 15 Perfmon Counter 0 (R/W) [Package]
MSR_C15_PMON_CTR1                       EQU 0x00000EF9 ; Uncore C-Box 15 Perfmon Counter 1 (R/W) [Package]
MSR_C15_PMON_CTR2                       EQU 0x00000EFA ; Uncore C-Box 15 Perfmon Counter 2 (R/W) [Package]
MSR_C15_PMON_CTR3                       EQU 0x00000EFB ; Uncore C-Box 15 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 16 Extended PMON MSRs (0xF00 Range)
; ------------------------------------------------------------------------------
MSR_C16_PMON_BOX_CTL                    EQU 0x00000F00 ; Uncore C-Box 16 Perfmon Local Box Wide Control (R/W) [Package]
MSR_C16_PMON_EVNTSEL0                   EQU 0x00000F01 ; Uncore C-Box 16 Event Select Counter 0 (R/W) [Package]
MSR_C16_PMON_EVNTSEL1                   EQU 0x00000F02 ; Uncore C-Box 16 Event Select Counter 1 (R/W) [Package]
MSR_C16_PMON_EVNTSEL2                   EQU 0x00000F03 ; Uncore C-Box 16 Event Select Counter 2 (R/W) [Package]
MSR_C16_PMON_EVNTSEL3                   EQU 0x00000F04 ; Uncore C-Box 16 Event Select Counter 3 (R/W) [Package]
MSR_C16_PMON_BOX_FILTER0                EQU 0x00000F05 ; Uncore C-Box 16 Perfmon Box Wide Filter 0 (R/W) [Package]
MSR_C16_PMON_BOX_FILTER1                EQU 0x00000F06 ; Uncore C-Box 16 Perfmon Box Wide Filter 1 (R/W) [Package]
MSR_C16_PMON_BOX_STATUS                 EQU 0x00000F07 ; Uncore C-Box 16 Perfmon Box Wide Status (R/O) [Package]
MSR_C16_PMON_CTR0                       EQU 0x00000F08 ; Uncore C-Box 16 Perfmon Counter 0 (R/W) [Package]
MSR_C16_PMON_CTR1                       EQU 0x00000F09 ; Uncore C-Box 16 Perfmon Counter 1 (R/W) [Package]
MSR_C16_PMON_CTR2                       EQU 0x00000F0A ; Uncore C-Box 16 Perfmon Counter 2 (R/W) [Package]
MSR_C16_PMON_CTR3                       EQU 0x00000F0B ; Uncore C-Box 16 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore C-Box 17 Extended PMON MSRs (0xF10 Range)
; ------------------------------------------------------------------------------
MSR_C17_PMON_BOX_CTL                    EQU 0x00000F10 ; Uncore C-Box 17 Perfmon Box-Wide Control (R/W) [Package]
MSR_C17_PMON_EVNTSEL0                   EQU 0x00000F11 ; Uncore C-Box 17 Event Select Counter 0 (R/W) [Package]
MSR_C17_PMON_EVNTSEL1                   EQU 0x00000F12 ; Uncore C-Box 17 Event Select Counter 1 (R/W) [Package]
MSR_C17_PMON_EVNTSEL2                   EQU 0x00000F13 ; Uncore C-Box 17 Event Select Counter 2 (R/W) [Package]
MSR_C17_PMON_EVNTSEL3                   EQU 0x00000F14 ; Uncore C-Box 17 Event Select Counter 3 (R/W) [Package]
MSR_C17_PMON_BOX_FILTER0                EQU 0x00000F15 ; Uncore C-Box 17 Perfmon Box Wide Filter 0 (R/W) [Package]
MSR_C17_PMON_BOX_FILTER1                EQU 0x00000F16 ; Uncore C-Box 17 Perfmon Box Wide Filter 1 (R/W) [Package]
MSR_C17_PMON_BOX_STATUS                 EQU 0x00000F17 ; Uncore C-Box 17 Perfmon Box Wide Status (R/O) [Package]
MSR_C17_PMON_CTR0                       EQU 0x00000F18 ; Uncore C-Box 17 Perfmon Counter 0 (R/W) [Package]
MSR_C17_PMON_CTR1                       EQU 0x00000F19 ; Uncore C-Box 17 Perfmon Counter 1 (R/W) [Package]
MSR_C17_PMON_CTR2                       EQU 0x00000F1A ; Uncore C-Box 17 Perfmon Counter 2 (R/W) [Package]
MSR_C17_PMON_CTR3                       EQU 0x00000F1B ; Uncore C-Box 17 Perfmon Counter 3 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Intel Resource Director Technology (RDT) L3 Cache QOS Masks (CAT)
; ------------------------------------------------------------------------------
IA32_L3_QOS_MASK_0                      EQU 0x00000C90 ; L3 Class Of Service Mask - COS 0 (R/W) [Package]
IA32_L3_QOS_MASK_1                      EQU 0x00000C91 ; L3 Class Of Service Mask - COS 1 (R/W) [Package]
IA32_L3_QOS_MASK_2                      EQU 0x00000C92 ; L3 Class Of Service Mask - COS 2 (R/W) [Package]
IA32_L3_QOS_MASK_3                      EQU 0x00000C93 ; L3 Class Of Service Mask - COS 3 (R/W) [Package]
IA32_L3_QOS_MASK_4                      EQU 0x00000C94 ; L3 Class Of Service Mask - COS 4 (R/W) [Package]
IA32_L3_QOS_MASK_5                      EQU 0x00000C95 ; L3 Class Of Service Mask - COS 5 (R/W) [Package]
IA32_L3_QOS_MASK_6                      EQU 0x00000C96 ; L3 Class Of Service Mask - COS 6 (R/W) [Package]
IA32_L3_QOS_MASK_7                      EQU 0x00000C97 ; L3 Class Of Service Mask - COS 7 (R/W) [Package]
IA32_L3_QOS_MASK_8                      EQU 0x00000C98 ; L3 Class Of Service Mask - COS 8 (R/W) [Package]
IA32_L3_QOS_MASK_9                      EQU 0x00000C99 ; L3 Class Of Service Mask - COS 9 (R/W) [Package]
IA32_L3_QOS_MASK_10                     EQU 0x00000C9A ; L3 Class Of Service Mask - COS 10 (R/W) [Package]
IA32_L3_QOS_MASK_11                     EQU 0x00000C9B ; L3 Class Of Service Mask - COS 11 (R/W) [Package]
IA32_L3_QOS_MASK_12                     EQU 0x00000C9C ; L3 Class Of Service Mask - COS 12 (R/W) [Package]
IA32_L3_QOS_MASK_13                     EQU 0x00000C9D ; L3 Class Of Service Mask - COS 13 (R/W) [Package]
IA32_L3_QOS_MASK_14                     EQU 0x00000C9E ; L3 Class Of Service Mask - COS 14 (R/W) [Package]
IA32_L3_QOS_MASK_15                     EQU 0x00000C9F ; L3 Class Of Service Mask - COS 15 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Global PMU Reset & PEBS Frontend Event Select
; ------------------------------------------------------------------------------
MSR_PEBS_FRONTEND                       EQU 0x000003F7 ; FrontEnd Precise Event Condition Select (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Top-Down Perf Metrics, Fast Uncore MSRs & L2 Cache QOS (CAT)
; ------------------------------------------------------------------------------
IA32_FIXED_CTR3                         EQU 0x0000030C ; Fixed-Function Performance Counter 3 (Top-Down) (R/W) [Thread]
MSR_PERF_METRICS                        EQU 0x00000329 ; Raw Hardware Pipeline Execution Metrics (R/W) [Thread]
MSR_PEBS_DATA_CFG                       EQU 0x000003F2 ; Precise Event Based Sampling Record Format (R/W) [Thread]
MSR_FAST_UNCORE_MSRS_CTL                EQU 0x00000657 ; High-Speed Low-Overhead MSR Reading Pipeline (R/W) [Package]
MSR_FAST_UNCORE_MSRS_STATUS             EQU 0x00000658 ; Execution Status of Post-Write Fast Operations (R/O) [Package]
MSR_FAST_UNCORE_MSRS_CAPABILITY         EQU 0x0000065F ; Hardware Capability Map for Fast MSR Access (R/O) [Package]
IA32_L2_QOS_CFG                         EQU 0x00000C82 ; Level 2 Cache Allocation Quality of Service Config (R/W) [Package]
IA32_L2_QOS_MASK_0                      EQU 0x00000D10 ; MLC (L2) Class Of Service Mask 0 (R/W) [Package]
IA32_L2_QOS_MASK_1                      EQU 0x00000D11 ; MLC (L2) Class Of Service Mask 1 (R/W) [Package]
IA32_L2_QOS_MASK_2                      EQU 0x00000D12 ; MLC (L2) Class Of Service Mask 2 (R/W) [Package]
IA32_L2_QOS_MASK_3                      EQU 0x00000D13 ; MLC (L2) Class Of Service Mask 3 (R/W) [Package]
IA32_L2_QOS_MASK_4                      EQU 0x00000D14 ; MLC (L2) Class Of Service Mask 4 (R/W) [Package]
IA32_L2_QOS_MASK_5                      EQU 0x00000D15 ; MLC (L2) Class Of Service Mask 5 (R/W) [Package]
IA32_L2_QOS_MASK_6                      EQU 0x00000D16 ; MLC (L2) Class Of Service Mask 6 (R/W) [Package]
IA32_L2_QOS_MASK_7                      EQU 0x00000D17 ; MLC (L2) Class Of Service Mask 7 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Extended Performance Event Select MSRs (Counters 6-7)
; ------------------------------------------------------------------------------
IA32_PERFEVTSEL6                        EQU 0x0000018C ; Performance Counter 6 Event Selector (R/W) [Thread]
IA32_PERFEVTSEL7                        EQU 0x0000018D ; Performance Counter 7 Event Selector (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Extended L2 Cache QOS Masks (8-15) & PMU Counter Reload MSRs
; ------------------------------------------------------------------------------
IA32_L2_QOS_MASK_8                      EQU 0x00000D18 ; MLC (L2) Class Of Service Mask 8 (R/W) [Package]
IA32_L2_QOS_MASK_9                      EQU 0x00000D19 ; MLC (L2) Class Of Service Mask 9 (R/W) [Package]
IA32_L2_QOS_MASK_10                     EQU 0x00000D1A ; MLC (L2) Class Of Service Mask 10 (R/W) [Package]
IA32_L2_QOS_MASK_11                     EQU 0x00000D1B ; MLC (L2) Class Of Service Mask 11 (R/W) [Package]
IA32_L2_QOS_MASK_12                     EQU 0x00000D1C ; MLC (L2) Class Of Service Mask 12 (R/W) [Package]
IA32_L2_QOS_MASK_13                     EQU 0x00000D1D ; MLC (L2) Class Of Service Mask 13 (R/W) [Package]
IA32_L2_QOS_MASK_14                     EQU 0x00000D1E ; MLC (L2) Class Of Service Mask 14 (R/W) [Package]
IA32_L2_QOS_MASK_15                     EQU 0x00000D1F ; MLC (L2) Class Of Service Mask 15 (R/W) [Package]

MSR_RELOAD_FIXED_CTR0                   EQU 0x00001309 ; Reload Value for IA32_FIXED_CTR0 (R/W) [Thread]
MSR_RELOAD_FIXED_CTR1                   EQU 0x0000130A ; Reload Value for IA32_FIXED_CTR1 (R/W) [Thread]
MSR_RELOAD_FIXED_CTR2                   EQU 0x0000130B ; Reload Value for IA32_FIXED_CTR2 (R/W) [Thread]
MSR_RELOAD_PMC0                         EQU 0x000014C1 ; Reload Value for IA32_PMC0 (R/W) [Thread]
MSR_RELOAD_PMC1                         EQU 0x000014C2 ; Reload Value for IA32_PMC1 (R/W) [Thread]
MSR_RELOAD_PMC2                         EQU 0x000014C3 ; Reload Value for IA32_PMC2 (R/W) [Thread]
MSR_RELOAD_PMC3                         EQU 0x000014C4 ; Reload Value for IA32_PMC3 (R/W) [Thread]
MSR_RELOAD_PMC4                         EQU 0x000014C5 ; Reload Value for IA32_PMC4 (R/W) [Thread]
MSR_RELOAD_PMC5                         EQU 0x000014C6 ; Reload Value for IA32_PMC5 (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Uncore Arbiter Unit Multi-Device (Arb 0 & 1) Performance MSRs
; ------------------------------------------------------------------------------
; Arb Unit 0
MSR_UNC_ARB_0_PERFEVTSEL0               EQU 0x00002FD0 ; Uncore Arb Unit 0, Counter 0 Event Select (R/W)
MSR_UNC_ARB_0_PERFEVTSEL1               EQU 0x00002FD1 ; Uncore Arb Unit 0, Counter 1 Event Select (R/W)
MSR_UNC_ARB_0_PERFCTR0                  EQU 0x00002FD2 ; Uncore Arb Unit 0, Performance Counter 0 (R/W)
MSR_UNC_ARB_0_PERFCTR1                  EQU 0x00002FD3 ; Uncore Arb Unit 0, Performance Counter 1 (R/W)
MSR_UNC_ARB_0_PERF_STATUS               EQU 0x00002FD4 ; Uncore Arb Unit 0, Performance Status (R/O)
MSR_UNC_ARB_0_PERF_CTRL                 EQU 0x00002FD5 ; Uncore Arb Unit 0, Performance Control (R/W)

; Arb Unit 1
MSR_UNC_ARB_1_PERFEVTSEL0               EQU 0x00002FD8 ; Uncore Arb Unit 1, Counter 0 Event Select (R/W)
MSR_UNC_ARB_1_PERFEVTSEL1               EQU 0x00002FD9 ; Uncore Arb Unit 1, Counter 1 Event Select (R/W)
MSR_UNC_ARB_1_PERFCTR0                  EQU 0x00002FDA ; Uncore Arb Unit 1, Performance Counter 0 (R/W)
MSR_UNC_ARB_1_PERFCTR1                  EQU 0x00002FDB ; Uncore Arb Unit 1, Performance Counter 1 (R/W)
MSR_UNC_ARB_1_PERF_STATUS               EQU 0x00002FDC ; Uncore Arb Unit 1, Performance Status (R/O)
MSR_UNC_ARB_1_PERF_CTRL                 EQU 0x00002FDD ; Uncore Arb Unit 1, Performance Control (R/W)

IA32_L3_QOS_CFG                         EQU 0x00000C81 ; Level 3 Cache Allocation Quality of Service Config (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Uncore B-Box 1 & W-Box Performance Monitoring MSRs
; ------------------------------------------------------------------------------
MSR_B1_PMON_EVNT_SEL0                   EQU 0x00000C70 ; Uncore B-Box 1 Perfmon Event Select 0 (R/W) [Package]
MSR_B1_PMON_CTR0                        EQU 0x00000C71 ; Uncore B-Box 1 Perfmon Counter 0 (R/W) [Package]
MSR_B1_PMON_EVNT_SEL1                   EQU 0x00000C72 ; Uncore B-Box 1 Perfmon Event Select 1 (R/W) [Package]
MSR_B1_PMON_CTR1                        EQU 0x00000C73 ; Uncore B-Box 1 Perfmon Counter 1 (R/W) [Package]
MSR_B1_PMON_EVNT_SEL2                   EQU 0x00000C74 ; Uncore B-Box 1 Perfmon Event Select 2 (R/W) [Package]
MSR_B1_PMON_CTR2                        EQU 0x00000C75 ; Uncore B-Box 1 Perfmon Counter 2 (R/W) [Package]
MSR_B1_PMON_EVNT_SEL3                   EQU 0x00000C76 ; Uncore B-Box 1 Perfmon Event Select 3 (R/W) [Package]
MSR_B1_PMON_CTR3                        EQU 0x00000C77 ; Uncore B-Box 1 Perfmon Counter 3 (R/W) [Package]
MSR_W_PMON_BOX_OVF_CTRL                 EQU 0x00000C82 ; Uncore W-Box Perfmon Box Overflow Control (R/W) [Package]





























































