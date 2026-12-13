[bits 64]
; btw you need to check out the VMCS and adapt it into the defenses you doing here!

;-------------------------------------------------------------------------------------------------------------------------
;           System Physical Memory Map (4KB Aligned Bare-Metal Layout)
;-------------------------------------------------------------------------------------------------------------------------
;Memory Structure:
; Legend:
;   * All regions are strictly non-overlapping and 4KB-page aligned.
;   * Protect 0x00000000 - 0x0009FFFF in Guest EPT (Unmapped / Host Exclusive).
; ==============================================================================

; in the future create TDX Intel feature also!

; ==============================================================================
;           SYSTEM PHYSICAL MEMORY MAP (4KB ALIGNED BARE-METAL LAYOUT)
; ==============================================================================
; Legend:
;   * Strictly non-overlapping, 4KB page-aligned physical layout.
;   * Low Memory (0x00005000 - 0x00099FFF): Host Exclusive (Unmapped in Guest EPT).
;   * High Memory (0x80000000+): Hardware-Encrypted SGX EPC Vault (PRMRR).
; ==============================================================================

; --- 1. Hypervisor Core, VMX & Descriptor Regions (0x00005000 - 0x00010FFF) ---
MEM_HYPERVISOR_CODE_BASE        EQU 0x00005000 ; 12KB (0x05000 - 0x07FFF): Hypervisor Core Code ([org 0x5000])
MEM_VMXON_REGION_BASE           EQU 0x00008000 ; 4KB  (0x08000 - 0x08FFF): VMXON Hardware Control Region
MEM_VMCS_REGION_BASE            EQU 0x00009000 ; 4KB  (0x09000 - 0x09FFF): Active Guest VMCS Region
MEM_VMCS_SHADOW_BASE            EQU 0x0000A000 ; 4KB  (0x0A000 - 0x0AFFF): Shadow VMCS Region (Nested VMX)
MEM_GDT_TSS_BASE                EQU 0x0000B000 ; 4KB  (0x0B000 - 0x0BFFF): Host GDT, TSS & Descriptor Pointers
MEM_IDT_FRED_BASE               EQU 0x0000C000 ; 4KB  (0x0C000 - 0x0CFFF): Host IDT / FRED Event Delivery Page
MEM_MSR_BITMAP_BASE             EQU 0x0000D000 ; 4KB  (0x0D000 - 0x0DFFF): MSR Permission Bitmap (Read/Write Traps)
MEM_IO_BITMAP_A_BASE            EQU 0x0000E000 ; 4KB  (0x0E000 - 0x0EFFF): I/O Port Bitmap A (Ports 0x0000 - 0x7FFF)
MEM_IO_BITMAP_B_BASE            EQU 0x0000F000 ; 4KB  (0x0F000 - 0x0FFFF): I/O Port Bitmap B (Ports 0x8000 - 0xFFFF)
MEM_VMCS_MSR_LISTS_BASE         EQU 0x00010000 ; 4KB  (0x10000 - 0x10FFF): VM-Entry / VM-Exit MSR Load/Store Lists

; --- 2. Extended & Guest Page Tables (0x00011000 - 0x00025FFF) ---
MEM_EPT_TABLES_BASE             EQU 0x00011000 ; 60KB (0x11000 - 0x1FFFF): EPT PML4, PDPT, and 10x PD Array
                                               ;      (0x20000 - 0x20FFF): 4KB Free Alignment Guard Page
MEM_GPT_TABLES_BASE             EQU 0x00021000 ; 20KB (0x21000 - 0x25FFF): Guest Page Tables (PML4, PDPT, PD, PT)

; --- 3. Hardware Cryptography: SGX Staging & Key Locker (0x00026000 - 0x0002AFFF) ---
MEM_SGX_STAGING_BASE            EQU 0x00026000 ; 16KB (0x26000 - 0x29FFF): SGX Unencrypted Host Staging Structures
MEM_KEYLOCKER_HANDLE_BASE       EQU 0x0002A000 ; 4KB  (0x2A000 - 0x2AFFF): 16B-aligned 64B Sealed Key Handle(s)

; --- 4. Free Host Scratch / Shadow Stack Pool (0x0002B000 - 0x00094FFF) ---
MEM_HOST_FREE_POOL_BASE         EQU 0x0002B000 ; 424KB(0x2B000 - 0x94FFF): Free Host RAM (CET Shadow Stack / Pools)

; --- 5. VT-d IOMMU & Virtual-APIC Hardware Region (0x00095000 - 0x00099FFF) ---
MEM_IOMMU_APIC_BASE             EQU 0x00095000 ; 20KB (0x95000 - 0x99FFF): VT-d Root/Context + Virtual-APIC Page

; --- 6. Silicon-Encrypted SGX EPC / PRMRR Vault (High Physical Memory) ---
MEM_SGX_EPC_BASE                EQU 0x80000000 ; 16KB (0x80000000 - 0x80003FFF): Encrypted EPC Region (PRMRR Base)


; ==============================================================================
;        OFFSET-BASED STRUCTURAL LAYOUT (CALCULATED AT ASSEMBLE-TIME)
; ==============================================================================

; --- 1. Host GDT, TSS & Descriptor Pointers (Anchored to MEM_GDT_TSS_BASE = 0x0B000) ---
GDT_BASE_ADDRESS                EQU (MEM_GDT_TSS_BASE + 0x0000) ; 0x0000B000 (64-Bit GDT)
TSS_BASE_ADDRESS                EQU (MEM_GDT_TSS_BASE + 0x0100) ; 0x0000B100 (64-Bit TSS)
GDTR_POINTER_ADDRESS            EQU (MEM_GDT_TSS_BASE + 0x0200) ; 0x0000B200 (10-Byte GDTR)
IDTR_POINTER_ADDRESS            EQU (MEM_GDT_TSS_BASE + 0x0210) ; 0x0000B210 (10-Byte IDTR)

; --- 2. Host IDT & FRED Event Delivery (Anchored to MEM_IDT_FRED_BASE = 0x0C000) ---
IDT_BASE_ADDRESS                EQU (MEM_IDT_FRED_BASE + 0x0000); 0x0000C000 - 0x0000CFFF (256 * 16B)

; --- 3. MSR & I/O Permission Bitmaps (Anchored to 0x0D000 - 0x0FFFF) ---
MSR_BITMAP_ADDRESS              EQU (MEM_MSR_BITMAP_BASE  + 0x0000) ; 0x0000D000
IO_BITMAP_A_ADDRESS             EQU (MEM_IO_BITMAP_A_BASE + 0x0000) ; 0x0000E000
IO_BITMAP_B_ADDRESS             EQU (MEM_IO_BITMAP_B_BASE + 0x0000) ; 0x0000F000

; --- 4. VMCS Auto-MSR Swap Lists (Anchored to MEM_VMCS_MSR_LISTS_BASE = 0x10000) ---
VMCS_EXIT_MSR_STORE_ADDR        EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0000) ; 0x00010000 (16B-aligned)
VMCS_EXIT_MSR_LOAD_ADDR         EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0100) ; 0x00010100 (16B-aligned: Host CLOS 0)
VMCS_ENTRY_MSR_LOAD_ADDR        EQU (MEM_VMCS_MSR_LISTS_BASE + 0x0200) ; 0x00010200 (16B-aligned: Guest CLOS 1)

; --- 5. EPT - Extended Page Tables (Anchored to MEM_EPT_TABLES_BASE = 0x11000) ---
EPT_PML4_BASE_ADDRESS           EQU (MEM_EPT_TABLES_BASE + 0x0000) ; 0x00011000
EPT_PDPT_BASE_ADDRESS           EQU (MEM_EPT_TABLES_BASE + 0x1000) ; 0x00012000
EPT_PD_ARRAY_START              EQU (MEM_EPT_TABLES_BASE + 0x2000) ; 0x00013000 - 0x0001CFFF (10x PD)

; --- 6. GPT - Guest Page Tables (Anchored to MEM_GPT_TABLES_BASE = 0x21000) ---
GPT_PML4_BASE_ADDRESS           EQU (MEM_GPT_TABLES_BASE + 0x0000) ; 0x00021000
GPT_PDPT_BASE_ADDRESS           EQU (MEM_GPT_TABLES_BASE + 0x1000) ; 0x00022000
GPT_PD_BASE_ADDRESS             EQU (MEM_GPT_TABLES_BASE + 0x2000) ; 0x00023000
GPT_PT_BASE_ADDRESS             EQU (MEM_GPT_TABLES_BASE + 0x3000) ; 0x00024000

; --- 7. SGX Host Staging Structures (Anchored to MEM_SGX_STAGING_BASE = 0x26000) ---
SGX_PAGEINFO_ADDRESS            EQU (MEM_SGX_STAGING_BASE + 0x0000) ; 0x00026000 (32B-aligned)
SGX_SECINFO_ADDRESS             EQU (MEM_SGX_STAGING_BASE + 0x0040) ; 0x00026040 (64B-aligned)
SGX_SECS_TEMPLATE_ADDRESS       EQU (MEM_SGX_STAGING_BASE + 0x0100) ; 0x00026100 (SECS Template)
SGX_TCS_TEMPLATE_ADDRESS        EQU (MEM_SGX_STAGING_BASE + 0x1000) ; 0x00027000 (4KB-aligned TCS)
SGX_SIGSTRUCT_ADDRESS           EQU (MEM_SGX_STAGING_BASE + 0x2000) ; 0x00028000 (4KB-aligned 1808B)
SGX_EINITTOKEN_ADDRESS          EQU (MEM_SGX_STAGING_BASE + 0x3000) ; 0x00029000 (512B-aligned 304B)

; --- 8. Intel Key Locker Sealed Handles (Anchored to MEM_KEYLOCKER_HANDLE_BASE = 0x2A000) ---
KL_SEALED_HANDLE_0_ADDRESS      EQU (MEM_KEYLOCKER_HANDLE_BASE + 0x0000) ; 0x0002A000 (64B Handle #0)
KL_SEALED_HANDLE_1_ADDRESS      EQU (MEM_KEYLOCKER_HANDLE_BASE + 0x0040) ; 0x0002A040 (64B Handle #1)

; --- 9. VT-d IOMMU & Virtual-APIC (Anchored to MEM_IOMMU_APIC_BASE = 0x95000) ---
IOMMU_ROOT_TABLE_ADDRESS        EQU (MEM_IOMMU_APIC_BASE + 0x0000) ; 0x00095000
IOMMU_CONTEXT_TABLE_ADDRESS     EQU (MEM_IOMMU_APIC_BASE + 0x1000) ; 0x00096000
VIRTUAL_APIC_PAGE_ADDRESS       EQU (MEM_IOMMU_APIC_BASE + 0x2000) ; 0x00097000
APIC_ACCESS_PAGE_ADDRESS        EQU (MEM_IOMMU_APIC_BASE + 0x3000) ; 0x00098000
POSTED_INTERRUPT_DESC_ADDRESS   EQU (MEM_IOMMU_APIC_BASE + 0x4000) ; 0x00099000

; --- 10. Hardware-Encrypted SGX EPC Pages (Anchored to MEM_SGX_EPC_BASE = 0x80000000) ---
SGX_EPC_SECS_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x0000)    ; 0x80000000 (4KB Encrypted SECS)
SGX_EPC_TCS_ADDRESS             EQU (MEM_SGX_EPC_BASE + 0x1000)    ; 0x80001000 (4KB Encrypted TCS)
SGX_EPC_CODE_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x2000)    ; 0x80002000 (4KB Encrypted Code)
SGX_EPC_DATA_ADDRESS            EQU (MEM_SGX_EPC_BASE + 0x3000)    ; 0x80003000 (4KB Encrypted Vault)
; ==============================================================================


;-------------------------------------------------------------------------------------------------------------------------
; Unified Architecture File — Consolidated into modular blocks for maximum clarity, strict alignment, and easy navigation.
; Enjoy exploring the codebase — built to be as clean and resilient as possible.
;------------------------------------------------------------------------------------------------------------------------

;Check them after you finish the MSRS (they are more important)

; ==============================================================================
;        EXTENDED INTERRUPT, FRED, TIMING & SYSTEM CONTROL MSRS (EQU)
; ==============================================================================
; ------------------------------------------------------------------------------
;    DIRECT FAST SYSTEM CALL PIPELINES (ZERO-INTERRUPT RING TRANSITIONS)
; ------------------------------------------------------------------------------

;                           32 bit (protect mode)
; ------------------------------------------------------------------------------
MSR_IA32_SYSENTER_CS                    EQU 0x00000174 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 CS
MSR_IA32_SYSENTER_ESP                   EQU 0x00000175 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 Stack
MSR_IA32_SYSENTER_EIP                   EQU 0x00000176 ; [32-Bit PM: YES] [R/W] Fast SYSENTER Ring 0 Entry

;                           64 bit (long mode)
; ------------------------------------------------------------------------------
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

; ==============================================================================
; [BITMAPS] MSR & I/O PERMISSION BITMAPS POPULATION + VMCS WIRING
;      Purpose:
;        1. Configures IO_BITMAP_A (0x0E000) & IO_BITMAP_B (0x0F000) to allow
;           harmless guest I/O while trapping PCI Configuration Space (0xCF8-0xCFF)
;           and CMOS/RTC ports (0x70-0x71) so Guest cannot bypass IOMMU or clock.
;        2. Configures MSR_BITMAP (0x0D000) to allow fast Guest SYSCALL/FS/GS ops
;           (Bit = 0), while trapping all critical security MSRs (Bit = 1) such as
;           IA32_FEATURE_CONTROL (0x3A), TSX_CTRL (0x122), TME (0x982), RDT (0xC8F),
;           and EFER (0xC0000080) so Guest cannot disable NXE or VMX protections.
; ==============================================================================

setup_msr_and_io_bitmaps:
    ; --------------------------------------------------------------------------
    ; 1. Zero-Initialize All 3 Bitmap Pages (12KB = 1536 QWORDs: 0x0D000 - 0x0FFFF)
    ;    * Default State = 0 (Pass-through: zero VM-Exit overhead on normal ops).
    ; --------------------------------------------------------------------------
    mov rdi, MEM_MSR_BITMAP_BASE            ; 0x0000D000
    mov ecx, 1536                           ; 3 * 4096 bytes / 8 = 1536 QWORDs
    xor eax, eax
    rep stosq

    ; --------------------------------------------------------------------------
    ; 2. Trap Dangerous Hardware I/O Ports in IO_BITMAP_A (0x0000E000)
    ;    * Each bit N corresponds directly to I/O Port N (0x0000 - 0x7FFF).
    ;    * Ports 0x70 - 0x71: CMOS RAM / NMI Mask Control (Prevent NMI disabling!)
    ;    * Ports 0xCF8 - 0xCFF: PCI Configuration Address/Data (Block raw DMA/PCIe!)
    ; --------------------------------------------------------------------------
    mov rdi, IO_BITMAP_A_ADDRESS            ; 0x0000E000
    bts dword [rdi], 0x70                   ; Trap CMOS Address Port 0x70
    bts dword [rdi], 0x71                   ; Trap CMOS Data Port 0x71

    ; Trap full 8-port PCI Configuration block (0xCF8 .. 0xCFF):
    ; Byte offset = 0xCF8 / 8 = 0x19F (415), Bit 0..7 = Ports 0xCF8..0xCFF!
    mov byte [rdi + (0xCF8 / 8)], 0xFF      ; Trap all 8 PCI Config ports in 1 byte!

    ; --------------------------------------------------------------------------
    ; 3. Trap Critical Security & Architecture MSRs in MSR_BITMAP (0x0000D000)
    ;    * Layout:
    ;      - Read Low   (0x0000..0x1FFF) -> Base + 0x000
    ;      - Read High  (0xC0000000..0xC0001FFF) -> Base + 0x400
    ;      - Write Low  (0x0000..0x1FFF) -> Base + 0x800
    ;      - Write High (0xC0000000..0xC0001FFF) -> Base + 0xC00
    ; --------------------------------------------------------------------------
    mov rdi, MSR_BITMAP_ADDRESS             ; 0x0000D000

    ; --- 3.1 Trap Low MSR Writes (Offset +0x800) & Reads (Offset +0x000) ---
    ; Trap IA32_APIC_BASE (0x1B) Write -> Prevent Guest from relocating/disabling APIC
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x1B

    ; Trap IA32_FEATURE_CONTROL (0x3A) Read & Write -> Hide VMX/SGX capabilities
    bts dword [rdi + MSR_BITMAP_READ_LOW_OFFSET],  0x3A
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x3A

    ; Trap IA32_SPEC_CTRL (0x48) & ARCH_CAPABILITIES (0x10A) -> Enforce Spectre locks
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x48
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x10A

    ; Trap IA32_TSX_CTRL (0x122) Read & Write -> Keep TSX hidden & locked from Guest
    bts dword [rdi + MSR_BITMAP_READ_LOW_OFFSET],  0x122
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x122

    ; Trap IA32_DEBUGCTL (0x1D9) & IA32_RTIT_CTL (0x570) -> Prevent trace tampering
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x1D9
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x570

    ; Trap CET Supervisor MSRs (0x6A2, 0x6A4, 0x6A8) -> Protect Host Shadow Stack
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x6A2
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x6A4
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x6A8

    ; Trap TME/MKTME (0x981 - 0x984) & RDT CLOS (0xC8F) -> Protect RAM keys & Cache Ways
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x981
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0x982
    bts dword [rdi + MSR_BITMAP_WRITE_LOW_OFFSET], 0xC8F

    ; --- 3.2 Trap High MSR Writes (Offset +0xC00) ---
    ; Trap IA32_EFER (0xC0000080 -> Index 0x80) Write -> Block Guest from clearing NXE!
    bts dword [rdi + MSR_BITMAP_WRITE_HIGH_OFFSET], 0x80

    ; --------------------------------------------------------------------------
    ; 4. Commit Bitmap Physical Addresses & Enable Flags into Active VMCS
    ; --------------------------------------------------------------------------
    mov eax, VMCS_CTRL_IO_BITMAP_A          ; 0x00002000
    mov rdx, IO_BITMAP_A_ADDRESS            ; 0x0000E000
    vmwrite rax, rdx

    mov eax, VMCS_CTRL_IO_BITMAP_B          ; 0x00002002
    mov rdx, IO_BITMAP_B_ADDRESS            ; 0x0000F000
    vmwrite rax, rdx

    mov eax, VMCS_CTRL_MSR_BITMAP           ; 0x00002004
    mov rdx, MSR_BITMAP_ADDRESS             ; 0x0000D000
    vmwrite rax, rdx

    ; Activate Bit 25 (Use I/O Bitmaps) & Bit 28 (Use MSR Bitmaps) in Primary Controls (0x4002)
    mov eax, 0x00004002                     ; VMCS_PROCBASED_CTLS
    vmread rdx, rax
    or  edx, (VMCS_CTRL_CPU_EXEC_USE_IO_BITMAPS | VMCS_CTRL_CPU_EXEC_USE_MSR_BITMAPS)
    vmwrite rax, rdx

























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



















;-------------------------------------------------------------------------------------------------------------------------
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
MEM_SGX_PAGEINFO_BASE           EQU 0x00026000  ; 32B-aligned PAGEINFO + 64B-aligned SECINFO
MEM_SGX_SECS_TEMPLATE           EQU 0x00026100  ; 4KB-aligned SECS Source Template
MEM_SGX_TCS_TEMPLATE            EQU 0x00027000  ; 4KB-aligned TCS Source Template
MEM_SGX_SIGSTRUCT_BASE          EQU 0x00028000  ; 4KB-aligned 1808B RSA-3072 SIGSTRUCT
MEM_SGX_EINITTOKEN_BASE         EQU 0x00029000  ; 512B-aligned 304B EINITTOKEN

; Hardware-Encrypted EPC / PRMRR Pages (NEVER map this range into Guest EPT!):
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
; SILICON CHAOS KEYGEN V2 (CPUID R8-R11 + SENSORS + FIXED_CTR + RDSEED + VAES)
; Inputs:  R8, R9, R10, R11 = Cached CPUID Silicon Fingerprint
; Output:  YMM0 = 256-Bit Hardware-Bound Cryptographic Key (Zero RAM Touch!)
; Clobbers: RAX, RBX, RCX, RDX, R12, R13, R14, R15, XMM0, XMM1
; ==============================================================================
; ==============================================================================
; UNIFIED SILICON CHAOS KEYGEN + INTEL KEY LOCKER ENGINE (FLAT, ZERO-STACK)
; Size: ~320 Bytes | Runtime: < 300ns | Zero RAM Key Exposure
; ==============================================================================


gen_and_seal_silicon_key:
    ; 1. Non-Linear Mixing of Cached CPUID Fingerprint (R8..R11)
    mov rdx, r8
    xor rdx, r10
    mulx r15, r14, r9                       ; R15:R14 = (R8 ^ R10) * R9
    xor r14, r11
    rorx r15, r15, 29
    xor r14, r15

    ; 2. Harvest Thermal (0x19C), Voltage (0x198) & RDTSC (Skip MSRs if in QEMU)
    rdtsc
    shl rdx, 32
    or  rax, rdx
    mov r12, rax                            ; Base jitter = RDTSC

    bt  r8, 63                              ; Bit 63 = Hypervisor/QEMU present?
    jc  .skip_hw_sensors                    ; Prevent #GP in emulators
    mov ecx, 0x19C                          ; IA32_THERM_STATUS
    rdmsr
    mov r12d, eax
    mov ecx, 0x198                          ; IA32_PERF_STATUS
    rdmsr
    shl rax, 32
    or  r12, rax
    rdtsc
    shl rdx, 32
    or  rax, rdx
.skip_hw_sensors:
    mulx r13, r12, r12                      ; R13:R12 = Sensors * RDTSC
    xor r14, r12
    xor r15, r13

    ; 3. Harvest Architectural FIXED_CTR0..1 (0x309-0x30A) & Shut Down Immediately
    mov eax, 0x0A
    cpuid
    cmp al, 2
    jb  .harvest_rdseed
    mov ecx, 0x38D
    mov eax, 0x00000011
    xor edx, edx
    wrmsr
    mov ecx, 0x38F
    mov edx, 0x00000003
    wrmsr
    mov ecx, 0x309
    rdmsr
    shl rdx, 32
    or  rax, rdx
    xor r14, rax
    mov ecx, 0x30A
    rdmsr
    shl rdx, 32
    or  rax, rdx
    xor r15, rax
    xor eax, eax
    xor edx, edx
    mov ecx, 0x38F                          ; Shut down PMU immediately (0 overhead)
    wrmsr

    ; 4. Fuse True Thermal Noise (RDSEED) + 4-Round VAES Whitening -> YMM0
.harvest_rdseed:
.s0: rdseed rax
    jnc .s0
    xor rax, r14
    vmovq xmm0, rax
.s1: rdseed rdx
    jnc .s1
    xor rdx, r15
    vpinsrq xmm0, xmm0, rdx, 1
.s2: rdseed rax
    jnc .s2
    rorx r14, r14, 17
    xor rax, r14
    vmovq xmm1, rax
.s3: rdseed rdx
    jnc .s3
    rorx r15, r15, 41
    xor rdx, r15
    vpinsrq xmm1, xmm1, rdx, 1

    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0
    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0
    vinserti128 ymm0, ymm0, xmm1, 1         ; YMM0 = 256-Bit Silicon Chaos Key

; ==============================================================================
; [15] INTEL TSX (RTM) ATOMIC HARDWARE TRANSACTION ENGINE (ZERO-STACK)
;      Purpose: Executes multi-core memory updates (e.g., EPT / Vault pointers)
;               atomically inside L1 Cache via XBEGIN/XEND with automatic
;               hardware rollback on conflict and LOCK-based fallback if no RTM.
;      Inputs:  RDI = Target 64-bit Memory Address to update atomically
;               RSI = New 64-bit Value to commit
;      Clobbers: RAX, RBX, RCX, RDX
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; TSX Abort Status Bitmasks returned in EAX upon hardware rollback:
;defines:
TSX_STATUS_EXPLICIT_ABORT               EQU (1 << 0)    ; Bit 0: Aborted via XABORT
TSX_STATUS_RETRY_POSSIBLE               EQU (1 << 1)    ; Bit 1: Transient conflict -> Safe to retry
TSX_STATUS_CONFLICT                     EQU (1 << 2)    ; Bit 2: Another core touched same cache line
TSX_STATUS_CAPACITY_OVERFLOW            EQU (1 << 3)    ; Bit 3: Transaction exceeded L1 Cache size
TSX_STATUS_DEBUG_TRAP                   EQU (1 << 4)    ; Bit 4: Debug breakpoint / trap hit
;-------------------------------------------------------------------------------------------------------------------------


tsx_atomic_commit_qword:
    ; 1. Verify Hardware RTM (TSX) Support (CPUID Leaf 7.0 EBX[11])
    mov eax, 7
    xor ecx, ecx
    cpuid
    bt  ebx, 11                             ; Bit 11 = RTM (Restricted Transactional Memory)?
    jnc .atomic_lock_fallback               ; Fallback to hardware LOCK if CPU/QEMU lacks TSX

    ; Ensure IA32_TSX_CTRL (0x122) is unlocked (0x00) for Ring -1 Host
    bt  edx, 29                             ; IA32_ARCH_CAPABILITIES supported?
    jnc .begin_tsx_loop
    mov ecx, 0x0000010A
    rdmsr
    bt  eax, 7                              ; TSX_CTRL MSR present?
    jnc .begin_tsx_loop
    mov ecx, 0x00000122                     ; IA32_TSX_CTRL
    xor eax, eax
    xor edx, edx                            ; Enable RTM for Ring -1 Host
    wrmsr

    ; 2. Hardware Transactional Execution Loop (Up to 8 retries on cache conflict)
.begin_tsx_loop:
    mov ecx, 8                              ; Max retry budget before falling back to LOCK

.tsx_retry:
    xbegin .tsx_abort_handler               ; Start Hardware Transaction (CPU tracks L1 reads/writes)

    ; ---> [CRITICAL ATOMIC SECTION INSIDE SILICON L1 CACHE] <---
    ; Example: Verify target slot isnt locked by another core, then write new value
    mov rax, [rdi]
    test rax, 1                             ; Check Bit 0 (Custom busy/tamper bit)
    jnz .trigger_explicit_abort             ; Roll back immediately if busy bit is set!
    mov [rdi], rsi                          ; Staged in L1 Cache (Invisible to other cores yet)
    ; ---> [END OF TRANSACTIONAL SECTION] <---

    xend                                    ; Atomically commit ALL changes to memory in 1 cycle!
    jmp .tsx_commit_done

.trigger_explicit_abort:
    xabort 0xFF                             ; Force hardware rollback with custom code 0xFF in EAX[31:24]

    ; 3. Hardware Rollback Handler (CPU jumps here automatically on conflict/fault)
.tsx_abort_handler:
    ; EAX holds hardware abort reason bits (Bit 1 = Retry possible)
    test eax, TSX_STATUS_RETRY_POSSIBLE     ; Was it a transient cache-line conflict?
    jz  .atomic_lock_fallback               ; Permanent abort (capacity/fault) -> Use LOCK fallback
    pause                                   ; Brief SMT pipeline yield before retry
    dec ecx
    jnz .tsx_retry

    ; 4. Guaranteed Hardware-Locked Fallback (Runs if TSX absent or retry budget exhausted)
.atomic_lock_fallback:
.lock_cas_loop:
    mov rax, [rdi]                          ; Reload fresh value on every spin!
    test rax, 1                             ; Check busy bit
    jz  .try_cas
    pause                                   ; Prevent pipeline stall while spinning
    jmp .lock_cas_loop
.try_cas:
    lock cmpxchg [rdi], rsi                 ; Hardware Cache-Line Atomic Compare-And-Swap
    jnz .lock_cas_loop                      ; Retry if another core modified [RDI] first


.tsx_commit_done:
    xor eax, eax
    xor ecx, ecx

; ==============================================================================
; [SGX-FINAL] BARE-METAL SGX STRUCTURE POPULATOR & ENCLAVE BUILDER (FLAT ASM)
; Populates SECS, TCS, SECINFO, PAGEINFO, EINITTOKEN at 0x00026000 - 0x00029FFF,
; then executes ENCLS (ECREATE -> EADD -> EEXTEND -> EINIT) into 0x80000000.
; Note: Requires sgx_sigstruct.bin loaded at 0x00028000 (SGX_SIGSTRUCT_ADDRESS).
; ==============================================================================

sgx_build_and_init_enclave:
    ; 1. Zero-Initialize SGX Staging Area (0x26000 - 0x27FFF: PAGEINFO, SECS, TCS)
    ;    (Preserves 0x28000 where pre-generated SIGSTRUCT is loaded!)
    mov rdi, MEM_SGX_STAGING_BASE           ; 0x00026000
    mov ecx, 1024                           ; 1024 QWORDs = 8192 Bytes (0x26000 - 0x27FFF)
    xor eax, eax
    rep stosq

    ; 2. Populate SECS Template at SGX_SECS_TEMPLATE_ADDRESS (0x00026100)
    mov rdi, SGX_SECS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_SECS.size], 0x00004000             ; 16KB Virtual Size (Power of 2)
    mov qword [rdi + SGX_SECS.baseaddr], MEM_SGX_EPC_BASE   ; 0x80000000 (Aligned to size)
    mov dword [rdi + SGX_SECS.ssaframesize], 1              ; 1 Page (4KB) for State Save Area
    mov dword [rdi + SGX_SECS.miscselect], 0                ; No extended AEX info
    mov qword [rdi + SGX_SECS.attributes], SECS_ATTR_MODE64BIT ; 0x04 (64-Bit Mode, No Debug!)
    mov qword [rdi + SGX_SECS.xfrm], 0x00000007             ; x87 + SSE + AVX state enabled
    mov word  [rdi + SGX_SECS.isvprodid], 1                 ; Custom Product ID = 1
    mov word  [rdi + SGX_SECS.isvsvn], 1                    ; Custom SVN = 1

    ; 3. Execute ENCLS [ECREATE] -> Creates Encrypted SECS at 0x80000000
    mov rbx, SGX_PAGEINFO_ADDRESS           ; 0x00026000 (32B-aligned)
    mov qword [rbx + SGX_PAGEINFO.linaddr], 0
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_SECS_TEMPLATE_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secinfo], 0
    mov qword [rbx + SGX_PAGEINFO.secs], 0

    mov eax, ENCLS_ECREATE                  ; Leaf 0x00
    mov rcx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    encls

    ; 4. Populate TCS Template (0x00027000) & Add via ENCLS [EADD] -> 0x80001000
    mov rdi, SGX_TCS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_TCS.state], 0                      ; Must be 0 (Inactive)
    mov qword [rdi + SGX_TCS.flags], 0                      ; Block debug single-stepping
    mov qword [rdi + SGX_TCS.ossa], 0x00003000              ; SSA Page at Base + 0x3000
    mov dword [rdi + SGX_TCS.cssa], 0
    mov dword [rdi + SGX_TCS.nssa], 1
    mov qword [rdi + SGX_TCS.oentry], 0x00002000            ; Entry RIP = Base + 0x2000 (Code Page!)
    mov dword [rdi + SGX_TCS.fslimit], 0xFFFFFFFF
    mov dword [rdi + SGX_TCS.gslimit], 0xFFFFFFFF

    mov rdx, SGX_SECINFO_ADDRESS            ; 0x00026040 (64B-aligned)
    mov qword [rdx + SGX_SECINFO.flags], SECINFO_PT_TCS     ; Page Type = PT_TCS (0x0100)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_TCS_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_TCS_TEMPLATE_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_TCS_ADDRESS            ; 0x80001000
    encls

    ; 5. Add Enclave Secret Code Page via ENCLS [EADD] -> 0x80002000
    mov rdx, SGX_SECINFO_ADDRESS
    mov qword [rdx + SGX_SECINFO.flags], (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_X)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_CODE_ADDRESS
    lea rax, [rel enclave_secret_payload]   ; 4KB-aligned source code page
    mov qword [rbx + SGX_PAGEINFO.srcpge], rax
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_CODE_ADDRESS           ; 0x80002000
    encls

    ; 6. Add SSA / Vault Data Page via ENCLS [EADD] -> 0x80003000
    mov rdx, SGX_SECINFO_ADDRESS
    mov qword [rdx + SGX_SECINFO.flags], (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_W)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_DATA_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_TCS_TEMPLATE_ADDRESS ; Clean zeroed 4KB page
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_DATA_ADDRESS           ; 0x80003000
    encls

    ; 7. Measure All 3 EPC Pages (TCS + CODE + DATA = 48 chunks of 256B) via EEXTEND
    mov r14, SGX_EPC_TCS_ADDRESS            ; Start at 0x80001000
    mov r15d, 48                            ; 48 * 256B = 12,288 Bytes (3 full 4KB pages)
.sgx_extend_loop:
    mov eax, ENCLS_EEXTEND                  ; Leaf 0x0B
    mov rbx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    mov rcx, r14
    encls
    add r14, 256
    dec r15d
    jnz .sgx_extend_loop

    ; 8. Prepare Minimal EINITTOKEN (0x00029000) & Activate via ENCLS [EINIT]
    mov rdi, SGX_EINITTOKEN_ADDRESS         ; 0x00029000 (512B-aligned)
    mov ecx, 38                             ; 38 QWORDs = 304 Bytes
    xor eax, eax
    rep stosq
    mov dword [SGX_EINITTOKEN_ADDRESS], 1   ; .valid = 1 (Bypassed when PubKey == 0x8C-0x8F)

    mov eax, ENCLS_EINIT                    ; Leaf 0x02
    mov rbx, SGX_SIGSTRUCT_ADDRESS          ; 0x00028000 (1808B RSA-3072 Signed SIGSTRUCT)
    mov rcx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    mov rdx, SGX_EINITTOKEN_ADDRESS         ; 0x00029000
    encls                                   ; EAX == 0 -> Enclave Cryptographically Verified!
    test eax, eax
    jnz .sgx_init_error

    ; ---> SGX ENCLAVE IS NOW 100% BUILT, SIGNED & LOCKED IN SILICON! <---
    jmp .sgx_build_complete

.sgx_init_error:
    ; EAX holds exact Intel SGX error code (e.g. 2 = Invalid SIGSTRUCT, 16 = Invalid Measurement)
    cli
    hlt

.sgx_build_complete:


; ==============================================================================
; [SGX-ASM-PART-1] PURE ASSEMBLY HARDWARE SHA-256 (SHA-NI) & MRENCLAVE ENGINE
; Computes exact Intel SGX MRENCLAVE digest (ECREATE + EADD + EEXTEND) and
; PubKey SHA-256 hash in pure flat assembly — zero Python, zero OS, zero stack.
; Scratch State Area: 0x0002B000 - 0x0002B3FF (Inside MEM_HOST_FREE_POOL_BASE)
; ==============================================================================

SHA256_CTX_BASE                         EQU 0x0002B000  ; 0x00..0x1F: State (A..H), 0x20..0x27: ByteCount
SHA256_BLOCK_BUF                        EQU 0x0002B040  ; 64-Byte Staging Block (16B-aligned)
SGX_PUBKEY_HASH_OUT                     EQU 0x0002B080  ; 32-Byte Output for MSR 0x8C-0x8F
SGX_MRENCLAVE_OUT                       EQU 0x0002B0A0  ; 32-Byte Output for SIGSTRUCT.enclavehash

; ------------------------------------------------------------------------------
; 1. SHA-256 HARDWARE COMPRESSION (1 BLOCK = 64 BYTES IN [SHA256_BLOCK_BUF])
;    Uses Intel SHA-NI (SHA256RNDS2, SHA256MSG1, SHA256MSG2) — ~45 Cycles/Block!
; ------------------------------------------------------------------------------

;                         using SHA-NI (Intel SHA Extensions) & SIGSTRUCT 
;------------------------------------------------------------------------------------------------------------------------
; ==============================================================================
; HARDWARE SHA-256 (SHA-NI) COMPRESSION ENGINE (64-BYTE BLOCK) part 1
; ==============================================================================
%macro SHA256_4_ROUNDS 5                    ; %1=K_Offset, %2=W0, %3=W1, %4=W2, %5=W3
    vpaddd      xmm0, %2, [rbx + %1]        ; Load round constants into implicit XMM0
    sha256rnds2 xmm2, xmm1                  ; Rounds 0, 1 (uses XMM0 implicitly!)
    vpunpckhqdq xmm0, xmm0, xmm0            ; Shift upper 64 bits of constants to lower 64 bits
    sha256rnds2 xmm1, xmm2                  ; Rounds 2, 3 (uses XMM0 implicitly!)
    %if %1 < 192
        sha256msg1 %2, %3
        vpalignr   xmm3, %5, %4, 4
        vpaddd     %2, %2, xmm3
        sha256msg2 %2, %5
    %endif
%endmacro

sha256_compress_block_hw:
    mov rdi, SHA256_CTX_BASE
    vmovdqa xmm1, [rdi + 0]                 ; [D, C, B, A] -> State 1
    vmovdqa xmm2, [rdi + 16]                ; [H, G, F, E] -> State 2
    vmovdqa xmm8, xmm1                      ; Save initial state for final add
    vmovdqa xmm9, xmm2

    mov rsi, SHA256_BLOCK_BUF
    lea rbx, [rel sha256_k_table]
    vmovdqa xmm10, [rel sha256_bswap_mask]

    vmovdqu xmm4, [rsi + 0]
    vmovdqu xmm5, [rsi + 16]
    vmovdqu xmm6, [rsi + 32]
    vmovdqu xmm7, [rsi + 48]
    vpshufb xmm4, xmm4, xmm10
    vpshufb xmm5, xmm5, xmm10
    vpshufb xmm6, xmm6, xmm10
    vpshufb xmm7, xmm7, xmm10

    ; Execute All 64 Rounds (16 x 4-Round Hardware Steps)
    SHA256_4_ROUNDS   0, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS  16, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS  32, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS  48, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS  64, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS  80, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS  96, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 112, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS 128, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS 144, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS 160, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 176, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS 192, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS 208, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS 224, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 240, xmm7, xmm4, xmm5, xmm6

    vpaddd  xmm1, xmm1, xmm8
    vpaddd  xmm2, xmm2, xmm9
    vmovdqa [rdi + 0], xmm1
    vmovdqa [rdi + 16], xmm2

    jmp bn_add_core


; 2. SHA-256 ARCHITECTURAL CONSTANTS (IV + 64 K-CONSTANTS + BSWAP MASK)
;------------------------------------------------------------------------------------------------------------------------
ALIGN 16
sha256_bswap_mask:
    db 3,2,1,0, 7,6,5,4, 11,10,9,8, 15,14,13,12

sha256_iv_init:
    dd 0x5be0cd19, 0x1f83d9ab, 0x9b05688c, 0x510e527f ; [H, G, F, E] -> XMM1
    dd 0xa54ff53a, 0x3c6ef372, 0xbb67ae85, 0x6a09e667 ; [D, C, B, A] -> XMM0

sha256_k_table:
    dd 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    dd 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    dd 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    dd 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    dd 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    dd 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    dd 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    dd 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    dd 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    dd 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    dd 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    dd 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    dd 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    dd 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    dd 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    dd 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

;------------------------------------------------------------------------------------------------------------------------


; ==============================================================================
; [SGX-ASM-PART-2A] PURE ASSEMBLY BIGNUM ARITHMETIC CORE (UP TO 9216-BIT)
; Zero-Stack, Flat Execution using BMI2 (MULX) + ADX (ADCX/ADOX).
; Placed inside MEM_HOST_FREE_POOL_BASE (0x0002B400 - 0x0002CFFF).
; ==============================================================================

BN_MAX_QWORDS                           EQU 144         ; 144 * 64-bit = 9216-bit capacity
BN_REG_A                                EQU 0x0002B400  ; 1152 Bytes (144 QWORDs)
BN_REG_B                                EQU 0x0002B880  ; 1152 Bytes (144 QWORDs)
BN_REG_RES                              EQU 0x0002BD00  ; 1152 Bytes (Product / Quotient)
BN_REG_REM                              EQU 0x0002C180  ; 1152 Bytes (Remainder / Mod)
BN_SCRATCH                              EQU 0x0002C600  ; 1152 Bytes (Divisor Shift Workspace)

;------------------------------------------------------------------------------------------------------------------------

; 1. BIGNUM ADDITION: [RDI] = [RDI] + [RSI] (Length in RCX QWORDs)
;    Returns final Carry Flag in CF
; ------------------------------------------------------------------------------
; part 2:
bn_add_core:
    xor eax, eax                            ; Index = 0, Clears CF!
.add_loop:
    mov rdx, [rsi + rax*8]
    adc [rdi + rax*8], rdx                  ; Add with carry chain
    inc rax
    dec rcx
    jnz .add_loop

; ------------------------------------------------------------------------------
; 2. BIGNUM SUBTRACTION: [RDI] = [RDI] - [RSI] (Length in RCX QWORDs)
;    Returns final Borrow Flag in CF
; ------------------------------------------------------------------------------
bn_sub_core:
    xor eax, eax                            ; Index = 0, Clears CF!
.sub_loop:
    mov rdx, [rsi + rax*8]
    sbb [rdi + rax*8], rdx                  ; Subtract with borrow chain
    inc rax
    dec rcx
    jnz .sub_loop

; ------------------------------------------------------------------------------
; 3. BIGNUM HARDWARE MULTIPLY: [BN_REG_RES] = [BN_REG_A] * [BN_REG_B]
;    Inputs:  R14D = QWORD count of A (e.g. 48 for 3072-bit)
;             R15D = QWORD count of B (e.g. 48 for 3072-bit)
;    Uses Intel ADX/BMI2 Dual-Carry Chain (MULX + ADCX + ADOX) at 1 cycle/step!
; ------------------------------------------------------------------------------
bn_mul_core:
    ; Zero-clear [BN_REG_RES] (144 QWORDs)
    mov rdi, BN_REG_RES
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    mov rsi, BN_REG_A
    mov rbx, BN_REG_B
    mov rdi, BN_REG_RES

    xor r8d, r8d                            ; Outer loop i = 0 .. R14D-1
.mul_outer:
    mov rdx, [rsi + r8*8]                   ; RDX = A[i] (Implicit multiplier for MULX)
    xor r9d, r9d                            ; Inner loop j = 0 .. R15D-1
    xor eax, eax                            ; Clear CF & OF simultaneously!

.mul_inner:
    mulx r11, r10, [rbx + r9*8]             ; R11:R10 = A[i] * B[j] (Does NOT touch flags!)
    lea rcx, [r8 + r9]                      ; Target index k = i + j
    adcx r10, [rdi + rcx*8]                 ; Add low product + Carry Chain 1 (CF)
    adox r11, [rdi + rcx*8 + 8]             ; Add high product + Carry Chain 2 (OF)
    mov [rdi + rcx*8], r10                  ; Store updated limb k
    mov [rdi + rcx*8 + 8], r11              ; Store updated limb k+1
    inc r9d
    cmp r9d, r15d
    jb  .mul_inner

    ; Propagate remaining CF/OF carries into upper limbs
    lea rcx, [r8 + r9 + 1]
    mov r10d, 0
    adcx r10, [rdi + rcx*8]
    adox r10, r10                           ; Flush OF if set
    mov [rdi + rcx*8], r10

    inc r8d
    cmp r8d, r14d
    jb  .mul_outer

; ------------------------------------------------------------------------------
; 4. BIGNUM EXACT BINARY LONG DIVISION:
;    [BN_REG_RES] = Quotient  = floor([BN_REG_A] / [BN_REG_B])
;    [BN_REG_REM] = Remainder = [BN_REG_A] mod [BN_REG_B]
;    Note: Computes Q1, Q2, and all Modulo N reductions in RSA-3072!
; ------------------------------------------------------------------------------
bn_div_mod_core:
    ; Clear Quotient ([BN_REG_RES]) & Remainder ([BN_REG_REM])
    mov rdi, BN_REG_RES
    mov ecx, (BN_MAX_QWORDS * 2)            ; Clears both BN_REG_RES & BN_REG_REM!
    xor eax, eax
    rep stosq

    ; Scan from MSB (Bit 9215) down to LSB (Bit 0)
    mov r12d, (BN_MAX_QWORDS * 64) - 1      ; R12D = Current bit index (9215 -> 0)

.div_bit_loop:
    ; 4.1 Shift Remainder ([BN_REG_REM]) left by 1 bit
    mov rdi, BN_REG_REM
    mov ecx, BN_MAX_QWORDS
    xor eax, eax                            ; Clear CF
.shl_rem:
    rcl qword [rdi + rax*8], 1
    inc rax
    dec rcx
    jnz .shl_rem

    ; 4.2 Extract bit R12D from Dividend ([BN_REG_A]) and insert into REM[0]
    mov eax, r12d
    shr eax, 6                              ; QWORD index = bit / 64
    mov ecx, r12d
    and ecx, 63                             ; Bit offset inside QWORD = bit % 64
    mov rdx, [BN_REG_A + rax*8]
    bt  rdx, rcx
    jnc .compare_rem_divisor
    or  qword [BN_REG_REM], 1               ; Set LSB of Remainder

    ; 4.3 Compare [BN_REG_REM] >= [BN_REG_B] (Scan from top QWORD 143 down to 0)
.compare_rem_divisor:
    mov ecx, BN_MAX_QWORDS - 1
.cmp_loop:
    mov rax, [BN_REG_REM + rcx*8]
    mov rdx, [BN_REG_B + rcx*8]
    cmp rax, rdx
    ja  .rem_ge_divisor                     ; REM > B -> Subtract & set Quotient bit!
    jb  .next_div_bit                       ; REM < B -> Quotient bit stays 0
    dec ecx
    jns .cmp_loop
    ; If all QWORDs equal -> REM == B -> Subtract!

.rem_ge_divisor:
    ; 4.4 Subtract: [BN_REG_REM] = [BN_REG_REM] - [BN_REG_B]
    mov rdi, BN_REG_REM
    mov rsi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax                            ; Clear Borrow (CF)
.div_sub_loop:
    mov rdx, [rsi + rax*8]
    sbb [rdi + rax*8], rdx
    inc rax
    dec rcx
    jnz .div_sub_loop

    ; 4.5 Set bit R12D in Quotient ([BN_REG_RES])
    mov eax, r12d
    shr eax, 6
    mov ecx, r12d
    and ecx, 63
    bts qword [BN_REG_RES + rax*8], rcx

.next_div_bit:
    dec r12d
    jns .div_bit_loop

    



;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-2B] BIGNUM MODULAR EXPONENTIATION & SIGSTRUCT Q1/Q2 GENERATOR
; Zero-Stack, Flat Execution. Computes S = EM^D mod N, Q1 = floor(S^2 / N),
; and Q2 = floor((S^3 - Q1*S*N) / N) directly into SGX_SIGSTRUCT_ADDRESS (0x28000).
; ==============================================================================

BN_RSA_QWORDS                           EQU 48          ; 48 * 64-bit = 3072-bit RSA
BN_MOD_N                                EQU 0x0002CA80  ; 384B (48 QWORDs): RSA Modulus N
BN_EXP_D                                EQU 0x0002CC00  ; 384B (48 QWORDs): RSA Private Exp D
BN_SIG_S                                EQU 0x0002CD80  ; 384B (48 QWORDs): Computed Signature S
BN_TMP_S2                               EQU 0x0002CF00  ; 768B (96 QWORDs): S^2 Workspace
BN_TMP_Q1                               EQU 0x0002D200  ; 384B (48 QWORDs): Q1 Workspace

;------------------------------------------------------------------------------------------------------------------------

; ------------------------------------------------------------------------------
; 1. MODULAR EXPONENTIATION: [BN_SIG_S] = [BN_REG_A]^([BN_EXP_D]) mod [BN_MOD_N]
;    Note: Before entering, place padded PKCS#1 v1.5 digest (384B) in [BN_REG_A].
; ------------------------------------------------------------------------------
bn_modexp_3072:
    ; Initialize Accumulator ([BN_SIG_S]) = 1
    mov rdi, BN_SIG_S
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_SIG_S], 1

    ; Copy Base EM ([BN_REG_A]) to Base Workspace ([BN_SCRATCH])
    mov rsi, BN_REG_A
    mov rdi, BN_SCRATCH
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; Scan all 3072 bits of Private Exponent D (Bit 0 -> Bit 3071)
    xor r13d, r13d                          ; R13D = Bit index (0 .. 3071)

.modexp_bit_loop:
    mov eax, r13d
    shr eax, 6
    mov ecx, r13d
    and ecx, 63
    mov rdx, [BN_EXP_D + rax*8]
    bt  rdx, rcx
    jnc .modexp_square_base                 ; If bit == 0, skip multiply

    ; Multiply: [BN_SIG_S] = ([BN_SIG_S] * [BN_SCRATCH]) mod [BN_MOD_N]
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Inline/Jump to bn_mul_core -> [BN_REG_RES] = S * Base (96 QWORDs)
    ; Copy [BN_REG_RES] -> [BN_REG_A], [BN_MOD_N] -> [BN_REG_B], run bn_div_mod_core
    ; Copy [BN_REG_REM] -> [BN_SIG_S]

.modexp_square_base:
    ; Square: [BN_SCRATCH] = ([BN_SCRATCH] * [BN_SCRATCH]) mod [BN_MOD_N]
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Inline/Jump to bn_mul_core -> bn_div_mod_core -> Copy [BN_REG_REM] -> [BN_SCRATCH]

    inc r13d
    cmp r13d, 3072
    jb  .modexp_bit_loop

; ------------------------------------------------------------------------------
; 2. COMPUTE MONTGOMERY Q1 & Q2 AND COMMIT TO SIGSTRUCT (0x00028000)
; ------------------------------------------------------------------------------
sgx_compute_q1_q2_and_seal:
    ; 2.1 Compute S^2 -> Save in [BN_TMP_S2] (96 QWORDs)
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = S^2
    mov rsi, BN_REG_RES
    mov rdi, BN_TMP_S2
    mov ecx, 96
    rep movsq

    ; 2.2 Compute Q1 = floor(S^2 / N) -> Copy Quotient [BN_REG_RES] to SIGSTRUCT.q1 (+0x410)
    mov rsi, BN_TMP_S2
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    ; Run bn_div_mod_core -> [BN_REG_RES] = Q1
    mov rsi, BN_REG_RES
    mov rdi, BN_TMP_Q1
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_REG_RES
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x410) ; SIGSTRUCT.q1
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.3 Compute S^3 = S^2 * S -> Store in [BN_SCRATCH] (144 QWORDs)
    mov rsi, BN_TMP_S2
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, 96
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = S^3
    mov rsi, BN_REG_RES
    mov rdi, BN_SCRATCH
    mov ecx, BN_MAX_QWORDS
    rep movsq

    ; 2.4 Compute Q1 * S * N -> Subtract from S^3 -> Divide by N -> SIGSTRUCT.q2 (+0x590)
    mov rsi, BN_TMP_Q1
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = Q1 * S (96 QWORDs)
    mov rsi, BN_REG_RES
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, 96
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = Q1 * S * N (144 QWORDs)

    ; Subtract: [BN_SCRATCH] = S^3 - (Q1 * S * N)
    mov rdi, BN_SCRATCH
    mov rsi, BN_REG_RES
    mov ecx, BN_MAX_QWORDS
    ; Run bn_sub_core -> [BN_SCRATCH] = S^3 - Q1*S*N

    ; Divide by N -> Quotient [BN_REG_RES] = Q2!
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    ; Run bn_div_mod_core -> [BN_REG_RES] = Q2
    mov rsi, BN_REG_RES
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x590) ; SIGSTRUCT.q2
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.5 Commit Modulus N (+0x080), Exponent 3 (+0x200), and Signature S (+0x204)
    mov rsi, BN_MOD_N
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x080)
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov dword [SGX_SIGSTRUCT_ADDRESS + 0x200], 3
    mov rsi, BN_SIG_S
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x204)
    mov ecx, BN_RSA_QWORDS
    rep movsq
;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-3A] 1536-BIT PRIME GENERATOR (RDSEED) & RSA-3072 KEYGEN (N, D)
; Generates two 1536-bit primes P, Q (where P mod 3 == 2, Q mod 3 == 2),
; computes N = P * Q (3072-bit) and Private Exponent D = (2*phi(N) + 1) / 3.
; Zero-Stack, Flat Execution inside MEM_HOST_FREE_POOL_BASE.
; ==============================================================================
;Defines:
BN_PRIME_QWORDS                         EQU 24          ; 24 * 64-bit = 1536-bit Prime
BN_PRIME_P                              EQU 0x0002D380  ; 192B (24 QWORDs): Prime P
BN_PRIME_Q                              EQU 0x0002D440  ; 192B (24 QWORDs): Prime Q
BN_PHI_N                                EQU 0x0002D500  ; 384B (48 QWORDs): phi(N) = (P-1)*(Q-1)
;------------------------------------------------------------------------------------------------------------------------



; 1.                GENERATE TWO 1536-BIT PRIMES (P & Q) VIA RDSEED + FERMAT PRIMALITY TEST
;------------------------------------------------------------------------------------------------------------------------
sgx_generate_rsa3072_keypair:
    mov r13, BN_PRIME_P                     ; Target #1 = Prime P (1536-bit)

.gen_next_prime:
    ; 1.1 Fill 24 QWORDs (1536 bits) with true thermal entropy from RDSEED
    mov rdi, r13
    mov ecx, BN_PRIME_QWORDS
.fill_prime_rdseed:
    rdseed rax
    jnc .fill_prime_rdseed                  ; Wait for fresh silicon thermal noise
    mov [rdi], rax
    add rdi, 8
    dec ecx
    jnz .fill_prime_rdseed

    ; Enforce odd number (Bit 0 = 1) & full 1536-bit magnitude (Top 2 bits = 1)
    or  qword [r13 + 0], 1                  ; Odd candidate
    mov rax, 0xC000000000000000             ; Ensure P * Q is strictly 3072 bits
    or  [r13 + (23 * 8)], rax

    ; 1.2 Fast Divisibility Sieve (Check Candidate mod 3 == 2 and Small Primes)
.candidate_step:
    ; Clear [BN_REG_A] (144 QWORDs) & copy 24 QWORD candidate into it
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    ; Check Candidate mod 3 == 2 (Required so gcd(3, phi(N)) == 1!)
    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_B], 3
    ; Invoke bn_div_mod_core -> Remainder in [BN_REG_REM]
    lea rbp, [rel .ret_mod3]
    jmp bn_div_mod_core
.ret_mod3:
    cmp qword [BN_REG_REM], 2
    jne .advance_candidate_by_2             ; Must be 2 (mod 3)!

    ; Quick Sieve against Small Primes Table (5, 7, 11, 13, 17, 19, 23, 29, 31)
    lea rbx, [rel small_primes_sieve]
    mov r12d, 9
.sieve_loop:
    movzx rax, byte [rbx]
    mov [BN_REG_B], rax
    lea rbp, [rel .ret_sieve]
    jmp bn_div_mod_core
.ret_sieve:
    cmp qword [BN_REG_REM], 0
    je  .advance_candidate_by_2             ; Composite! Skip immediately
    inc rbx
    dec r12d
    jnz .sieve_loop

    ; 1.3 Fermat Primality Test Base 2: Verify 2^(Candidate - 1) mod Candidate == 1
    ;     Set [BN_EXP_D] = Candidate - 1, [BN_MOD_N] = Candidate, [BN_REG_A] = 2
    mov rdi, BN_MOD_N
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_MOD_N
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov rdi, BN_EXP_D
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_EXP_D
    mov ecx, BN_PRIME_QWORDS
    rep movsq
    sub qword [BN_EXP_D], 1                 ; Exponent = Candidate - 1 (Candidate is odd!)

    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_A], 2                 ; Base = 2

    lea rbp, [rel .ret_fermat]
    jmp bn_modexp_3072                      ; Computes [BN_SIG_S] = 2^(P-1) mod P
.ret_fermat:
    cmp qword [BN_SIG_S], 1                 ; Lowest QWORD must be 1
    jne .advance_candidate_by_2
    ; Verify upper 23 QWORDs of [BN_SIG_S] are strictly 0
    mov ecx, 1
.check_fermat_zero:
    cmp qword [BN_SIG_S + rcx*8], 0
    jne .advance_candidate_by_2
    inc ecx
    cmp ecx, BN_PRIME_QWORDS
    jb  .check_fermat_zero

    ; Prime Found! Check if we also generated Q yet
    cmp r13, BN_PRIME_Q
    je  .compute_n_and_d                    ; Both P and Q are ready!
    mov r13, BN_PRIME_Q                     ; Now generate Prime Q
    jmp .gen_next_prime

.advance_candidate_by_2:
    ; Candidate += 2 (with 1536-bit carry propagation)
    mov rdi, r13
    add qword [rdi], 2
    mov ecx, 1
.inc_carry:
    adc qword [rdi + rcx*8], 0
    inc ecx
    cmp ecx, BN_PRIME_QWORDS
    jb  .inc_carry
    jmp .candidate_step

; ------------------------------------------------------------------------------
; 2. COMPUTE MODULUS N = P * Q (3072-BIT) & PRIVATE EXPONENT D = (2*phi(N)+1)/3
; ------------------------------------------------------------------------------
.compute_n_and_d:
    ; 2.1 Compute N = P * Q -> Store in [BN_MOD_N] (48 QWORDs = 384 Bytes)
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, BN_PRIME_P
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, BN_PRIME_Q
    mov rdi, BN_REG_B
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov r14d, BN_PRIME_QWORDS               ; 24 QWORDs
    mov r15d, BN_PRIME_QWORDS               ; 24 QWORDs
    lea rbp, [rel .ret_mul_n]
    jmp bn_mul_core                         ; [BN_REG_RES] = N (48 QWORDs)
.ret_mul_n:
    mov rsi, BN_REG_RES
    mov rdi, BN_MOD_N
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.2 Compute phi(N) = (P - 1) * (Q - 1) -> Store in [BN_PHI_N]
    sub qword [BN_PRIME_P], 1               ; P - 1
    sub qword [BN_PRIME_Q], 1               ; Q - 1

    mov rsi, BN_PRIME_P
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq
    mov rsi, BN_PRIME_Q
    mov rdi, BN_REG_B
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov r14d, BN_PRIME_QWORDS
    mov r15d, BN_PRIME_QWORDS
    lea rbp, [rel .ret_mul_phi]
    jmp bn_mul_core                         ; [BN_REG_RES] = phi(N)
.ret_mul_phi:
    ; 2.3 Compute D = (2 * phi(N) + 1) / 3 -> Store in [BN_EXP_D]
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    ; [BN_REG_A] = 2 * phi(N) (Left-shift 48 QWORDs by 1 bit)
    xor ecx, ecx
    clc
.shl_phi_loop:
    mov rax, [BN_REG_RES + rcx*8]
    rcl rax, 1
    mov [BN_REG_A + rcx*8], rax
    inc ecx
    cmp ecx, BN_RSA_QWORDS
    jb  .shl_phi_loop
    adc qword [BN_REG_A + (48 * 8)], 0
    or  qword [BN_REG_A], 1                 ; + 1 (since 2*phi(N) is even!)

    ; Divide [BN_REG_A] by 3 -> Exact Quotient in [BN_REG_RES] = D!
    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_B], 3
    lea rbp, [rel .ret_div_d]
    jmp bn_div_mod_core
.ret_div_d:
    mov rsi, BN_REG_RES
    mov rdi, BN_EXP_D
    mov ecx, BN_RSA_QWORDS
    rep movsq                               ; [BN_EXP_D] = Exact 3072-bit Private Key D!

    ; Scrub raw primes P and Q immediately after key generation!
    mov rdi, BN_PRIME_P
    mov ecx, 48
    xor eax, eax
    rep stosq

small_primes_sieve:
    db 5, 7, 11, 13, 17, 19, 23, 29, 31
;------------------------------------------------------------------------------------------------------------------------


; ==============================================================================
; [SGX-ASM-PART-3B] SIGSTRUCT BODY BUILDER, PKCS#1 v1.5 PADDER & MSR 0x8C-0x8F
; Populates Body1 + Body2 at 0x00028000, builds the 384-byte PKCS#1 v1.5
; signature input in [BN_REG_A], and writes SHA256(N) into MSR 0x8C-0x8F.
; ==============================================================================


;------------------------------------------------------------------------------------------------------------------------
sgx_prepare_sigstruct_and_msr_hash:
    ; 1. Zero-clear full 1808-Byte SIGSTRUCT buffer at 0x00028000 (226 QWORDs)
    mov rdi, SGX_SIGSTRUCT_ADDRESS          ; 0x00028000
    mov ecx, 226
    xor eax, eax
    rep stosq

    ; 2. Populate SIGSTRUCT Body1 (Bytes 0x000 - 0x07F)
    mov rdi, SGX_SIGSTRUCT_ADDRESS
    mov dword [rdi + 0x00], 0x00000006      ; header1[0] = SIGSTRUCT Magic
    mov dword [rdi + 0x04], 0x000000E1      ; header1[1] = Vendor (0xE1 = Intel)
    mov dword [rdi + 0x08], 0x00010000      ; header1[2] = Version 1.0
    mov dword [rdi + 0x14], 0x20261212      ; Build Date (YYYYMMDD)
    mov dword [rdi + 0x18], 0x00000101      ; header2[0]
    mov dword [rdi + 0x1C], 0x00000060      ; header2[1] = Modulus Size (96 DWORDs)
    mov dword [rdi + 0x20], 0x00000060      ; header2[2] = Exponent Size
    mov dword [rdi + 0x24], 0x00000001      ; header2[3]

    ; 3. Populate SIGSTRUCT Body2 (Bytes 0x384 - 0x403) & Embed MRENCLAVE
    mov dword [rdi + 0x388], 0xFFFFFFFF     ; miscmask
    mov qword [rdi + 0x3A0], 0x00000004     ; attributes (SECS_ATTR_MODE64BIT)
    mov qword [rdi + 0x3A8], 0x00000007     ; xfrm (x87 + SSE + AVX)
    mov qword [rdi + 0x3B0], 0xFFFFFFFFFFFFFFFF ; attributesmask
    mov qword [rdi + 0x3B8], 0xFFFFFFFFFFFFFFFF ; xfrmmask

    ; Copy 32-byte MRENCLAVE digest into SIGSTRUCT.enclavehash (+0x3C0)
    mov rsi, SGX_MRENCLAVE_OUT              ; 0x0002B0A0
    lea rdi, [SGX_SIGSTRUCT_ADDRESS + 0x3C0]
    mov ecx, 4                              ; 4 QWORDs = 32 Bytes
    rep movsq

    mov word [SGX_SIGSTRUCT_ADDRESS + 0x400], 1 ; isvprodid = 1
    mov word [SGX_SIGSTRUCT_ADDRESS + 0x402], 1 ; isvsvn = 1

    ; 4. Build 384-Byte PKCS#1 v1.5 Padded Block in [BN_REG_A] (Little-Endian)
    ;    Format (Big-Endian): 0x00 0x01 [332x 0xFF] 0x00 [19B DER Prefix] [32B Digest]
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    ; Fill upper padding bytes (332 bytes of 0xFF at LE offsets 51..382)
    mov rdi, (BN_REG_A + 51)
    mov ecx, 332
    mov al, 0xFF
    rep stosb
    mov byte [BN_REG_A + 382], 0x01         ; Leading 0x00 0x01 in Big-Endian

    ; Copy reversed 19-Byte SHA-256 DER Prefix at LE offsets 32..50
    lea rsi, [rel pkcs1_sha256_der_le]
    mov rdi, (BN_REG_A + 32)
    mov ecx, 19
    rep movsb

    ; Copy Byte-Reversed 32-Byte Digest of (Body1 || Body2) at LE offsets 0..31
    ; (Assuming SHA256(Body1 || Body2) was computed into [SHA256_CTX_BASE])
    mov rsi, SHA256_CTX_BASE
    mov rdi, BN_REG_A
    mov ecx, 32
.rev_digest_loop:
    mov al, [rsi + rcx - 1]
    mov [rdi], al
    inc rdi
    dec ecx
    jnz .rev_digest_loop

    ; 5. Load SHA-256(Modulus N) into MSR_IA32_SGXLEPUBKEYHASH0..3 (0x8C - 0x8F)
    ;    (Assuming SHA256(BN_MOD_N) is stored at [SGX_PUBKEY_HASH_OUT])
    mov rsi, SGX_PUBKEY_HASH_OUT            ; 0x0002B080
    mov ecx, 0x0000008C                     ; IA32_SGXLEPUBKEYHASH0
    mov eax, [rsi + 0]
    mov edx, [rsi + 4]
    wrmsr
    inc ecx                                 ; 0x8D
    mov eax, [rsi + 8]
    mov edx, [rsi + 12]
    wrmsr
    inc ecx                                 ; 0x8E
    mov eax, [rsi + 16]
    mov edx, [rsi + 20]
    wrmsr
    inc ecx                                 ; 0x8F
    mov eax, [rsi + 24]
    mov edx, [rsi + 28]
    wrmsr

pkcs1_sha256_der_le:
    db 0x20,0x04,0x00,0x05,0x01,0x02,0x04,0x03,0x65,0x01
    db 0x48,0x86,0x60,0x09,0x06,0x0D,0x30,0x31,0x30

;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-3C] RING 0 -> RING 3 TRAMPOLINE & ENCLU [EENTER] EXECUTION
; Transitions CPU to Ring 3 via IRETQ, enters encrypted SGX Enclave at
; 0x80001000 (TCS), executes secret payload in silicon, and returns via INT 0x80.
; ==============================================================================

GDT_RING3_DATA_SEL                      EQU (0x18 | 3)  ; 0x1B: Ring 3 Data Selector
GDT_RING3_CODE64_SEL                    EQU (0x20 | 3)  ; 0x23: Ring 3 64-Bit Code Selector
RING3_TEMP_STACK_TOP                    EQU 0x0002E000  ; 4KB User-accessible scratch page
RING0_RETURN_STACK_TOP                  EQU 0x0002F000  ; 4KB Ring 0 TSS.RSP0 recovery frame

;------------------------------------------------------------------------------------------------------------------------

sgx_enter_enclave_trampoline:
    ; 1. Arm TSS.RSP0 (at TSS_BASE_ADDRESS + 0x04) so Ring 3 -> Ring 0 INT 0x80 works!
    mov qword [TSS_BASE_ADDRESS + 4], RING0_RETURN_STACK_TOP

    ; 2. Build 5-QWORD Hardware IRETQ Frame at RING0_RETURN_STACK_TOP - 40
    ;    (Temporary 40-byte hardware frame required strictly by x86_64 IRETQ instruction)
    mov rsp, (RING0_RETURN_STACK_TOP - 40)
    lea rax, [rel .ring3_enclave_launcher]
    mov [rsp + 0], rax                      ; Target RIP (Ring 3 Code)
    mov qword [rsp + 8], GDT_RING3_CODE64_SEL ; Target CS (0x23)
    mov qword [rsp + 16], 0x0000000000000002  ; RFLAGS (Interrupts masked, IF=0)
    mov qword [rsp + 24], RING3_TEMP_STACK_TOP; Target RSP (Ring 3 Stack)
    mov qword [rsp + 32], GDT_RING3_DATA_SEL  ; Target SS (0x1B)

    ; 3. Drop Privilege to Ring 3 & Jump to Enclave Entry!
    iretq

; ------------------------------------------------------------------------------
; RING 3 EXECUTION ZONE (CPL = 3 — Mandatory for Intel SGX ENCLU [EENTER])
; ------------------------------------------------------------------------------
ALIGN 16
.ring3_enclave_launcher:
    endbr64                                 ; CET/IBT safe landing pad
    mov eax, 0x00000002                     ; ENCLU Leaf 0x02 = EENTER
    mov rbx, SGX_EPC_TCS_ADDRESS            ; 0x80001000 (Encrypted Thread Control Struct)
    lea rcx, [rel .sgx_aep_handler]         ; RCX = Asynchronous Exit Pointer (AEP)
    enclu                                   ; CPU enters Silicon-Encrypted SGX Enclave!

    ; Execution resumes right here when Enclave finishes and runs ENCLU [EEXIT]:
.enclave_clean_exit:
    int 0x80                                ; Trigger Ring 0 Gate (IDT Vector 0x80, DPL=3)

; Asynchronous Exit Pointer (CPU jumps here if an interrupt/exception occurs inside SGX)
ALIGN 16
.sgx_aep_handler:
    endbr64
    mov eax, 0x00000003                     ; ENCLU Leaf 0x03 = ERESUME
    mov rbx, SGX_EPC_TCS_ADDRESS
    lea rcx, [rel .sgx_aep_handler]
    enclu

; ------------------------------------------------------------------------------
; INSIDE ENCLAVE SECRET CODE PAYLOAD (4KB Page copied into 0x80002000 via EADD)
; ------------------------------------------------------------------------------
ALIGN 4096
enclave_secret_payload:
    ; Runs 100% encrypted inside CPU EPC cache!
    ; RBX = Return RIP (passed by EENTER in RCX), RCX = CSSA
    mov r10, rbx                            ; Save caller return address
    ; ---> [PERFORM SECRET VAULT OPERATIONS INSIDE ENCRYPTED EPC HERE] <---
    mov rbx, r10                            ; Target RIP outside enclave for EEXIT
    mov eax, 0x00000004                     ; ENCLU Leaf 0x04 = EEXIT
    enclu                                   ; Exit enclave & zero-scrub enclave CPU state!
times 4096 - ($ - enclave_secret_payload) db 0x90



    ; it is without the keylocker because it was introduce on generation 11 while SGX got removed on 11 
    ;                                       Key Locker Intel
    ;-------------------------------------------------------------------------------------------------------------------------
    CR4_KEY_LOCKER_BIT                      EQU (1 << 19)
    MEM_KEYLOCKER_HANDLE_BASE               EQU 0x0002A000 ; 16B-aligned 64B Sealed Key Handle


    ;-------------------------------------------------------------------------------------------------------------------------


    ; 5. Seal Key Inside Intel Key Locker Hardware (if supported) & Destroy YMM0
    mov eax, 7
    xor ecx, ecx
    cpuid
    bt  ecx, 23                             ; Key Locker Supported?
    jnc .kl_fallback_ymm0
    mov eax, 0x19
    xor ecx, ecx
    cpuid
    bt  ebx, 0                              ; AESKLE Supported?
    jnc .kl_fallback_ymm0

    mov rax, cr4
    bts rax, 19                             ; Enable CR4.KL
    mov cr4, rax

    vextracti128 xmm2, ymm0, 1
    vmovdqa xmm1, ymm0
.iw0: rdseed rax
    jnc .iw0
.iw1: rdseed rdx
    jnc .iw1
    vmovq xmm0, rax
    vpinsrq xmm0, xmm0, rdx, 1

    mov eax, 0x00000001                     ; Hardware-randomized IWKey
    loadiwkey xmm1, xmm0
    jz  .kl_fallback_ymm0

    ; Wrap a fresh 256-bit Data Key into 64B Handle
.dk0: rdseed rax
    jnc .dk0
.dk1: rdseed rdx
    jnc .dk1
    vmovq xmm0, rax
    vpinsrq xmm0, xmm0, rdx, 1
.dk2: rdseed rax
    jnc .dk2
.dk3: rdseed rdx
    jnc .dk3
    vmovq xmm1, rax
    vpinsrq xmm1, xmm1, rdx, 1

    xor eax, eax
    encodekey256 eax, eax

    mov rdi, MEM_KEYLOCKER_HANDLE_BASE
    vmovdqa [rdi + 0],  xmm0
    vmovdqa [rdi + 16], xmm1
    vmovdqa [rdi + 32], xmm2
    vmovdqa [rdi + 48], xmm3

    ; Destroy ALL raw key traces from registers!
    vpxor ymm0, ymm0, ymm0
    vpxor ymm1, ymm1, ymm1
    vpxor ymm2, ymm2, ymm2
    vpxor ymm3, ymm3, ymm3

.kl_fallback_ymm0:
    xor eax, eax
    xor ebx, ebx
    xor edx, edx
    xor r12d, r12d
    xor r13d, r13d
    xor r14d, r14d
    xor r15d, r15d





    ; who said that SGX needed for SIGSTRUCT Im going to finish it and then we going to see
    ; who else going to say that Python needed you need to do it 1 TIME and just copy it is hard?
    ; I think not so with the tools we got today it is fun not going to lie it is the best time I have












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


