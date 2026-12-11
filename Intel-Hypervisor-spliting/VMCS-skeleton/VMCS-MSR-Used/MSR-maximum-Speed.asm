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
;   UNIFIED FLAT SILICON SPEED, CACHE, QOS & X2APIC LAWS (SINGLE-PASS CPUID)
; ==============================================================================

apply_cpu_speed_laws:
; ==============================================================================
;   PRE-STEP: PACKED 64-BIT CPUID CACHE INTO R8 - R11 (ZERO OVERWRITES)
; ==============================================================================
; Packs 8x 32-bit CPUID outputs into 4x 64-bit registers (R8..R11):
;   R8  = [63:32] Leaf 1 ECX   | [31:0] Leaf 1 EDX
;   R9  = [63:32] Leaf 1 EBX   | [31:0] Leaf 1 EAX
;   R10 = [63:32] Leaf 6 ECX   | [31:0] Leaf 6 EAX
;   R11 = [63:32] Leaf 7 EDX   | [31:0] Leaf 7 EBX
; ==============================================================================
    mov eax, 1
    cpuid
    mov r8d, edx                                    ; R8[31:0]  = Leaf 1 EDX (Bit 22: ACPI/ClockMod)
    shl rcx, 32
    or  r8, rcx                                     ; R8[63:32] = Leaf 1 ECX (Bit 53: x2APIC, Bit 63: Hypervisor)

    mov r9d, eax                                    ; R9[31:0]  = Leaf 1 EAX (CPU Stepping/Model)
    shl rbx, 32
    or  r9, rbx                                     ; R9[63:32] = Leaf 1 EBX (Initial APIC ID & CLFLUSH size)

    mov eax, 6
    cpuid
    mov r10d, eax                                   ; R10[31:0]  = Leaf 6 EAX (Bit 0: APERF/MPERF, Bit 7: HWP)
    shl rcx, 32
    or  r10, rcx                                    ; R10[63:32] = Leaf 6 ECX (Bit 35: Energy-Perf Bias)

    mov eax, 7
    xor ecx, ecx
    cpuid
    mov r11d, ebx                                   ; R11[31:0]  = Leaf 7 EBX (Bit 0: FSGSBASE, Bit 1: TSC_ADJ, Bit 15: RDT)
    shl rdx, 32
    or  r11, rdx                                    ; R11[63:32] = Leaf 7 EDX (Bit 58: SPEC_CTRL, Bit 61: ARCH_CAPS)

; ==============================================================================
;   STEP A (GROUP 2): DIRECT SILICON CLOCK, TURBO & ZERO-SLEEP LATENCY
; ==============================================================================
    ; 1. IA32_CLOCK_MODULATION (0x19A) -> Force 100% Clock Duty-Cycle (R8 Bit 22)
    mov rax, (1 << 22)
    test r8, rax
    jz  .skip_clock_mod
    mov ecx, IA32_CLOCK_MODULATION
    mov eax, CLOCK_MODULATION_FULL_SPEED            ; 0x00000000 = 100% Duty Cycle
    xor edx, edx
    wrmsr
.skip_clock_mod:

    ; 2. MSR_PKG_CST_CONFIG_CONTROL (0xE2) -> Disable Deep Sleep (R8 Bit 63 == 0 & Bit 15 == 0)
    mov rax, (1 << 63)                              ; Bit 63 = Leaf 1 ECX Bit 31 (Hypervisor / Bochs)
    test r8, rax
    jnz .skip_pkg_cst
    mov ecx, MSR_PKG_CST_CONFIG_CONTROL
    rdmsr
    test eax, (1 << 15)                             ; Bit 15 = BIOS Lock Bit
    jnz .skip_pkg_cst
    and eax, 0xFFFFFFF0                             ; Clear Bits [3:0] -> C0/C1 Only (Zero Wake Latency)
    wrmsr
.skip_pkg_cst:

    ; 3. IA32_ENERGY_PERF_BIAS (0x1B0) -> Max Performance Policy (R10 Bit 35 = Leaf 6 ECX Bit 3)
    mov rax, (1 << 35)
    test r10, rax
    jz  .skip_epb
    mov ecx, IA32_ENERGY_PERF_BIAS
    mov eax, PERF_BIAS_MAX_SPEED                    ; 0x00000000 = Maximum Speed
    xor edx, edx
    wrmsr
.skip_epb:

    ; 4. IA32_PM_ENABLE (0x770) & IA32_HWP_REQUEST (0x774) -> Lock Turbo (R10 Bit 7)
    test r10d, (1 << 7)
    jz  .skip_hwp
    mov ecx, IA32_PM_ENABLE
    mov eax, 1                                      ; Bit 0 = Enable HWP
    xor edx, edx
    wrmsr

    mov ecx, IA32_HWP_CAPABILITIES
    rdmsr                                           ; AL = Highest Perf, AH = Guaranteed Perf
    movzx r14d, al
    movzx r15d, ah

    mov eax, r14d
    shl eax, 8                                      ; Bits [15:8] = Maximum_Performance
    or  eax, r15d                                   ; Bits [7:0]  = Minimum_Performance
    xor edx, edx                                    ; Bits [31:24] EPP = 0x00 (Max Turbo Speed)
    mov ecx, IA32_HWP_REQUEST
    wrmsr
.skip_hwp:

    ; ==========================================================================
    ; STEP B (GROUP 1): CACHE MAXIMIZATION & MEMORY SPEED (L1 / L2 / L3 WB)
    ; ==========================================================================
    ; Why: Forces the CPU to serve memory reads/writes directly from ultra-fast
    ;      on-die L1/L2/L3 caches (Write-Back) instead of waiting on slow DRAM.
    ; --------------------------------------------------------------------------

    ; 5. Lock Page Attribute Table (IA32_PAT = 0x277)
    ;    - Configured: 8x 8-bit memory type slots across EDX:EAX:
    ;        * PAT0 (Bits [2:0] in EAX)   = 0x06 (Write-Back - Default for all RAM pages)
    ;        * PAT1 (Bits [10:8] in EAX)  = 0x04 (Write-Through)
    ;        * PAT2 (Bits [18:16] in EAX) = 0x07 (Uncached Minus / UC-)
    ;        * PAT3 (Bits [26:24] in EAX) = 0x00 (Uncacheable - For MMIO / APIC)
    ;        * PAT4..PAT7 (in EDX)        = Mirror of PAT0..PAT3 for PAT-bit=1 entries
    mov ecx, MSR_IA32_PAT
    mov eax, 0x00070406                             ; Lower 32-bit: PAT0=WB(06), PAT1=WT(04), PAT2=UC-(07), PAT3=UC(00)
    mov edx, 0x00070406                             ; Upper 32-bit: PAT4=WB(06), PAT5=WT(04), PAT6=UC-(07), PAT7=UC(00)
    wrmsr

    ; 6. Lock Default Physical Memory Type (IA32_MTRR_DEF_TYPE = 0x2FF)
    ;    - Turned ON:  Bit 11 (MTRR Global Enable = 1)
    ;    - Turned OFF: Bit 10 (Fixed-Range MTRRs left untouched/preserved via RMW)
    ;    - Configured: Bits [2:0] = 0x06 (Write-Back default across all physical RAM)
    mov ecx, MSR_IA32_MTRR_DEF_TYPE
    rdmsr
    and eax, 0xFFFFFF00                             ; Clear old default memory type bits [7:0]
    or  eax, MTRR_DEF_WB_CLEAN                      ; Bit 11 (MTRR Enable) | 0x06 (Write-Back)
    wrmsr

    ; 7. Enable Hardware Fast-String Acceleration (IA32_MISC_ENABLE = 0x1A0)
    ;    - Turned ON:  Bit 0 (Fast-Strings Enable = 1 -> REP MOVS/STOS move full 64B cache lines)
    ;    - Preserved:  All other BIOS speed/turbo bits kept intact via Read-Modify-Write
    mov ecx, MSR_IA32_MISC_ENABLE
    rdmsr
    or  eax, MISC_FAST_STRINGS_ENABLE               ; Set Bit 0 (Fast Strings)
    wrmsr

    ; ==========================================================================
    ; STEP C (GROUP 3): CLEAN 64-BIT SEGMENT BASES & TSC_AUX
    ; ==========================================================================
    ; Why: Clears any leftover firmware pointers in Host FS/GS bases so Ring -1
    ;      starts completely clean, while Guest keeps zero-exit pass-through.
    ; --------------------------------------------------------------------------

    ; 8. Zero Host FS_BASE (0xC0000100), GS_BASE (0xC0000101) & KERNEL_GS_BASE (0xC0000102)
    ;    - Turned OFF: All 64 address bits cleared to 0x0000000000000000
    xor eax, eax
    xor edx, edx
    mov ecx, MSR_IA32_FS_BASE
    wrmsr
    mov ecx, MSR_IA32_GS_BASE
    wrmsr
    mov ecx, MSR_IA32_KERNEL_GS_BASE
    wrmsr

    ; 9. Set Core ID Signature in IA32_TSC_AUX (0xC0000103)
    ;    - Checked:    Extended CPUID 0x80000001 EDX Bit 27 (RDTSCP supported)
    ;    - Configured: Bits [31:0] = 0 (Logical Core #0 signature for cycle-exact RDTSCP)
    mov eax, 0x80000001
    cpuid
    test edx, (1 << 27)                             ; Bit 27 = RDTSCP Supported?
    jz  .skip_tsc_aux
    mov ecx, MSR_IA32_TSC_AUX
    xor eax, eax                                    ; Core ID = 0
    xor edx, edx
    wrmsr
.skip_tsc_aux:

    ; ==========================================================================
    ; STEP D (GROUP 4): INTEL RDT / L2 & L3 CACHE RESERVATION (R11D Bit 15)
    ; ==========================================================================
    ; Why: Physically partitions on-die L2/L3 cache ways so the Host Hypervisor
    ;      (CLOS 0) retains 100% cache capacity and the Guest (CLOS 1) cannot
    ;      evict Hypervisor code/tables or perform Prime+Probe cache attacks.
    ; --------------------------------------------------------------------------
    test r11d, (1 << 15)                            ; R11D Bit 15 = Leaf 7 EBX Bit 15 (RDT-A Supported)
    jz  .skip_rdt_qos

    mov eax, 0x10                                   ; Query CPUID Leaf 0x10 for RDT Resource Bitmask
    xor ecx, ecx
    cpuid
    mov r14d, ebx                                   ; R14D = RDT Mask (Bit 1 = L3 CAT, Bit 2 = L2 CAT)

    ; 10. Partition L3 Cache (LLC) Ways: CLOS 0 = Full (0xFFFFF), CLOS 1 = Tiny (0x03)
    ;     - Checked: R14D Bit 1 (L3 Cache Allocation supported)
    test r14d, (1 << 1)
    jz  .check_l2_qos
    mov ecx, IA32_L3_QOS_MASK_0
    mov eax, L3_QOS_HOST_FULL_MASK                  ; CLOS 0 (Host): 100% L3 Cache Ways unlocked
    xor edx, edx
    wrmsr
    mov ecx, IA32_L3_QOS_MASK_1
    mov eax, L3_QOS_GUEST_TINY_MASK                 ; CLOS 1 (Guest): Restricted to 2 L3 Ways (Anti-Flood)
    xor edx, edx
    wrmsr

.check_l2_qos:
    ; 11. Partition L2 Cache Ways: CLOS 0 = Full (0xFFFF), CLOS 1 = Tiny (0x03)
    ;     - Checked: R14D Bit 2 (L2 Cache Allocation supported)
    test r14d, (1 << 2)
    jz  .bind_host_clos0
    mov ecx, IA32_L2_QOS_MASK_0
    mov eax, L2_QOS_HOST_FULL_MASK                  ; CLOS 0 (Host): 100% L2 Cache Ways unlocked
    xor edx, edx
    wrmsr
    mov ecx, IA32_L2_QOS_MASK_1
    mov eax, L2_QOS_GUEST_TINY_MASK                 ; CLOS 1 (Guest): Restricted to 2 L2 Ways (Anti-Flood)
    xor edx, edx
    wrmsr

.bind_host_clos0:
    ; 12. Bind Host Hypervisor Thread to CLOS 0 in IA32_PQR_ASSOC (0xC8F)
    ;     - Turned OFF: Bits [9:0] (RMID = 0) & Bits [63:32] (CLOS = 0 -> Full Reserved Cache)
    mov ecx, MSR_IA32_PQR_ASSOC
    xor eax, eax                                    ; RMID = 0
    xor edx, edx                                    ; CLOS = 0 (100% Cache Reserved for Host)
    wrmsr
.skip_rdt_qos:

    ; ==========================================================================
    ; STEP E (GROUP 1D): X2APIC FAST INTERRUPTS & ZERO TSC DRIFT
    ; ==========================================================================
    ; Why: Eliminates BIOS clock offsets, stops non-critical thermal IRQs from
    ;      stalling execution, and switches the interrupt controller from slow
    ;      memory-mapped MMIO (xAPIC) to register-speed MSRs (x2APIC).
    ; --------------------------------------------------------------------------

    ; 13. Zero BIOS TSC Offset (IA32_TSC_ADJUST = 0x3B)
    ;     - Checked:    R11D Bit 1 (Leaf 7 EBX Bit 1 = IA32_TSC_ADJUST supported)
    ;     - Turned OFF: All 64 offset bits cleared to 0 (Cycle-exact RDTSC timing)
    test r11d, (1 << 1)                             ; R11D Bit 1 = IA32_TSC_ADJUST Supported?
    jz  .skip_tsc_drift
    mov ecx, IA32_TSC_ADJUST
    xor eax, eax                                    ; Zero out any BIOS TSC offset
    xor edx, edx
    wrmsr
.skip_tsc_drift:

    ; 14. Disable Non-Critical Thermal Interrupts (IA32_THERM_INTERRUPT = 0x19B)
    ;     - Checked:    R8D Bit 22 (Leaf 1 EDX Bit 22 = ACPI / Thermal Monitor supported)
    ;     - Turned OFF: Bits [24:0] = 0 (Stops software thermal threshold IRQs;
    ;                   hardware PROCHOT# thermal safety remains active automatically)
    test r8d, (1 << 22)                             ; R8D Bit 22 = Thermal Control Supported?
    jz  .skip_therm_irq
    mov ecx, IA32_THERM_INTERRUPT
    xor eax, eax                                    ; 0 = Zero thermal interrupt overhead
    xor edx, edx
    wrmsr
.skip_therm_irq:

    ; 15. Switch Local APIC from Legacy MMIO xAPIC to Ultra-Fast MSR x2APIC Mode
    ;     - Checked:    R8 Bit 53 (Leaf 1 ECX Bit 21 = x2APIC hardware supported)
    ;     - Turned ON:  IA32_APIC_BASE (0x1B) Bit 11 (APIC Global Enable) + Bit 10 (x2APIC Mode)
    ;     - Preserved:  Upper physical APIC base bits [35:12] kept intact via Read-Modify-Write
    mov rax, (1 << 53)                              ; Bit 53 = Leaf 1 ECX Bit 21 (x2APIC)
    test r8, rax
    jz  .skip_x2apic
    mov ecx, IA32_APIC_BASE
    rdmsr
    or  eax, APIC_BASE_X2APIC_ENABLE                ; Bit 11 (APIC Enable) | Bit 10 (x2APIC Mode)
    wrmsr

    ; 16. Enable x2APIC Software Unit (IA32_X2APIC_SIVR = 0x80F)
    ;     - Turned ON:  Bit 8 (APIC Software Enable = 1) + Bits [7:0] = 0xFF (Spurious Vector)
    ;     - Turned OFF: Bit 12 (EOI-Broadcast Suppression left 0 = standard broadcast)
    mov ecx, IA32_X2APIC_SIVR
    mov eax, (X2APIC_SIVR_ENABLE_BIT | 0xFF)        ; Bit 8 (Enable APIC) | Spurious Vector 0xFF
    xor edx, edx
    wrmsr

    ; 17. Mask Legacy 8259 PIC Pass-Through Pin (IA32_X2APIC_LVT_LINT0 = 0x835)
    ;     - Turned ON:  Bit 16 (Mask = 1 -> Blocks legacy external PIC interrupts)
    mov ecx, IA32_X2APIC_LVT_LINT0
    mov eax, X2APIC_LVT_MASKED_BIT                  ; Bit 16 = Mask Legacy 8259 PIC
    xor edx, edx
    wrmsr

    ; 18. Accept All Interrupt Priority Classes (IA32_X2APIC_TPR = 0x808)
    ;     - Turned OFF: Bits [7:0] = 0 (Task Priority 0 = zero interrupt masking delay)
    mov ecx, IA32_X2APIC_TPR
    xor eax, eax                                    ; Priority = 0 (Accept All IRQs)
    xor edx, edx
    wrmsr

    ; 19. Clear APIC Error Status Register (IA32_X2APIC_ESR = 0x828)
    ;     - Turned OFF: Bits [7:0] = 0 (Clears any boot-time APIC bus errors)
    mov ecx, IA32_X2APIC_ESR
    xor eax, eax                                    ; Clear APIC Error Status
    xor edx, edx
    wrmsr
.skip_x2apic:

    ; ==========================================================================
    ; STEP F (GROUPS 1E & 1F): C1E FREQUENCY LOCK, UNTHROTTLED IPC & MPERF/APERF
    ; ==========================================================================
    ; Why: Prevents frequency drops on short idle transitions (C1E), removes
    ;      speculative execution throttling in IA32_SPEC_CTRL for maximum IPC,
    ;      and resets hardware frequency counters (MPERF/APERF) for clean metrics.
    ; --------------------------------------------------------------------------

    ; 20. Disable C1E Auto-Downclocking (MSR_POWER_CTL = 0x1FC)
    ;     - Checked:    R8 Bit 63 == 0 (Leaf 1 ECX Bit 31: Real iron only; skips Bochs)
    ;     - Turned OFF: Bit 1 (C1E Enable = 0 -> Prevents core from dropping voltage/clock on idle)
    ;     - Preserved:  All other power/PROCHOT control bits kept intact via Read-Modify-Write
    mov rax, (1 << 63)                              ; Bit 63 = Leaf 1 ECX Bit 31 (Hypervisor / Bochs)
    test r8, rax
    jnz .skip_power_ctl
    mov ecx, MSR_POWER_CTL
    rdmsr
    and eax, POWER_CTL_C1E_DISABLE_MASK             ; Clear Bit 1 (~(1 << 1)) -> Keep peak frequency locked
    wrmsr
.skip_power_ctl:

    ; 21. Unthrottle Speculative Execution Pipeline (IA32_SPEC_CTRL = 0x48)
    ;     - Checked:    R11 Bit 58 (Leaf 7 EDX Bit 26 = IBRS / SPEC_CTRL supported)
    ;     - Turned OFF: Bit 0 (IBRS = 0), Bit 1 (STIBP = 0), Bit 2 (SSBD = 0)
    ;     - Why:        Zeroes all speculative pipeline barriers for maximum IPC & branch speed
    mov rax, (1 << 58)                              ; Bit 58 = Leaf 7 EDX Bit 26 (IA32_SPEC_CTRL)
    test r11, rax
    jz  .skip_spec_ctrl_speed
    mov ecx, IA32_SPEC_CTRL
    mov eax, SPEC_CTRL_MAX_SPEED_ZERO               ; 0x00000000 = Unthrottled branch & store pipeline
    xor edx, edx
    wrmsr
.skip_spec_ctrl_speed:

    ; 22. Reset Hardware Frequency Ratio Counters (IA32_MPERF = 0xE7 & IA32_APERF = 0xE8)
    ;     - Checked:    R10D Bit 0 (Leaf 6 EAX Bit 0 = Hardware Coordination Feedback MPERF/APERF)
    ;     - Turned OFF: All 64 counter bits zeroed to establish a clean Turbo ratio baseline
    test r10d, (1 << 0)                             ; R10D Bit 0 = MPERF / APERF Supported?
    jz  .skip_aperf_mperf
    xor eax, eax
    xor edx, edx
    mov ecx, IA32_MPERF                             ; Reset Maximum Performance Clock Counter to 0
    wrmsr
    mov ecx, IA32_APERF                             ; Reset Actual Performance Clock Counter to 0
    wrmsr
.skip_aperf_mperf:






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
;   STEP G: UNLOCK 512-BIT AVX-512 VECTORS, FSGSBASE & TLB CACHING (CR4 + XCR0)
; ==============================================================================
; Why: Unlocks 256-bit (YMM) & 512-bit (ZMM) vector registers (64 bytes/cycle),
;      enables zero-MSR RDFSBASE/WRFSBASE instructions, and keeps Hypervisor
;      page translations pinned in the TLB (CR4.PGE + CR4.PCIDE).
; Uses Packed CPUID Cache:
;   - R8  Bit 49 = Leaf 1 ECX Bit 17 (PCID)
;   - R8  Bit 58 = Leaf 1 ECX Bit 26 (XSAVE / XSETBV)
;   - R11 Bit 0  = Leaf 7 EBX Bit 0  (FSGSBASE)
; ------------------------------------------------------------------------------

    ; 1. Clear CR0.EM (Bit 2) & CR0.TS (Bit 3), Set CR0.MP (Bit 1)
    ;    - Mandatory before executing SSE / AVX / XSETBV (prevents #NM and #UD)
    mov rax, cr0
    and rax, ~((1 << 2) | (1 << 3))                 ; Turn OFF Bit 2 (EM=0) & Bit 3 (TS=0)
    or  rax, (1 << 1)                               ; Turn ON  Bit 1 (MP=1)
    mov cr0, rax

    ; 2. Enable Base SIMD & Global TLB Speed Bits in CR4 (PGE, OSFXSR, OSXMMEXCPT)
    mov rax, cr4
    or  rax, (CR4_PGE | CR4_OSFXSR | CR4_OSXMMEXCPT)

    ;    - Check R11D Bit 0 (Leaf 7 EBX Bit 0 = FSGSBASE Supported)
    test r11d, (1 << 0)
    jz  .no_fsgsbase
    or  rax, CR4_FSGSBASE                           ; Turn ON Bit 16 (Zero-MSR segment base speed)
.no_fsgsbase:

    ;    - Check R8 Bit 49 (Leaf 1 ECX Bit 17 = PCID Supported; safe since CR3[11:0] == 0)
    mov rcx, (1 << 49)
    test r8, rcx
    jz  .no_pcide
    or  rax, CR4_PCIDE                              ; Turn ON Bit 17 (Fast TLB context tagging)
.no_pcide:

    ;    - Check R8 Bit 58 (Leaf 1 ECX Bit 26 = XSAVE / XSETBV Supported)
    mov rcx, (1 << 58)
    test r8, rcx
    jz  .write_cr4_only
    or  rax, CR4_OSXSAVE                            ; Turn ON Bit 18 (Unlocks XSETBV & AVX/AVX-512)
    mov cr4, rax

    ; 3. Query Supported XCR0 Vector Bitmask via CPUID Leaf 0x0D, Subleaf 0
    mov eax, 0x0D
    xor ecx, ecx
    cpuid                                           ; EAX = Hardware-supported XCR0 bitmask
    mov r14d, eax                                   ; Save supported XCR0 mask in R14D

    ;    - Activate Maximum Vector Width (512-bit AVX-512 = 0xE7, or 256-bit AVX2 = 0x07)
    mov eax, XCR0_AVX512_FULL_MASK                  ; Request x87 + SSE + AVX + full AVX-512 (0xE7)
    and eax, r14d                                   ; Mask strictly with bits supported by silicon
    or  eax, (XCR0_X87 | XCR0_SSE)                  ; Ensure mandatory x87 (Bit 0) + SSE (Bit 1) are set
    xor ecx, ecx                                    ; ECX = 0 selects XCR0
    xor edx, edx                                    ; Upper 32 bits of XCR0 = 0
    xsetbv                                          ; Activate 256-bit / 512-bit Vector Execution Units!
    jmp .done_vector_speed

.write_cr4_only:
    mov cr4, rax
.done_vector_speed:


    ; Note on Remaining EQU Constants in Groups 1E/1F:
    ;   - IA32_TSC_DEADLINE (0x6E0): Armed dynamically later when scheduling cycle-exact timer IRQs.
    ;   - MSR_RAPL_POWER_UNIT (0x606): Read-Only hardware telemetry (never written).
    ;   - MSR_PKG_POWER_LIMIT (0x610): Left untouched to avoid #GP if BIOS locked Bit 63.
    ;   - IA32_RTIT_CTL (0x570): Left disabled (0) & trapped (1) inside MEM_MSR_BITMAP_BASE (0xD000).


    










