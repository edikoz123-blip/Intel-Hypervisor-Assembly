[bits 64]
; ==============================================================================
; Intel VT-x Hardware Locks & Read-Only Capability MSRs (MSR-Locks-And-Caps.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Processor Topology, PPIN & Platform Info MSRs (Read-Only)
; ------------------------------------------------------------------------------
MSR_CORE_THREAD_COUNT                   EQU 0x00000035 ; Enabled Core and Logical Processor Count (R/O) [Package]
IA32_PPIN_CTL                           EQU 0x0000004E ; Protected Processor Inventory Number Enable Control (R/W) [Package]
IA32_PPIN                               EQU 0x0000004F ; Protected Processor Inventory Number (R/O) [Package]
MSR_THREAD_ID_INFO                      EQU 0x00000053 ; Hardware Assigned Logical Processor ID (R/O) [Thread]
MSR_PLATFORM_INFO                       EQU 0x000000CE ; Platform Information (Power Management & Features) (R/O) [Package]

; ------------------------------------------------------------------------------
; 2. BIOS VT-x Feature Control & Lock Register
; ------------------------------------------------------------------------------
IA32_FEATURE_CONTROL                    EQU 0x0000003A ; BIOS VT-x Enable & Lock Register (R/W-L) [Thread]

FEAT_CTRL_LOCK_BIT                      EQU (1 << 0)   ; Lock IA32_FEATURE_CONTROL until Reset
FEAT_CTRL_VMXON_INSIDE_SMX              EQU (1 << 1)   ; Enable VMXON inside SMX
FEAT_CTRL_VMXON_OUTSIDE_SMX             EQU (1 << 2)   ; Enable VMXON outside SMX
FEAT_CTRL_ENABLE_AND_LOCK               EQU 0x00000005 ; Bit 0 | Bit 2
FEAT_CTRL_SENTER_PARAM_CTL              EQU 0x00007F00 ; SENTER Parameter Control
FEAT_CTRL_ENABLE_SENTER                 EQU 0x00008000 ; Enable SENTER

; ------------------------------------------------------------------------------
; 3. BIOS Microcode Update, SMM Range Registers (SMRR) & Silicon Debug Locks
; ------------------------------------------------------------------------------
IA32_BIOS_UPDT_TRIG                     EQU 0x00000079 ; BIOS Update Trigger Register (W/O) [Core]
MSR_TRACE_HUB_STH_ACPIBAR_BASE          EQU 0x00000080 ; NPK Address Used by AET Messages (R/W) [Package]
IA32_BIOS_SIGN_ID                       EQU 0x0000008B ; BIOS Update Signature ID Register (R/W) [Thread]
IA32_SMRR_PHYSBASE                      EQU 0x000001F2 ; SMM Range Physical Base Register (R/W) [Core]
IA32_SMRR_PHYSMASK                      EQU 0x000001F3 ; SMM Range Physical Mask Register (R/W) [Core]
MSR_SMM_FEATURE_CONTROL                 EQU 0x000004E0 ; Enhanced SMM Feature Control Register (SMM-RW) [Package]
MSR_SMM_DELAYED                         EQU 0x000004E2 ; SMM Delayed Execution Monitor (SMM-RO) [Package]
MSR_SMM_BLOCKED                         EQU 0x000004E3 ; SMM Blocked State Monitor (SMM-RO) [Package]
IA32_DEBUG_INTERFACE                    EQU 0x00000C80 ; Silicon Debug Feature Control Register (R/W) [Package]

; ------------------------------------------------------------------------------
; 4. Intel VT-x (VMX) Capability & Control MSRs (Read-Only Hardware Caps)
; ------------------------------------------------------------------------------
IA32_VMX_BASIC                          EQU 0x00000480 ; VMCS Revision ID & Region Size (R/O)
IA32_VMX_PINBASED_CTLS                  EQU 0x00000481 ; Legacy Pin-Based Controls (R/O)
IA32_VMX_PROCBASED_CTLS                 EQU 0x00000482 ; Legacy Processor-Based Controls (R/O)
IA32_VMX_EXIT_CTLS                      EQU 0x00000483 ; Legacy VM-Exit Controls (R/O)
IA32_VMX_ENTRY_CTLS                     EQU 0x00000484 ; Legacy VM-Entry Controls (R/O)
IA32_VMX_MISC                           EQU 0x00000485 ; Misc VMX Capabilities (Preemption Timer) (R/O)
IA32_VMX_CR0_FIXED0                     EQU 0x00000486 ; CR0 Bits Required to be 1 in VMX (R/O)
IA32_VMX_CR0_FIXED1                     EQU 0x00000487 ; CR0 Bits Allowed to be 1 in VMX (R/O)
IA32_VMX_CR4_FIXED0                     EQU 0x00000488 ; CR4 Bits Required to be 1 in VMX (R/O)
IA32_VMX_CR4_FIXED1                     EQU 0x00000489 ; CR4 Bits Allowed to be 1 in VMX (R/O)
IA32_VMX_VMCS_ENUM                      EQU 0x0000048A ; Highest VMCS Field Index (R/O)
IA32_VMX_PROCBASED_CTLS2                EQU 0x0000048B ; Secondary Processor-Based Controls (EPT) (R/O)
IA32_VMX_EPT_VPID_CAP                   EQU 0x0000048C ; EPT & VPID Hardware Capabilities (R/O)
IA32_VMX_TRUE_PINBASED_CTLS             EQU 0x0000048D ; True Pin-Based Controls (Use if Bit 55=1) (R/O)
IA32_VMX_TRUE_PROCBASED_CTLS            EQU 0x0000048E ; True Processor-Based Controls (R/O)
IA32_VMX_TRUE_EXIT_CTLS                 EQU 0x0000048F ; True VM-Exit Controls (R/O)
IA32_VMX_TRUE_ENTRY_CTLS                EQU 0x00000490 ; True VM-Entry Controls (R/O)
IA32_VMX_VMFUNC                         EQU 0x00000491 ; Allowed VM Functions (EPTP Switching) (R/O)
IA32_VMX_PROCBASED_CTLS3                EQU 0x00000492 ; 64-Bit Tertiary Controls Allowed Mask (R/O)

; ==============================================================================
; VMX CAPABILITY ENUMERATION CONTROLS
; ==============================================================================
IA32_VMX_PROCBASED_CTLS3            EQU 0x00000492 ; Tertiary Processor-Based Execution Controls Allowed-1 Settings

; ==============================================================================
; ADVANCED PERFORMANCE TELEMETRY, METRICS & PEBS CONTROLS
; ==============================================================================
IA32_FIXED_CTR3                     EQU 0x0000030C ; Fixed-Function Performance Counter Array 3
MSR_PERF_METRICS                    EQU 0x00000329 ; Raw hardware pipeline execution metrics
MSR_PEBS_DATA_CFG                   EQU 0x000003F2 ; Precise Event Based Sampling record format selector

; ==============================================================================
; CORE MICROARCHITECTURE & LOW-LATENCY MSR HANDLING CONTROLS
; ==============================================================================
MSR_MEMORY_CTRL                     EQU 0x00000033 ; Legacy Core Memory Control Register
IA32_CORE_CAPABILITIES              EQU 0x000000CF ; Architectural enumeration for model-specific behaviors
MSR_CORE_UARCH_CTL                  EQU 0x00000541 ; Core Microarchitecture Control overrides
MSR_FAST_UNCORE_MSRS_CTL            EQU 0x00000657 ; Enables high-speed low-overhead MSR reading pipelines
MSR_FAST_UNCORE_MSRS_STATUS         EQU 0x00000658 ; Execution status of post-write fast operations
MSR_FAST_UNCORE_MSRS_CAPABILITY     EQU 0x0000065F ; Hardware capability map for fast MSR access

; ==============================================================================
; SYSTEM SYSTEM FIRMWARE, ERROR REPORTING & INITIALIZATION
; ==============================================================================
MSR_BIOS_MCU_ERRORCODE              EQU 0x000000A0 ; Microcode Update / PRM Base Configuration Error Code
MSR_FIT_BIOS_ERROR                  EQU 0x000000A5 ; Firmware Interface Table Parsing Fault Logs
MSR_BIOS_DEBUG                      EQU 0x000000A7 ; Hardware debug assistance vector for PRM faults
MSR_BIOS_DONE                       EQU 0x00000151 ; Boot Phase Finalization Lock Flag (R/WO)
MSR_CRASHLOG_CONTROL                EQU 0x000001F1 ; Hardware execution log state collection

; ==============================================================================
; INTEL DATA COPY & ACCELERATION ARCHITECTURE STATUS MSRs
; ==============================================================================
IA32_COPY_STATUS1                   EQU 0x00000990 ; Execution status for high-speed hardware block moves
IA32_IWKEYBACKUP_STATUS1            EQU 0x00000991 ; Platform cryptographic key wrapping backup trace

; ==============================================================================
; INTEL RESOURCE DIRECTOR TECHNOLOGY (RDT) CONTROLS
; ==============================================================================
IA32_L2_QOS_CFG                     EQU 0x00000C82 ; Level 2 Cache Allocation Quality of Service Config

; ==============================================================================
; MEMORY ALIGNMENT BASE GUARDS & VOLTAGE INTERFACES
; ==============================================================================
MSR_PRMRR_BASE_0                    EQU 0x000002A0 ; Base Guard physical target for core PRMRR
MSR_VR_CURRENT_CONFIG               EQU 0x00000601 ; Voltage Regulator Current and Instantaneous Power Limits

; ==============================================================================
; INTEL LEVEL 2 CACHE QUALITY OF SERVICE (RDT) ALLOCATION MSRs
; ==============================================================================
IA32_L2_QOS_MASK_0                  EQU 0x00000D10 ; MLC (L2) Class Of Service Mask 0
IA32_L2_QOS_MASK_1                  EQU 0x00000D11 ; MLC (L2) Class Of Service Mask 1
IA32_L2_QOS_MASK_2                  EQU 0x00000D12 ; MLC (L2) Class Of Service Mask 2
IA32_L2_QOS_MASK_3                  EQU 0x00000D13 ; MLC (L2) Class Of Service Mask 3
IA32_L2_QOS_MASK_4                  EQU 0x00000D14 ; MLC (L2) Class Of Service Mask 4
IA32_L2_QOS_MASK_5                  EQU 0x00000D15 ; MLC (L2) Class Of Service Mask 5
IA32_L2_QOS_MASK_6                  EQU 0x00000D16 ; MLC (L2) Class Of Service Mask 6
IA32_L2_QOS_MASK_7                  EQU 0x00000D17 ; MLC (L2) Class Of Service Mask 7

; ------------------------------------------------------------------------------
; SECTION: Architectural Security Capabilities & Secondary VM-Exit Controls
; ------------------------------------------------------------------------------
IA32_MISC_PACKAGE_CTLS                  EQU 0x000000BC ; Power Filtering Control Interface (R/W) [Package]
IA32_ARCH_CAPABILITIES                  EQU 0x0000010A ; Hardware Mitigations & Features Enumeration (R/O) [Thread]
IA32_VMX_EXIT_CTLS2                     EQU 0x00000493 ; Secondary VM-Exit Controls Allowed-1 Settings (R/O) [Thread]
MSR_THREAD_UARCH_CTL                    EQU 0x00000540 ; Thread Microarchitectural Control Barriers (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Microcode Execution Control Override
; ------------------------------------------------------------------------------
IA32_MCU_CONTROL                        EQU 0x00001406 ; Microcode Update Hardware Execution Control (R/W) [Core]

; ------------------------------------------------------------------------------
; SECTION: Master Processor Feature Toggles (SpeedStep & Turbo Control)
; ------------------------------------------------------------------------------
IA32_MISC_ENABLE                        EQU 0x000001A0 ; Master Processor Feature Toggles (R/W) [Thread]

















