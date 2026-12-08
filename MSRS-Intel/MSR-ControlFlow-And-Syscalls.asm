[bits 64]
; ==============================================================================
; Intel Control-Flow, Syscall Entry & Debug MSRs (MSR-ControlFlow-And-Syscalls.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Legacy SYSENTER & Fast SYSCALL Entry Points
; ------------------------------------------------------------------------------
IA32_SYSENTER_CS                        EQU 0x00000174 ; Legacy SYSENTER Code Selector
IA32_SYSENTER_ESP                       EQU 0x00000175 ; Legacy SYSENTER Stack Pointer
IA32_SYSENTER_EIP                       EQU 0x00000176 ; Legacy SYSENTER Instruction Pointer
IA32_STAR                               EQU 0xC0000081 ; SYSCALL/SYSRET Segment Selectors
IA32_LSTAR                              EQU 0xC0000082 ; 64-Bit SYSCALL Target RIP
IA32_CSTAR                              EQU 0xC0000083 ; Compatibility Mode SYSCALL Target
IA32_FMASK                              EQU 0xC0000084 ; SYSCALL RFLAGS Mask

; ------------------------------------------------------------------------------
; 2. Hardware Control-Flow Enforcement (CET), FRED & Debug Tracing
; ------------------------------------------------------------------------------
IA32_FRED_CONFIG                        EQU 0x000001D4 ; FRED Ring-0 Event Delivery Config
IA32_DEBUGCTL                           EQU 0x000001D9 ; Hardware Debug & Branch Trace Control
IA32_S_CET                              EQU 0x000006A2 ; Supervisor Control-Flow Enforcement (CET)
IA32_PL0_SSP                            EQU 0x000006A4 ; Ring-0 Shadow Stack Pointer
IA32_INTERRUPT_SSP_TABLE_ADDR           EQU 0x000006A8 ; CET Interrupt Shadow Stack Table

; ------------------------------------------------------------------------------
; SECTION: Last Branch Record (LBR), Exception Record (LER) & Debug MSRs
; ------------------------------------------------------------------------------
MSR_LBR_SELECT                          EQU 0x000001C8 ; Last Branch Record Filtering Select (R/W) [Thread]
MSR_LASTBRANCH_TOS                      EQU 0x000001C9 ; Last Branch Record Stack TOS (R/W) [Thread]
IA32_DEBUGCTL                           EQU 0x000001D9 ; Debug Control Register (R/W) [Thread]
MSR_LER_FROM_LIP                        EQU 0x000001DD ; Last Exception Record From Linear IP (R/W) [Thread]
MSR_LER_TO_LIP                          EQU 0x000001DE ; Last Exception Record To Linear IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Debug Store Save Area
; ------------------------------------------------------------------------------
IA32_DS_AREA                            EQU 0x00000600 ; Debug Store Save Area Base Address (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Last Branch Record (LBR) Stack - Source Pointers (FROM_IP)
; ------------------------------------------------------------------------------
MSR_LASTBRANCH_0_FROM_IP                EQU 0x00000680 ; Last Branch Record 0 From IP (R/W) [Thread]
MSR_LASTBRANCH_1_FROM_IP                EQU 0x00000681 ; Last Branch Record 1 From IP (R/W) [Thread]
MSR_LASTBRANCH_2_FROM_IP                EQU 0x00000682 ; Last Branch Record 2 From IP (R/W) [Thread]
MSR_LASTBRANCH_3_FROM_IP                EQU 0x00000683 ; Last Branch Record 3 From IP (R/W) [Thread]
MSR_LASTBRANCH_4_FROM_IP                EQU 0x00000684 ; Last Branch Record 4 From IP (R/W) [Thread]
MSR_LASTBRANCH_5_FROM_IP                EQU 0x00000685 ; Last Branch Record 5 From IP (R/W) [Thread]
MSR_LASTBRANCH_6_FROM_IP                EQU 0x00000686 ; Last Branch Record 6 From IP (R/W) [Thread]
MSR_LASTBRANCH_7_FROM_IP                EQU 0x00000687 ; Last Branch Record 7 From IP (R/W) [Thread]
MSR_LASTBRANCH_8_FROM_IP                EQU 0x00000688 ; Last Branch Record 8 From IP (R/W) [Thread]
MSR_LASTBRANCH_9_FROM_IP                EQU 0x00000689 ; Last Branch Record 9 From IP (R/W) [Thread]
MSR_LASTBRANCH_10_FROM_IP               EQU 0x0000068A ; Last Branch Record 10 From IP (R/W) [Thread]
MSR_LASTBRANCH_11_FROM_IP               EQU 0x0000068B ; Last Branch Record 11 From IP (R/W) [Thread]
MSR_LASTBRANCH_12_FROM_IP               EQU 0x0000068C ; Last Branch Record 12 From IP (R/W) [Thread]
MSR_LASTBRANCH_13_FROM_IP               EQU 0x0000068D ; Last Branch Record 13 From IP (R/W) [Thread]
MSR_LASTBRANCH_14_FROM_IP               EQU 0x0000068E ; Last Branch Record 14 From IP (R/W) [Thread]
MSR_LASTBRANCH_15_FROM_IP               EQU 0x0000068F ; Last Branch Record 15 From IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Last Branch Record (LBR) Stack - Destination Pointers (TO_IP)
; ------------------------------------------------------------------------------
MSR_LASTBRANCH_0_TO_IP                  EQU 0x000006C0 ; Last Branch Record 0 To IP (R/W) [Thread]
MSR_LASTBRANCH_1_TO_IP                  EQU 0x000006C1 ; Last Branch Record 1 To IP (R/W) [Thread]
MSR_LASTBRANCH_2_TO_IP                  EQU 0x000006C2 ; Last Branch Record 2 To IP (R/W) [Thread]
MSR_LASTBRANCH_3_TO_IP                  EQU 0x000006C3 ; Last Branch Record 3 To IP (R/W) [Thread]
MSR_LASTBRANCH_4_TO_IP                  EQU 0x000006C4 ; Last Branch Record 4 To IP (R/W) [Thread]
MSR_LASTBRANCH_5_TO_IP                  EQU 0x000006C5 ; Last Branch Record 5 To IP (R/W) [Thread]
MSR_LASTBRANCH_6_TO_IP                  EQU 0x000006C6 ; Last Branch Record 6 To IP (R/W) [Thread]
MSR_LASTBRANCH_7_TO_IP                  EQU 0x000006C7 ; Last Branch Record 7 To IP (R/W) [Thread]
MSR_LASTBRANCH_8_TO_IP                  EQU 0x000006C8 ; Last Branch Record 8 To IP (R/W) [Thread]
MSR_LASTBRANCH_9_TO_IP                  EQU 0x000006C9 ; Last Branch Record 9 To IP (R/W) [Thread]
MSR_LASTBRANCH_10_TO_IP                 EQU 0x000006CA ; Last Branch Record 10 To IP (R/W) [Thread]
MSR_LASTBRANCH_11_TO_IP                 EQU 0x000006CB ; Last Branch Record 11 To IP (R/W) [Thread]
MSR_LASTBRANCH_12_TO_IP                 EQU 0x000006CC ; Last Branch Record 12 To IP (R/W) [Thread]
MSR_LASTBRANCH_13_TO_IP                 EQU 0x000006CD ; Last Branch Record 13 To IP (R/W) [Thread]
MSR_LASTBRANCH_14_TO_IP                 EQU 0x000006CE ; Last Branch Record 14 To IP (R/W) [Thread]
MSR_LASTBRANCH_15_TO_IP                 EQU 0x000006CF ; Last Branch Record 15 To IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Intel Real-Time Instruction Tracing (Processor Trace / RTIT) MSRs
; ------------------------------------------------------------------------------
IA32_RTIT_OUTPUT_BASE                   EQU 0x00000560 ; Trace Output Base Physical Address (R/W) [Thread]
IA32_RTIT_OUTPUT_MASK_PTRS              EQU 0x00000561 ; Trace Output Mask Pointers Config (R/W) [Thread]
IA32_RTIT_CTL                           EQU 0x00000570 ; Real-Time Instruction Trace Control (R/W) [Thread]
IA32_RTIT_STATUS                        EQU 0x00000571 ; Real-Time Instruction Trace Status (R/W) [Thread]
IA32_RTIT_CR3_MATCH                     EQU 0x00000572 ; Trace Filter CR3 Match (Page Directory Target) (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Real-Time Instruction Tracing (RTIT) Address Range Filters
; ------------------------------------------------------------------------------
IA32_RTIT_ADDR0_A                       EQU 0x00000580 ; Trace Region 0 Start Address (R/W) [Thread]
IA32_RTIT_ADDR0_B                       EQU 0x00000581 ; Trace Region 0 End Address (R/W) [Thread]
IA32_RTIT_ADDR1_A                       EQU 0x00000582 ; Trace Region 1 Start Address (R/W) [Thread]
IA32_RTIT_ADDR1_B                       EQU 0x00000583 ; Trace Region 1 End Address (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Extended Last Branch Record (LBR) Stack - Source Pointers (16-31)
; ------------------------------------------------------------------------------
MSR_LASTBRANCH_16_FROM_IP               EQU 0x00000690 ; Last Branch Record 16 Source IP (R/W) [Thread]
MSR_LASTBRANCH_17_FROM_IP               EQU 0x00000691 ; Last Branch Record 17 Source IP (R/W) [Thread]
MSR_LASTBRANCH_18_FROM_IP               EQU 0x00000692 ; Last Branch Record 18 Source IP (R/W) [Thread]
MSR_LASTBRANCH_19_FROM_IP               EQU 0x00000693 ; Last Branch Record 19 Source IP (R/W) [Thread]
MSR_LASTBRANCH_20_FROM_IP               EQU 0x00000694 ; Last Branch Record 20 Source IP (R/W) [Thread]
MSR_LASTBRANCH_21_FROM_IP               EQU 0x00000695 ; Last Branch Record 21 Source IP (R/W) [Thread]
MSR_LASTBRANCH_22_FROM_IP               EQU 0x00000696 ; Last Branch Record 22 Source IP (R/W) [Thread]
MSR_LASTBRANCH_23_FROM_IP               EQU 0x00000697 ; Last Branch Record 23 Source IP (R/W) [Thread]
MSR_LASTBRANCH_24_FROM_IP               EQU 0x00000698 ; Last Branch Record 24 Source IP (R/W) [Thread]
MSR_LASTBRANCH_25_FROM_IP               EQU 0x00000699 ; Last Branch Record 25 Source IP (R/W) [Thread]
MSR_LASTBRANCH_26_FROM_IP               EQU 0x0000069A ; Last Branch Record 26 Source IP (R/W) [Thread]
MSR_LASTBRANCH_27_FROM_IP               EQU 0x0000069B ; Last Branch Record 27 Source IP (R/W) [Thread]
MSR_LASTBRANCH_28_FROM_IP               EQU 0x0000069C ; Last Branch Record 28 Source IP (R/W) [Thread]
MSR_LASTBRANCH_29_FROM_IP               EQU 0x0000069D ; Last Branch Record 29 Source IP (R/W) [Thread] (Fixed from 0x693)
MSR_LASTBRANCH_30_FROM_IP               EQU 0x0000069E ; Last Branch Record 30 Source IP (R/W) [Thread]
MSR_LASTBRANCH_31_FROM_IP               EQU 0x0000069F ; Last Branch Record 31 Source IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Extended Last Branch Record (LBR) Stack - Destination Pointers (16-31)
; ------------------------------------------------------------------------------
MSR_LASTBRANCH_16_TO_IP                 EQU 0x000006D0 ; Last Branch Record 16 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_17_TO_IP                 EQU 0x000006D1 ; Last Branch Record 17 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_18_TO_IP                 EQU 0x000006D2 ; Last Branch Record 18 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_19_TO_IP                 EQU 0x000006D3 ; Last Branch Record 19 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_20_TO_IP                 EQU 0x000006D4 ; Last Branch Record 20 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_21_TO_IP                 EQU 0x000006D5 ; Last Branch Record 21 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_22_TO_IP                 EQU 0x000006D6 ; Last Branch Record 22 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_23_TO_IP                 EQU 0x000006D7 ; Last Branch Record 23 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_24_TO_IP                 EQU 0x000006D8 ; Last Branch Record 24 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_25_TO_IP                 EQU 0x000006D9 ; Last Branch Record 25 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_26_TO_IP                 EQU 0x000006DA ; Last Branch Record 26 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_27_TO_IP                 EQU 0x000006DB ; Last Branch Record 27 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_28_TO_IP                 EQU 0x000006DC ; Last Branch Record 28 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_29_TO_IP                 EQU 0x000006DD ; Last Branch Record 29 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_30_TO_IP                 EQU 0x000006DE ; Last Branch Record 30 Destination IP (R/W) [Thread]
MSR_LASTBRANCH_31_TO_IP                 EQU 0x000006DF ; Last Branch Record 31 Destination IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Last Branch Record (LBR) Metadata Info Stack (0-31)
; ------------------------------------------------------------------------------
MSR_LBR_INFO_0                          EQU 0x00000DC0 ; LBR 0 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_1                          EQU 0x00000DC1 ; LBR 1 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_2                          EQU 0x00000DC2 ; LBR 2 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_3                          EQU 0x00000DC3 ; LBR 3 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_4                          EQU 0x00000DC4 ; LBR 4 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_5                          EQU 0x00000DC5 ; LBR 5 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_6                          EQU 0x00000DC6 ; LBR 6 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_7                          EQU 0x00000DC7 ; LBR 7 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_8                          EQU 0x00000DC8 ; LBR 8 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_9                          EQU 0x00000DC9 ; LBR 9 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_10                         EQU 0x00000DCA ; LBR 10 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_11                         EQU 0x00000DCB ; LBR 11 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_12                         EQU 0x00000DCC ; LBR 12 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_13                         EQU 0x00000DCD ; LBR 13 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_14                         EQU 0x00000DCE ; LBR 14 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_15                         EQU 0x00000DCF ; LBR 15 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_16                         EQU 0x00000DD0 ; LBR 16 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_17                         EQU 0x00000DD1 ; LBR 17 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_18                         EQU 0x00000DD2 ; LBR 18 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_19                         EQU 0x00000DD3 ; LBR 19 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_20                         EQU 0x00000DD4 ; LBR 20 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_21                         EQU 0x00000DD5 ; LBR 21 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_22                         EQU 0x00000DD6 ; LBR 22 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_23                         EQU 0x00000DD7 ; LBR 23 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_24                         EQU 0x00000DD8 ; LBR 24 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_25                         EQU 0x00000DD9 ; LBR 25 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_26                         EQU 0x00000DDA ; LBR 26 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_27                         EQU 0x00000DDB ; LBR 27 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_28                         EQU 0x00000DDC ; LBR 28 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_29                         EQU 0x00000DDD ; LBR 29 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_30                         EQU 0x00000DDE ; LBR 30 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]
MSR_LBR_INFO_31                         EQU 0x00000DDF ; LBR 31 TSX, Flags & Cycle Telemetry Metadata (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural Branch Monitoring Detection MSRs
; ------------------------------------------------------------------------------
MSR_BR_DETECT_CTRL                      EQU 0x00000350 ; Branch Monitoring Global Control Path (R/W) [Thread]
MSR_BR_DETECT_STATUS                    EQU 0x00000351 ; Branch Monitoring Global Status Output (R/O) [Thread]
MSR_BR_DETECT_COUNTER_CONFIG_0          EQU 0x00000354 ; Branch Monitoring Detect Counter Config 0 (R/W) [Thread]
MSR_BR_DETECT_COUNTER_CONFIG_1          EQU 0x00000355 ; Branch Monitoring Detect Counter Config 1 (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Complete CET User & Privilege Level Shadow Stack Pointers (PL1-PL3)
; ------------------------------------------------------------------------------
IA32_U_CET                              EQU 0x000006A0 ; User Mode CET Configuration Register (R/W) [Thread]
IA32_PL1_SSP                            EQU 0x000006A5 ; Privilege Level 1 Shadow Stack Pointer (R/W) [Thread]
IA32_PL2_SSP                            EQU 0x000006A6 ; Privilege Level 2 Shadow Stack Pointer (R/W) [Thread]
IA32_PL3_SSP                            EQU 0x000006A7 ; Privilege Level 3 Shadow Stack Pointer (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural Last Branch Record (LBR) Global Controls & Info (0-31)
; ------------------------------------------------------------------------------
IA32_LBR_CTL                            EQU 0x000014CE ; Architectural LBR Enabling & Config Options (R/W) [Thread]
IA32_LBR_DEPTH                          EQU 0x000014CF ; Architectural LBR Maximum Stack Depth (R/W) [Thread]

IA32_LBR_0_INFO                         EQU 0x00001200 ; Architectural LBR Entry 0 Status & Metadata (R/W) [Thread]
IA32_LBR_1_INFO                         EQU 0x00001201 ; Architectural LBR Entry 1 Status & Metadata (R/W) [Thread]
IA32_LBR_2_INFO                         EQU 0x00001202 ; Architectural LBR Entry 2 Status & Metadata (R/W) [Thread]
IA32_LBR_3_INFO                         EQU 0x00001203 ; Architectural LBR Entry 3 Status & Metadata (R/W) [Thread]
IA32_LBR_4_INFO                         EQU 0x00001204 ; Architectural LBR Entry 4 Status & Metadata (R/W) [Thread]
IA32_LBR_5_INFO                         EQU 0x00001205 ; Architectural LBR Entry 5 Status & Metadata (R/W) [Thread]
IA32_LBR_6_INFO                         EQU 0x00001206 ; Architectural LBR Entry 6 Status & Metadata (R/W) [Thread]
IA32_LBR_7_INFO                         EQU 0x00001207 ; Architectural LBR Entry 7 Status & Metadata (R/W) [Thread]
IA32_LBR_8_INFO                         EQU 0x00001208 ; Architectural LBR Entry 8 Status & Metadata (R/W) [Thread]
IA32_LBR_9_INFO                         EQU 0x00001209 ; Architectural LBR Entry 9 Status & Metadata (R/W) [Thread]
IA32_LBR_10_INFO                        EQU 0x0000120A ; Architectural LBR Entry 10 Status & Metadata (R/W) [Thread]
IA32_LBR_11_INFO                        EQU 0x0000120B ; Architectural LBR Entry 11 Status & Metadata (R/W) [Thread]
IA32_LBR_12_INFO                        EQU 0x0000120C ; Architectural LBR Entry 12 Status & Metadata (R/W) [Thread]
IA32_LBR_13_INFO                        EQU 0x0000120D ; Architectural LBR Entry 13 Status & Metadata (R/W) [Thread]
IA32_LBR_14_INFO                        EQU 0x0000120E ; Architectural LBR Entry 14 Status & Metadata (R/W) [Thread]
IA32_LBR_15_INFO                        EQU 0x0000120F ; Architectural LBR Entry 15 Status & Metadata (R/W) [Thread]
IA32_LBR_16_INFO                        EQU 0x00001210 ; Architectural LBR Entry 16 Status & Metadata (R/W) [Thread]
IA32_LBR_17_INFO                        EQU 0x00001211 ; Architectural LBR Entry 17 Status & Metadata (R/W) [Thread]
IA32_LBR_18_INFO                        EQU 0x00001212 ; Architectural LBR Entry 18 Status & Metadata (R/W) [Thread]
IA32_LBR_19_INFO                        EQU 0x00001213 ; Architectural LBR Entry 19 Status & Metadata (R/W) [Thread]
IA32_LBR_20_INFO                        EQU 0x00001214 ; Architectural LBR Entry 20 Status & Metadata (R/W) [Thread]
IA32_LBR_21_INFO                        EQU 0x00001215 ; Architectural LBR Entry 21 Status & Metadata (R/W) [Thread]
IA32_LBR_22_INFO                        EQU 0x00001216 ; Architectural LBR Entry 22 Status & Metadata (R/W) [Thread]
IA32_LBR_23_INFO                        EQU 0x00001217 ; Architectural LBR Entry 23 Status & Metadata (R/W) [Thread]
IA32_LBR_24_INFO                        EQU 0x00001218 ; Architectural LBR Entry 24 Status & Metadata (R/W) [Thread]
IA32_LBR_25_INFO                        EQU 0x00001219 ; Architectural LBR Entry 25 Status & Metadata (R/W) [Thread]
IA32_LBR_26_INFO                        EQU 0x0000121A ; Architectural LBR Entry 26 Status & Metadata (R/W) [Thread]
IA32_LBR_27_INFO                        EQU 0x0000121B ; Architectural LBR Entry 27 Status & Metadata (R/W) [Thread]
IA32_LBR_28_INFO                        EQU 0x0000121C ; Architectural LBR Entry 28 Status & Metadata (R/W) [Thread]
IA32_LBR_29_INFO                        EQU 0x0000121D ; Architectural LBR Entry 29 Status & Metadata (R/W) [Thread]
IA32_LBR_30_INFO                        EQU 0x0000121E ; Architectural LBR Entry 30 Status & Metadata (R/W) [Thread]
IA32_LBR_31_INFO                        EQU 0x0000121F ; Architectural LBR Entry 31 Status & Metadata (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural LBR Entry Source Routing Fields (IA32_LBR_0..31_FROM_IP)
; ------------------------------------------------------------------------------
IA32_LBR_0_FROM_IP                      EQU 0x00001500 ; Architectural LBR Entry 0 Source IP (R/W) [Thread]
IA32_LBR_1_FROM_IP                      EQU 0x00001501 ; Architectural LBR Entry 1 Source IP (R/W) [Thread]
IA32_LBR_2_FROM_IP                      EQU 0x00001502 ; Architectural LBR Entry 2 Source IP (R/W) [Thread]
IA32_LBR_3_FROM_IP                      EQU 0x00001503 ; Architectural LBR Entry 3 Source IP (R/W) [Thread]
IA32_LBR_4_FROM_IP                      EQU 0x00001504 ; Architectural LBR Entry 4 Source IP (R/W) [Thread]
IA32_LBR_5_FROM_IP                      EQU 0x00001505 ; Architectural LBR Entry 5 Source IP (R/W) [Thread]
IA32_LBR_6_FROM_IP                      EQU 0x00001506 ; Architectural LBR Entry 6 Source IP (R/W) [Thread]
IA32_LBR_7_FROM_IP                      EQU 0x00001507 ; Architectural LBR Entry 7 Source IP (R/W) [Thread]
IA32_LBR_8_FROM_IP                      EQU 0x00001508 ; Architectural LBR Entry 8 Source IP (R/W) [Thread]
IA32_LBR_9_FROM_IP                      EQU 0x00001509 ; Architectural LBR Entry 9 Source IP (R/W) [Thread]
IA32_LBR_10_FROM_IP                     EQU 0x0000150A ; Architectural LBR Entry 10 Source IP (R/W) [Thread]
IA32_LBR_11_FROM_IP                     EQU 0x0000150B ; Architectural LBR Entry 11 Source IP (R/W) [Thread]
IA32_LBR_12_FROM_IP                     EQU 0x0000150C ; Architectural LBR Entry 12 Source IP (R/W) [Thread]
IA32_LBR_13_FROM_IP                     EQU 0x0000150D ; Architectural LBR Entry 13 Source IP (R/W) [Thread]
IA32_LBR_14_FROM_IP                     EQU 0x0000150E ; Architectural LBR Entry 14 Source IP (R/W) [Thread]
IA32_LBR_15_FROM_IP                     EQU 0x0000150F ; Architectural LBR Entry 15 Source IP (R/W) [Thread]
IA32_LBR_16_FROM_IP                     EQU 0x00001510 ; Architectural LBR Entry 16 Source IP (R/W) [Thread]
IA32_LBR_17_FROM_IP                     EQU 0x00001511 ; Architectural LBR Entry 17 Source IP (R/W) [Thread]
IA32_LBR_18_FROM_IP                     EQU 0x00001512 ; Architectural LBR Entry 18 Source IP (R/W) [Thread]
IA32_LBR_19_FROM_IP                     EQU 0x00001513 ; Architectural LBR Entry 19 Source IP (R/W) [Thread]
IA32_LBR_20_FROM_IP                     EQU 0x00001514 ; Architectural LBR Entry 20 Source IP (R/W) [Thread]
IA32_LBR_21_FROM_IP                     EQU 0x00001515 ; Architectural LBR Entry 21 Source IP (R/W) [Thread]
IA32_LBR_22_FROM_IP                     EQU 0x00001516 ; Architectural LBR Entry 22 Source IP (R/W) [Thread]
IA32_LBR_23_FROM_IP                     EQU 0x00001517 ; Architectural LBR Entry 23 Source IP (R/W) [Thread]
IA32_LBR_24_FROM_IP                     EQU 0x00001518 ; Architectural LBR Entry 24 Source IP (R/W) [Thread]
IA32_LBR_25_FROM_IP                     EQU 0x00001519 ; Architectural LBR Entry 25 Source IP (R/W) [Thread]
IA32_LBR_26_FROM_IP                     EQU 0x0000151A ; Architectural LBR Entry 26 Source IP (R/W) [Thread]
IA32_LBR_27_FROM_IP                     EQU 0x0000151B ; Architectural LBR Entry 27 Source IP (R/W) [Thread]
IA32_LBR_28_FROM_IP                     EQU 0x0000151C ; Architectural LBR Entry 28 Source IP (R/W) [Thread]
IA32_LBR_29_FROM_IP                     EQU 0x0000151D ; Architectural LBR Entry 29 Source IP (R/W) [Thread]
IA32_LBR_30_FROM_IP                     EQU 0x0000151E ; Architectural LBR Entry 30 Source IP (R/W) [Thread]
IA32_LBR_31_FROM_IP                     EQU 0x0000151F ; Architectural LBR Entry 31 Source IP (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Architectural LBR Entry Destination Routing Fields (IA32_LBR_0..31_TO_IP)
; ------------------------------------------------------------------------------
IA32_LBR_0_TO_IP                        EQU 0x00001600 ; Architectural LBR Entry 0 Destination IP (R/W) [Thread]
IA32_LBR_1_TO_IP                        EQU 0x00001601 ; Architectural LBR Entry 1 Destination IP (R/W) [Thread]
IA32_LBR_2_TO_IP                        EQU 0x00001602 ; Architectural LBR Entry 2 Destination IP (R/W) [Thread]
IA32_LBR_3_TO_IP                        EQU 0x00001603 ; Architectural LBR Entry 3 Destination IP (R/W) [Thread]
IA32_LBR_4_TO_IP                        EQU 0x00001604 ; Architectural LBR Entry 4 Destination IP (R/W) [Thread]
IA32_LBR_5_TO_IP                        EQU 0x00001605 ; Architectural LBR Entry 5 Destination IP (R/W) [Thread]
IA32_LBR_6_TO_IP                        EQU 0x00001606 ; Architectural LBR Entry 6 Destination IP (R/W) [Thread]
IA32_LBR_7_TO_IP                        EQU 0x00001607 ; Architectural LBR Entry 7 Destination IP (R/W) [Thread]
IA32_LBR_8_TO_IP                        EQU 0x00001608 ; Architectural LBR Entry 8 Destination IP (R/W) [Thread]
IA32_LBR_9_TO_IP                        EQU 0x00001609 ; Architectural LBR Entry 9 Destination IP (R/W) [Thread]
IA32_LBR_10_TO_IP                       EQU 0x0000160A ; Architectural LBR Entry 10 Destination IP (R/W) [Thread]
IA32_LBR_11_TO_IP                       EQU 0x0000160B ; Architectural LBR Entry 11 Destination IP (R/W) [Thread]
IA32_LBR_12_TO_IP                       EQU 0x0000160C ; Architectural LBR Entry 12 Destination IP (R/W) [Thread]
IA32_LBR_13_TO_IP                       EQU 0x0000160D ; Architectural LBR Entry 13 Destination IP (R/W) [Thread]
IA32_LBR_14_TO_IP                       EQU 0x0000160E ; Architectural LBR Entry 14 Destination IP (R/W) [Thread]
IA32_LBR_15_TO_IP                       EQU 0x0000160F ; Architectural LBR Entry 15 Destination IP (R/W) [Thread]
IA32_LBR_16_TO_IP                       EQU 0x00001610 ; Architectural LBR Entry 16 Destination IP (R/W) [Thread]
IA32_LBR_17_TO_IP                       EQU 0x00001611 ; Architectural LBR Entry 17 Destination IP (R/W) [Thread]
IA32_LBR_18_TO_IP                       EQU 0x00001612 ; Architectural LBR Entry 18 Destination IP (R/W) [Thread]
IA32_LBR_19_TO_IP                       EQU 0x00001613 ; Architectural LBR Entry 19 Destination IP (R/W) [Thread]
IA32_LBR_20_TO_IP                       EQU 0x00001614 ; Architectural LBR Entry 20 Destination IP (R/W) [Thread]
IA32_LBR_21_TO_IP                       EQU 0x00001615 ; Architectural LBR Entry 21 Destination IP (R/W) [Thread]
IA32_LBR_22_TO_IP                       EQU 0x00001616 ; Architectural LBR Entry 22 Destination IP (R/W) [Thread]
IA32_LBR_23_TO_IP                       EQU 0x00001617 ; Architectural LBR Entry 23 Destination IP (R/W) [Thread]
IA32_LBR_24_TO_IP                       EQU 0x00001618 ; Architectural LBR Entry 24 Destination IP (R/W) [Thread]
IA32_LBR_25_TO_IP                       EQU 0x00001619 ; Architectural LBR Entry 25 Destination IP (R/W) [Thread]
IA32_LBR_26_TO_IP                       EQU 0x0000161A ; Architectural LBR Entry 26 Destination IP (R/W) [Thread]
IA32_LBR_27_TO_IP                       EQU 0x0000161B ; Architectural LBR Entry 27 Destination IP (R/W) [Thread]
IA32_LBR_28_TO_IP                       EQU 0x0000161C ; Architectural LBR Entry 28 Destination IP (R/W) [Thread]
IA32_LBR_29_TO_IP                       EQU 0x0000161D ; Architectural LBR Entry 29 Destination IP (R/W) [Thread]
IA32_LBR_30_TO_IP                       EQU 0x0000161E ; Architectural LBR Entry 30 Destination IP (R/W) [Thread]
IA32_LBR_31_TO_IP                       EQU 0x0000161F ; Architectural LBR Entry 31 Destination IP (R/W) [Thread]

































