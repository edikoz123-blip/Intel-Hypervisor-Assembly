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


;												The code
;-----------------------------------------------------------------------------------------------------------
; ==============================================================================
;   FLAT SILICON SPEED & CACHE LAWS: GROUP 2 (CLOCK/TURBO) -> GROUP 1 (CACHE)
; ==============================================================================
apply_cpu_speed_laws:
    ; ==========================================================================
    ; STEP A (GROUP 2): DIRECT SILICON CLOCK, TURBO & ZERO-SLEEP LATENCY 
    ; ==========================================================================
    ; Note: they are giving the best for CPU so Im doing the second group first

    ; 1. Force 100% Clock Duty-Cycle (Disable Software Clock Modulation Throttling)
    ; Check CPUID Leaf 1 EDX Bit 22 (ACPI / Clock Modulation Supported)
    mov eax, 1
    cpuid
    test edx, (1 << 22)
    jz  .skip_clock_mod
    mov ecx, IA32_CLOCK_MODULATION
    mov eax, CLOCK_MODULATION_FULL_SPEED            ; 0x00000000 = 100% Duty Cycle
    xor edx, edx
    wrmsr
.skip_clock_mod:

    ; 2. Disable Deep Package C-States (C0/C1 Only -> Zero Interrupt Wake Latency)
    ; Note: MSR_PKG_CST_CONFIG_CONTROL (0xE2) is NOT in Bochs & may be BIOS-locked (Bit 15).
    ; Check CPUID Leaf 5 (MONITOR/MWAIT) & GenuineIntel hardware before touching 0xE2:
    mov eax, 1
    cpuid
    test ecx, (1 << 31)                             ; Bit 31 = Hypervisor / Emulator Present?
    jnz .skip_pkg_cst                               ; Skip 0xE2 inside Emulators (Bochs/QEMU)
    mov ecx, MSR_PKG_CST_CONFIG_CONTROL
    rdmsr
    test eax, (1 << 15)                             ; Bit 15 = BIOS Lock Bit Set?
    jnz .skip_pkg_cst                               ; If Locked by BIOS, do not write (avoids #GP)
    and eax, 0xFFFFFFF0                             ; Clear Package C-State Limit bits [3:0] -> C0/C1
    wrmsr
.skip_pkg_cst:

    ; 3. Set Energy-Performance Bias to 0 (Absolute Maximum Performance Profile)
    mov eax, 6
    cpuid
    mov r8d, eax                                    ; Save Leaf 6 EAX (HWP flags)
    mov r9d, ecx                                    ; Save Leaf 6 ECX (EPB flag)

    test r9d, (1 << 3)                              ; ECX Bit 3 = IA32_ENERGY_PERF_BIAS Supported?
    jz  .skip_epb
    mov ecx, IA32_ENERGY_PERF_BIAS
    mov eax, PERF_BIAS_MAX_SPEED                    ; 0x00000000 = Maximum Performance
    xor edx, edx
    wrmsr
.skip_epb:

    ; 4. Enable Modern Hardware P-States (HWP) & Lock EPP=0x00 (Max Turbo) if Supported
    test r8d, (1 << 7)                              ; EAX Bit 7 = HWP Base Supported (Skylake+)?
    jz  .skip_hwp
    mov ecx, IA32_PM_ENABLE
    mov eax, 1                                      ; Bit 0 = Enable HWP
    xor edx, edx
    wrmsr

    mov ecx, IA32_HWP_CAPABILITIES
    rdmsr                                           ; EAX[7:0] = Highest Performance Level
    movzx r10d, al                                  ; Extract Highest_Performance into R10D
    movzx r11d, ah                                  ; Extract Guaranteed_Performance into R11D

    ; Build IA32_HWP_REQUEST: Min=Guaranteed (Bits 7:0), Max=Highest (Bits 15:8), Desired=0 (Auto), EPP=0 (Max Speed)
    mov eax, r10d
    shl eax, 8                                      ; Bits [15:8] = Maximum_Performance
    or  eax, r11d                                   ; Bits [7:0]  = Minimum_Performance (No Downclocking!)
    xor edx, edx                                    ; Bits [31:24] EPP = 0x00 (Maximum Speed)
    mov ecx, IA32_HWP_REQUEST
    wrmsr
.skip_hwp:

    ; ==========================================================================
    ; STEP B (GROUP 1): CACHE MAXIMIZATION & MEMORY SPEED (L1 / L2 / L3 WB)
    ; ==========================================================================

    ; 5. Lock Page Attribute Table (IA32_PAT) -> Entry 0 = Write-Back (0x06)
    mov ecx, MSR_IA32_PAT
    mov eax, 0x00070406                             ; Lower 32-bit: PAT0=WB(06), PAT1=WT(04), PAT2=UC-(07), PAT3=UC(00)
    mov edx, 0x00070406                             ; Upper 32-bit: PAT4=WB(06), PAT5=WT(04), PAT6=UC-(07), PAT7=UC(00)
    wrmsr

    ; 6. Lock Default Physical Memory Type (IA32_MTRR_DEF_TYPE) -> Enable + Write-Back
    mov ecx, MSR_IA32_MTRR_DEF_TYPE
    rdmsr
    and eax, 0xFFFFFF00                             ; Clear old memory type bits [7:0]
    or  eax, MTRR_DEF_WB_CLEAN                      ; Set Bit 11 (MTRR Enable) | 0x06 (Write-Back)
    wrmsr

    ; 7. Enable Hardware Fast-String Acceleration (REP MOVS/STOS) in IA32_MISC_ENABLE
    mov ecx, MSR_IA32_MISC_ENABLE
    rdmsr
    or  eax, MISC_FAST_STRINGS_ENABLE               ; Set Bit 0 (Fast Strings)
    wrmsr














