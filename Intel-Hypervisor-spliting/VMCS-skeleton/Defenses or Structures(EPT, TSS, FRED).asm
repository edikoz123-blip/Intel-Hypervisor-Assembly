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


