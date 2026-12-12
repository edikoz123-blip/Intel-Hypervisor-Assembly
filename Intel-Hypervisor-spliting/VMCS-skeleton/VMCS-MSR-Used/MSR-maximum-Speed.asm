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

;												The code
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

; ------------------------------------------------------------------------------
; [1] SILICON CLOCK, TURBO & ZERO-SLEEP LATENCY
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


; ------------------------------------------------------------------------------
; [2] MEMORY & CACHE ACCELERATION (PAT, MTRR, FAST-STRINGS)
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


; ------------------------------------------------------------------------------
; [3] CLEAN 64-BIT BASES & CYCLE-EXACT TSC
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

; ------------------------------------------------------------------------------
; [4] INTEL RDT / CACHE ALLOCATION (DYNAMIC WAY-MASK, ZERO-#GP)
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

; ------------------------------------------------------------------------------
; [5] THERMAL INTERRUPT SILENCING & MSR-SPEED X2APIC CONTROLLER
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

; ==============================================================================
; [6] C1E FREQUENCY LOCK, UNTHROTTLED IPC & MPERF/APERF BASELINE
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





; ==============================================================================
; [8] SILENCE BACKGROUND PMU COUNTERS & BRANCH TRACE PIPELINE (MAXIMUM SPEED)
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


    










