[bits 64]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Error Control (MCx_CTL2) MSRs
; ------------------------------------------------------------------------------
IA32_MC0_CTL2                           EQU 0x00000280 ; Machine Check Error Control 0 (R/W) [Core]
IA32_MC1_CTL2                           EQU 0x00000281 ; Machine Check Error Control 1 (R/W) [Core]
IA32_MC2_CTL2                           EQU 0x00000282 ; Machine Check Error Control 2 (R/W) [Core]
IA32_MC3_CTL2                           EQU 0x00000283 ; Machine Check Error Control 3 (R/W) [Core]
IA32_MC4_CTL2                           EQU 0x00000284 ; Machine Check Error Control 4 (Always 0) [Package]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Architecture (MCA) - Bank 0 to 4 MSRs
; ------------------------------------------------------------------------------
IA32_MC0_CTRL                           EQU 0x00000400 ; Error Signaling Control Bank 0 (R/W) [Core]
IA32_MC0_STATUS                         EQU 0x00000401 ; Error Logging Status Bank 0 (R/W) [Core]
IA32_MC0_ADDR                           EQU 0x00000402 ; Error Reporting Address Bank 0 (R/W) [Core]
IA32_MC0_MISC                           EQU 0x00000403 ; Miscellaneous Error Info Bank 0 (R/W) [Core]

IA32_MC1_CTRL                           EQU 0x00000404 ; Error Signaling Control Bank 1 (R/W) [Core]
IA32_MC1_STATUS                         EQU 0x00000405 ; Error Logging Status Bank 1 (R/W) [Core]
IA32_MC1_ADDR                           EQU 0x00000406 ; Error Reporting Address Bank 1 (R/W) [Core] (Fixed from 0x402)
IA32_MC1_MISC                           EQU 0x00000407 ; Miscellaneous Error Info Bank 1 (R/W) [Core]

IA32_MC2_CTRL                           EQU 0x00000408 ; Error Signaling Control Bank 2 (R/W) [Core]
IA32_MC2_STATUS                         EQU 0x00000409 ; Error Logging Status Bank 2 (R/W) [Core]
IA32_MC2_ADDR                           EQU 0x0000040A ; Error Reporting Address Bank 2 (R/W) [Core]
IA32_MC2_MISC                           EQU 0x0000040B ; Miscellaneous Error Info Bank 2 (R/W) [Core]

IA32_MC3_CTRL                           EQU 0x0000040C ; Error Signaling Control Bank 3 (R/W) [Core]
IA32_MC3_STATUS                         EQU 0x0000040D ; Error Logging Status Bank 3 (R/W) [Core]
IA32_MC3_ADDR                           EQU 0x0000040E ; Error Reporting Address Bank 3 (R/W) [Core]
IA32_MC3_MISC                           EQU 0x0000040F ; Miscellaneous Error Info Bank 3 (R/W) [Core]

IA32_MC4_CTRL                           EQU 0x00000410 ; PCU Error Signaling Control Bank 4 (R/W) [Core]
IA32_MC4_STATUS                         EQU 0x00000411 ; PCU Error Logging Status Bank 4 (R/W) [Core]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Architecture (MCA) Error Control 2 Banks (5 to 19)
; ------------------------------------------------------------------------------
IA32_MC5_CTL2                           EQU 0x00000285 ; Machine Check Error Control 2 Bank 5 (R/W) [Package]
IA32_MC6_CTL2                           EQU 0x00000286 ; Machine Check Error Control 2 Bank 6 (R/W) [Package]
IA32_MC7_CTL2                           EQU 0x00000287 ; Machine Check Error Control 2 Bank 7 (R/W) [Package]
IA32_MC8_CTL2                           EQU 0x00000288 ; Machine Check Error Control 2 Bank 8 (R/W) [Package]
IA32_MC9_CTL2                           EQU 0x00000289 ; Machine Check Error Control 2 Bank 9 (R/W) [Package]
IA32_MC10_CTL2                          EQU 0x0000028A ; Machine Check Error Control 2 Bank 10 (R/W) [Package]
IA32_MC11_CTL2                          EQU 0x0000028B ; Machine Check Error Control 2 Bank 11 (R/W) [Package]
IA32_MC12_CTL2                          EQU 0x0000028C ; Machine Check Error Control 2 Bank 12 (R/W) [Package]
IA32_MC13_CTL2                          EQU 0x0000028D ; Machine Check Error Control 2 Bank 13 (R/W) [Package]
IA32_MC14_CTL2                          EQU 0x0000028E ; Machine Check Error Control 2 Bank 14 (R/W) [Package]
IA32_MC15_CTL2                          EQU 0x0000028F ; Machine Check Error Control 2 Bank 15 (R/W) [Package]
IA32_MC16_CTL2                          EQU 0x00000290 ; Machine Check Error Control 2 Bank 16 (R/W) [Package]
IA32_MC17_CTL2                          EQU 0x00000291 ; Machine Check Error Control 2 Bank 17 (R/W) [Package]
IA32_MC18_CTL2                          EQU 0x00000292 ; Machine Check Error Control 2 Bank 18 (R/W) [Package]
IA32_MC19_CTL2                          EQU 0x00000293 ; Machine Check Error Control 2 Bank 19 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Architecture (MCA) Banks (5 to 15)
; ------------------------------------------------------------------------------
IA32_MC5_CTL                            EQU 0x00000414 ; Error Signaling Control Bank 5 (R/W) [Package]
IA32_MC5_STATUS                         EQU 0x00000415 ; Error Logging Status Bank 5 (R/W) [Package]
IA32_MC5_ADDR                           EQU 0x00000416 ; Error Reporting Address Bank 5 (R/W) [Package]
IA32_MC5_MISC                           EQU 0x00000417 ; Miscellaneous Error Info Bank 5 (R/W) [Package]

IA32_MC6_CTL                            EQU 0x00000418 ; Error Signaling Control Bank 6 (R/W) [Package]
IA32_MC6_STATUS                         EQU 0x00000419 ; Error Logging Status Bank 6 (R/W) [Package]
IA32_MC6_ADDR                           EQU 0x0000041A ; Error Reporting Address Bank 6 (R/W) [Package]
IA32_MC6_MISC                           EQU 0x0000041B ; Miscellaneous Error Info Bank 6 (R/W) [Package]

IA32_MC7_CTL                            EQU 0x0000041C ; Error Signaling Control Bank 7 (R/W) [Package]
IA32_MC7_STATUS                         EQU 0x0000041D ; Error Logging Status Bank 7 (R/W) [Package]
IA32_MC7_ADDR                           EQU 0x0000041E ; Error Reporting Address Bank 7 (R/W) [Package]
IA32_MC7_MISC                           EQU 0x0000041F ; Miscellaneous Error Info Bank 7 (R/W) [Package]

IA32_MC8_CTL                            EQU 0x00000420 ; Error Signaling Control Bank 8 (R/W) [Package]
IA32_MC8_STATUS                         EQU 0x00000421 ; Error Logging Status Bank 8 (R/W) [Package]
IA32_MC8_ADDR                           EQU 0x00000422 ; Error Reporting Address Bank 8 (R/W) [Package]
IA32_MC8_MISC                           EQU 0x00000423 ; Miscellaneous Error Info Bank 8 (R/W) [Package]

IA32_MC9_CTL                            EQU 0x00000424 ; Error Signaling Control Bank 9 (R/W) [Package]
IA32_MC9_STATUS                         EQU 0x00000425 ; Error Logging Status Bank 9 (R/W) [Package]
IA32_MC9_ADDR                           EQU 0x00000426 ; Error Reporting Address Bank 9 (R/W) [Package]
IA32_MC9_MISC                           EQU 0x00000427 ; Miscellaneous Error Info Bank 9 (R/W) [Package]

IA32_MC10_CTL                           EQU 0x00000428 ; Error Signaling Control Bank 10 (R/W) [Package]
IA32_MC10_STATUS                        EQU 0x00000429 ; Error Logging Status Bank 10 (R/W) [Package]
IA32_MC10_ADDR                          EQU 0x0000042A ; Error Reporting Address Bank 10 (R/W) [Package]
IA32_MC10_MISC                          EQU 0x0000042B ; Miscellaneous Error Info Bank 10 (R/W) [Package]

IA32_MC11_CTL                           EQU 0x0000042C ; Error Signaling Control Bank 11 (R/W) [Package]
IA32_MC11_STATUS                        EQU 0x0000042D ; Error Logging Status Bank 11 (R/W) [Package]
IA32_MC11_ADDR                          EQU 0x0000042E ; Error Reporting Address Bank 11 (R/W) [Package]
IA32_MC11_MISC                          EQU 0x0000042F ; Miscellaneous Error Info Bank 11 (R/W) [Package]

IA32_MC12_CTL                           EQU 0x00000430 ; Error Signaling Control Bank 12 (R/W) [Package]
IA32_MC12_STATUS                        EQU 0x00000431 ; Error Logging Status Bank 12 (R/W) [Package]
IA32_MC12_ADDR                          EQU 0x00000432 ; Error Reporting Address Bank 12 (R/W) [Package]
IA32_MC12_MISC                          EQU 0x00000433 ; Miscellaneous Error Info Bank 12 (R/W) [Package]

IA32_MC13_CTL                           EQU 0x00000434 ; Error Signaling Control Bank 13 (R/W) [Package]
IA32_MC13_STATUS                        EQU 0x00000435 ; Error Logging Status Bank 13 (R/W) [Package]
IA32_MC13_ADDR                          EQU 0x00000436 ; Error Reporting Address Bank 13 (R/W) [Package]
IA32_MC13_MISC                          EQU 0x00000437 ; Miscellaneous Error Info Bank 13 (R/W) [Package]

IA32_MC14_CTL                           EQU 0x00000438 ; Error Signaling Control Bank 14 (R/W) [Package]
IA32_MC14_STATUS                        EQU 0x00000439 ; Error Logging Status Bank 14 (R/W) [Package]
IA32_MC14_ADDR                          EQU 0x0000043A ; Error Reporting Address Bank 14 (R/W) [Package]
IA32_MC14_MISC                          EQU 0x0000043B ; Miscellaneous Error Info Bank 14 (R/W) [Package]

IA32_MC15_CTL                           EQU 0x0000043C ; Error Signaling Control Bank 15 (R/W) [Package]
IA32_MC15_STATUS                        EQU 0x0000043D ; Error Logging Status Bank 15 (R/W) [Package]
IA32_MC15_ADDR                          EQU 0x0000043E ; Error Reporting Address Bank 15 (R/W) [Package]
IA32_MC15_MISC                          EQU 0x0000043F ; Miscellaneous Error Info Bank 15 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Architecture (MCA) Banks (16 to 19)
; ------------------------------------------------------------------------------
IA32_MC16_CTL                           EQU 0x00000440 ; Error Signaling Control Bank 16 (R/W) [Package]
IA32_MC16_STATUS                        EQU 0x00000441 ; Error Logging Status Bank 16 (R/W) [Package]
IA32_MC16_ADDR                          EQU 0x00000442 ; Error Reporting Address Bank 16 (R/W) [Package]
IA32_MC16_MISC                          EQU 0x00000443 ; Miscellaneous Error Info Bank 16 (R/W) [Package]

IA32_MC17_CTL                           EQU 0x00000444 ; Error Signaling Control Bank 17 (R/W) [Package]
IA32_MC17_STATUS                        EQU 0x00000445 ; Error Logging Status Bank 17 (R/W) [Package]
IA32_MC17_ADDR                          EQU 0x00000446 ; Error Reporting Address Bank 17 (R/W) [Package]
IA32_MC17_MISC                          EQU 0x00000447 ; Miscellaneous Error Info Bank 17 (R/W) [Package]

IA32_MC18_CTL                           EQU 0x00000448 ; Error Signaling Control Bank 18 (R/W) [Package]
IA32_MC18_STATUS                        EQU 0x00000449 ; Error Logging Status Bank 18 (R/W) [Package]
IA32_MC18_ADDR                          EQU 0x0000044A ; Error Reporting Address Bank 18 (R/W) [Package]
IA32_MC18_MISC                          EQU 0x0000044B ; Miscellaneous Error Info Bank 18 (R/W) [Package]

IA32_MC19_CTL                           EQU 0x0000044C ; Error Signaling Control Bank 19 (R/W) [Package]
IA32_MC19_STATUS                        EQU 0x0000044D ; Error Logging Status Bank 19 (R/W) [Package]
IA32_MC19_ADDR                          EQU 0x0000044E ; Error Reporting Address Bank 19 (R/W) [Package]
IA32_MC19_MISC                          EQU 0x0000044F ; Miscellaneous Error Info Bank 19 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Global Machine Check Capability & Extended CTL2 Banks (20 to 28)
; ------------------------------------------------------------------------------
IA32_MCG_CAP                            EQU 0x00000179 ; Global Machine Check Capability Register (R/O) [Thread]
MSR_ERROR_CONTROL                       EQU 0x0000017F ; Machine Check Bank Error Configuration Register (R/W) [Package]
IA32_MC20_CTL2                          EQU 0x00000294 ; Extended MC Bank 20 Error Control 2 (R/W) [Package]
IA32_MC21_CTL2                          EQU 0x00000295 ; Extended MC Bank 21 Error Control 2 (R/W) [Package]
IA32_MC22_CTL2                          EQU 0x00000296 ; Extended MC Bank 22 Error Control 2 (R/W) [Package]
IA32_MC23_CTL2                          EQU 0x00000297 ; Extended MC Bank 23 Error Control 2 (R/W) [Package]
IA32_MC24_CTL2                          EQU 0x00000298 ; Extended MC Bank 24 Error Control 2 (R/W) [Package]
IA32_MC25_CTL2                          EQU 0x00000299 ; Extended MC Bank 25 Error Control 2 (R/W) [Package]
IA32_MC26_CTL2                          EQU 0x0000029A ; Extended MC Bank 26 Error Control 2 (R/W) [Package]
IA32_MC27_CTL2                          EQU 0x0000029B ; Extended MC Bank 27 Error Control 2 (R/W) [Package]
IA32_MC28_CTL2                          EQU 0x0000029C ; Extended MC Bank 28 Error Control 2 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Machine Check Architecture (MCA) - CBo Broadcast & L3 Slices (Banks 20-28)
; ------------------------------------------------------------------------------
; Bank 20: CBo Broadcast & L3 Slice 3
IA32_MC20_CTL                           EQU 0x00000450 ; L3 Slice 3 Error Signaling Control (R/W) [Package]
IA32_MC20_STATUS                        EQU 0x00000451 ; L3 Slice 3 Error Logging Status (R/W) [Package]
IA32_MC20_ADDR                          EQU 0x00000452 ; L3 Slice 3 Error Reporting Address (R/W) [Package]
IA32_MC20_MISC                          EQU 0x00000453 ; L3 Slice 3 Miscellaneous Error Info (R/W) [Package]

; Bank 21: CBo Broadcast & L3 Slice 4
IA32_MC21_CTL                           EQU 0x00000454 ; L3 Slice 4 Error Signaling Control (R/W) [Package]
IA32_MC21_STATUS                        EQU 0x00000455 ; L3 Slice 4 Error Logging Status (R/W) [Package]
IA32_MC21_ADDR                          EQU 0x00000456 ; L3 Slice 4 Error Reporting Address (R/W) [Package]
IA32_MC21_MISC                          EQU 0x00000457 ; L3 Slice 4 Miscellaneous Error Info (R/W) [Package]

; Bank 22: CBo Broadcast & L3 Slice 5
IA32_MC22_CTL                           EQU 0x00000458 ; L3 Slice 5 Error Signaling Control (R/W) [Package]
IA32_MC22_STATUS                        EQU 0x00000459 ; L3 Slice 5 Error Logging Status (R/W) [Package]
IA32_MC22_ADDR                          EQU 0x0000045A ; L3 Slice 5 Error Reporting Address (R/W) [Package]
IA32_MC22_MISC                          EQU 0x0000045B ; L3 Slice 5 Miscellaneous Error Info (R/W) [Package]

; Bank 23: CBo Broadcast & L3 Slice 6
IA32_MC23_CTL                           EQU 0x0000045C ; L3 Slice 6 Error Signaling Control (R/W) [Package]
IA32_MC23_STATUS                        EQU 0x0000045D ; L3 Slice 6 Error Logging Status (R/W) [Package]
IA32_MC23_ADDR                          EQU 0x0000045E ; L3 Slice 6 Error Reporting Address (R/W) [Package]
IA32_MC23_MISC                          EQU 0x0000045F ; L3 Slice 6 Miscellaneous Error Info (R/W) [Package]

; Bank 24: CBo Broadcast & L3 Slice 7
IA32_MC24_CTL                           EQU 0x00000460 ; L3 Slice 7 Error Signaling Control (R/W) [Package]
IA32_MC24_STATUS                        EQU 0x00000461 ; L3 Slice 7 Error Logging Status (R/W) [Package]
IA32_MC24_ADDR                          EQU 0x00000462 ; L3 Slice 7 Error Reporting Address (R/W) [Package]
IA32_MC24_MISC                          EQU 0x00000463 ; L3 Slice 7 Miscellaneous Error Info (R/W) [Package]

; Bank 25: CBo Broadcast & L3 Slice 8
IA32_MC25_CTL                           EQU 0x00000464 ; L3 Slice 8 Error Signaling Control (R/W) [Package]
IA32_MC25_STATUS                        EQU 0x00000465 ; L3 Slice 8 Error Logging Status (R/W) [Package]
IA32_MC25_ADDR                          EQU 0x00000466 ; L3 Slice 8 Error Reporting Address (R/W) [Package]
IA32_MC25_MISC                          EQU 0x00000467 ; L3 Slice 8 Miscellaneous Error Info (R/W) [Package]

; Bank 26: CBo Broadcast & L3 Slice 9
IA32_MC26_CTL                           EQU 0x00000468 ; L3 Slice 9 Error Signaling Control (R/W) [Package]
IA32_MC26_STATUS                        EQU 0x00000469 ; L3 Slice 9 Error Logging Status (R/W) [Package]
IA32_MC26_ADDR                          EQU 0x0000046A ; L3 Slice 9 Error Reporting Address (R/W) [Package]
IA32_MC26_MISC                          EQU 0x0000046B ; L3 Slice 9 Miscellaneous Error Info (R/W) [Package]

; Bank 27: CBo Broadcast & L3 Slice 10
IA32_MC27_CTL                           EQU 0x0000046C ; L3 Slice 10 Error Signaling Control (R/W) [Package]
IA32_MC27_STATUS                        EQU 0x0000046D ; L3 Slice 10 Error Logging Status (R/W) [Package]
IA32_MC27_ADDR                          EQU 0x0000046E ; L3 Slice 10 Error Reporting Address (R/W) [Package]
IA32_MC27_MISC                          EQU 0x0000046F ; L3 Slice 10 Miscellaneous Error Info (R/W) [Package]

; Bank 28: CBo Broadcast & L3 Slice 11
IA32_MC28_CTL                           EQU 0x00000470 ; L3 Slice 11 Error Signaling Control (R/W) [Package]
IA32_MC28_STATUS                        EQU 0x00000471 ; L3 Slice 11 Error Logging Status (R/W) [Package]
IA32_MC28_ADDR                          EQU 0x00000472 ; L3 Slice 11 Error Reporting Address (R/W) [Package]
IA32_MC28_MISC                          EQU 0x00000473 ; L3 Slice 11 Miscellaneous Error Info (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Global Machine Check Status & Maximum MCA Banks (29 to 31)
; ------------------------------------------------------------------------------
IA32_MCG_STATUS                         EQU 0x0000017A ; Global Machine Check Status Register (R/WO) [Thread]

IA32_MC29_CTL2                          EQU 0x0000029D ; L3 Slice 12 Error Control 2 (R/W) [Package]
IA32_MC30_CTL2                          EQU 0x0000029E ; L3 Slice 13 Error Control 2 (R/W) [Package]
IA32_MC31_CTL2                          EQU 0x0000029F ; L3 Slice 14 Error Control 2 (R/W) [Package]

; Bank 29: CBo Broadcast & L3 Slice 12
IA32_MC29_CTL                           EQU 0x00000474 ; L3 Slice 12 Error Signaling Control (R/W) [Package]
IA32_MC29_STATUS                        EQU 0x00000475 ; L3 Slice 12 Error Logging Status (R/W) [Package]
IA32_MC29_ADDR                          EQU 0x00000476 ; L3 Slice 12 Error Reporting Address (R/W) [Package]
IA32_MC29_MISC                          EQU 0x00000477 ; L3 Slice 12 Miscellaneous Error Info (R/W) [Package]

; Bank 30: CBo Broadcast & L3 Slice 13
IA32_MC30_CTL                           EQU 0x00000478 ; L3 Slice 13 Error Signaling Control (R/W) [Package]
IA32_MC30_STATUS                        EQU 0x00000479 ; L3 Slice 13 Error Logging Status (R/W) [Package]
IA32_MC30_ADDR                          EQU 0x0000047A ; L3 Slice 13 Error Reporting Address (R/W) [Package]
IA32_MC30_MISC                          EQU 0x0000047B ; L3 Slice 13 Miscellaneous Error Info (R/W) [Package]

; Bank 31: CBo Broadcast & L3 Slice 14
IA32_MC31_CTL                           EQU 0x0000047C ; L3 Slice 14 Error Signaling Control (R/W) [Package]
IA32_MC31_STATUS                        EQU 0x0000047D ; L3 Slice 14 Error Logging Status (R/W) [Package]
IA32_MC31_ADDR                          EQU 0x0000047E ; L3 Slice 14 Error Reporting Address (R/W) [Package]
IA32_MC31_MISC                          EQU 0x0000047F ; L3 Slice 14 Miscellaneous Error Info (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: SMM Machine Check Architecture Capabilities
; ------------------------------------------------------------------------------
MSR_SMM_MCA_CAP                         EQU 0x0000017D ; Enhanced SMM Capabilities (SMM-RO) [Thread]
IA32_MC4_ADDR                           EQU 0x00000412 ; PCU Error Reporting Address Bank 4 (R/W) [Package]
IA32_MC4_MISC                           EQU 0x00000413 ; PCU Miscellaneous Error Info Bank 4 (R/W) [Package]

; ------------------------------------------------------------------------------
; SECTION: Core Functional Safety (FuSa) & Built-In Self-Test (BIST)
; ------------------------------------------------------------------------------
MSR_CORE_BIST                           EQU 0x00000105 ; Core Built-In Self-Test Control for FuSa (R/W) [Core]

; ------------------------------------------------------------------------------
; SECTION: Silicon Integrity Scanning & Authentication Engines (SAF / SCAN)
; ------------------------------------------------------------------------------
MSR_COPY_SCAN_HASHES                    EQU 0x000002C2 ; Physical Pointer to Target Scan Hashes (W) [Package]
MSR_SCAN_HASHES_STATUS                  EQU 0x000002C3 ; Status Tracking Array for Validation Hashes (R/O) [Package]
MSR_AUTHENTICATE_AND_COPY_CHUNK         EQU 0x000002C4 ; Coordinates Hardware Chunk Validation (W) [Package]
MSR_CHUNKS_AUTHENTICATION_STATUS        EQU 0x000002C5 ; Status Telemetry for Verified Chunks (R/O) [Package]
MSR_ACTIVATE_SCAN                       EQU 0x000002C6 ; Triggers Hardware Integrity Scanning Cycle (W) [Package]
MSR_SCAN_STATUS                         EQU 0x000002C7 ; Execution Tracking Log for Active Scan (R/O) [Package]
MSR_SCAN_MODULE_ID                      EQU 0x000002C8 ; Unique Tracking ID of Active Scan Module (R/O) [Package]
MSR_LAST_SAF_WP                         EQU 0x000002C9 ; Final Hardware Snapshot Pointer for SAF WP (R/O) [Package]
MSR_INTEGRITY_CAPABILITIES              EQU 0x000002D9 ; Hardware Capability Layout for Silicon Validation (R/O) [Package]



























