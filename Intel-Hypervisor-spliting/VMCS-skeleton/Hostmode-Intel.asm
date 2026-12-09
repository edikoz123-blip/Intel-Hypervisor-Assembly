[bits 64]
[org 0x5000]  ;that document is the first so he the only one who have it!
; ==============================================================================
; HOST-STATE AREA VMCS FIELD ENCODINGS (Hostmode-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit Host-State Fields (Segment Selectors)
; ------------------------------------------------------------------------------
VMCS_HOST_ES_SELECTOR                           EQU 0x00000C00 ; Host ES Selector
VMCS_HOST_CS_SELECTOR                           EQU 0x00000C02 ; Host CS Selector
VMCS_HOST_SS_SELECTOR                           EQU 0x00000C04 ; Host SS Selector
VMCS_HOST_DS_SELECTOR                           EQU 0x00000C06 ; Host DS Selector
VMCS_HOST_FS_SELECTOR                           EQU 0x00000C08 ; Host FS Selector
VMCS_HOST_GS_SELECTOR                           EQU 0x00000C0A ; Host GS Selector
VMCS_HOST_TR_SELECTOR                           EQU 0x00000C0C ; Host TR Selector

; ------------------------------------------------------------------------------
; 2. 64-Bit Host-State Fields (Control MSRs)
; ------------------------------------------------------------------------------
VMCS_HOST_PAT                                   EQU 0x00002C00 ; Host IA32_PAT (Page Attribute Table)
VMCS_HOST_EFER                                  EQU 0x00002C02 ; Host IA32_EFER (Extended Feature Enable)
VMCS_HOST_IA32_PERF_GLOBAL_CTRL                 EQU 0x00002C04 ; Host IA32_PERF_GLOBAL_CTRL
VMCS_HOST_IA32_PKRS                             EQU 0x00002C06 ; Host IA32_PKRS (Supervisor Protection Keys)

; ------------------------------------------------------------------------------
; 3. 32-Bit Host-State Fields (SYSENTER CS)
; ------------------------------------------------------------------------------
VMCS_HOST_SYSENTER_CS                           EQU 0x00004C00 ; Host IA32_SYSENTER_CS

; ------------------------------------------------------------------------------
; 4. Natural-Width Host-State Fields (Control Registers, Bases, RSP & RIP)
; ------------------------------------------------------------------------------
VMCS_HOST_CR0                                   EQU 0x00006C00 ; Host CR0
VMCS_HOST_CR3                                   EQU 0x00006C02 ; Host CR3 (Hypervisor PML4 Page Table)
VMCS_HOST_CR4                                   EQU 0x00006C04 ; Host CR4
VMCS_HOST_FS_BASE                               EQU 0x00006C06 ; Host FS Base Address
VMCS_HOST_GS_BASE                               EQU 0x00006C08 ; Host GS Base Address
VMCS_HOST_TR_BASE                               EQU 0x00006C0A ; Host TR (Task Register) Base Address
VMCS_HOST_GDTR_BASE                             EQU 0x00006C0C ; Host GDTR Base Address
VMCS_HOST_IDTR_BASE                             EQU 0x00006C0E ; Host IDTR Base Address
VMCS_HOST_SYSENTER_ESP                          EQU 0x00006C10 ; Host IA32_SYSENTER_ESP
VMCS_HOST_SYSENTER_EIP                          EQU 0x00006C12 ; Host IA32_SYSENTER_EIP
VMCS_HOST_RSP                                   EQU 0x00006C14 ; Host RSP (0 in Pure Zero-Stack Mode)
VMCS_HOST_RIP                                   EQU 0x00006C16 ; Host RIP (Entry Point of Handler-Intel.asm)



;								The code starting here for the Host Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter
; rdx = data 
;-------------------------------------------------------------------------------------------------------------------------
setup_host_state:









;-------------------------------------------------------------------------------------------------------------------------
;										GDT (64-Bit Global Descriptor Table )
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
;								  TSS (64-Bit Task State Segment)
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














