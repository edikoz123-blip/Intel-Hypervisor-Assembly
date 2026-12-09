[bits 64]
; ==============================================================================
; VM-EXIT INFORMATION FIELDS & EXIT REASON CONSTANTS (Handler-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 64-Bit Read-Only Data Fields (VM-Exit Information)
; ------------------------------------------------------------------------------
VMCS_GUEST_PHYSICAL_ADDRESS                     EQU 0x00002400 ; Guest Physical Address (On EPT Violation/Misconfig)

; ------------------------------------------------------------------------------
; 2. 32-Bit Read-Only Data Fields (VM-Exit Information)
; ------------------------------------------------------------------------------
VMCS_VM_INSTRUCTION_ERROR                       EQU 0x00004400 ; VM-Instruction Error Number (On VMfailValid)
VMCS_EXIT_REASON                                EQU 0x00004402 ; Basic Exit Reason (Bits 15:0) & Flags
VMCS_VMEXIT_INTERRUPTION_INFORMATION            EQU 0x00004404 ; VM-Exit Interruption Information
VMCS_VMEXIT_INTERRUPTION_ERROR_CODE             EQU 0x00004406 ; VM-Exit Interruption Error Code
VMCS_IDT_VECTORING_INFORMATION                  EQU 0x00004408 ; IDT-Vectoring Information Field
VMCS_IDT_VECTORING_ERROR_CODE                   EQU 0x0000440A ; IDT-Vectoring Error Code
VMCS_VMEXIT_INSTRUCTION_LENGTH                  EQU 0x0000440C ; VM-Exit Instruction Length (Bytes to Advance RIP)
VMCS_VMEXIT_INSTRUCTION_INFO                    EQU 0x0000440E ; VM-Exit Instruction Information
VMCS_VMEXIT_MTF_QUALIFICATION                   EQU 0x00004410 ; Monitor Trap Flag Debug Detail
VMCS_VMEXIT_TERTIARY_EXIT_REASON                EQU 0x00004412 ; Tertiary Exit Condition Classification

; ------------------------------------------------------------------------------
; 3. Natural-Width Read-Only Data Fields (VM-Exit Information)
; ------------------------------------------------------------------------------
VMCS_EXIT_QUALIFICATION                         EQU 0x00006400 ; Exit Qualification (CR Access, EPT, I/O, Debug)
VMCS_VMEXIT_IO_RCX                              EQU 0x00006402 ; I/O RCX (String I/O Repeat Count)
VMCS_VMEXIT_IO_RSI                              EQU 0x00006404 ; I/O RSI (String I/O Source Index - Fixed from RSX)
VMCS_VMEXIT_IO_RDI                              EQU 0x00006406 ; I/O RDI (String I/O Destination Index)
VMCS_VMEXIT_IO_RIP                              EQU 0x00006408 ; I/O RIP (Instruction Pointer before I/O)
VMCS_EXIT_GUEST_LINEAR_ADDRESS                  EQU 0x0000640A ; Guest Linear Address (On #PF / EPT Violation)

; ------------------------------------------------------------------------------
; 4. Core Basic VM-Exit Reasons (For Dispatcher Comparison in Handler)
; ------------------------------------------------------------------------------
EXIT_REASON_EXCEPTION_NMI                       EQU 0          ; Exception or Non-Maskable Interrupt (NMI)
EXIT_REASON_EXTERNAL_INTERRUPT                  EQU 1          ; External Interrupt
EXIT_REASON_TRIPLE_FAULT                        EQU 2          ; Triple Fault
EXIT_REASON_CPUID                               EQU 10         ; CPUID Instruction Executed
EXIT_REASON_HLT                                 EQU 12         ; HLT Instruction Executed
EXIT_REASON_INVLPG                              EQU 14         ; INVLPG Instruction Executed
EXIT_REASON_RDPMC                               EQU 15         ; RDPMC Instruction Executed
EXIT_REASON_RDTSC                               EQU 16         ; RDTSC Instruction Executed
EXIT_REASON_VMCALL                              EQU 18         ; VMCALL Hypercall Executed
EXIT_REASON_VMCLEAR                             EQU 19         ; VMCLEAR Executed in Guest
EXIT_REASON_VMLAUNCH                            EQU 20         ; VMLAUNCH Executed in Guest
EXIT_REASON_VMPTRLD                             EQU 21         ; VMPTRLD Executed in Guest
EXIT_REASON_VMPTRST                             EQU 22         ; VMPTRST Executed in Guest
EXIT_REASON_VMREAD                              EQU 23         ; VMREAD Executed in Guest
EXIT_REASON_VMRESUME                            EQU 24         ; VMRESUME Executed in Guest
EXIT_REASON_VMWRITE                             EQU 25         ; VMWRITE Executed in Guest
EXIT_REASON_VMXOFF                              EQU 26         ; VMXOFF Executed in Guest
EXIT_REASON_VMXON                               EQU 27         ; VMXON Executed in Guest
EXIT_REASON_CR_ACCESS                           EQU 28         ; Control-Register Access (MOV CR0/CR3/CR4/CR8)
EXIT_REASON_DR_ACCESS                           EQU 29         ; Debug-Register Access (MOV DR0-DR7)
EXIT_REASON_IO_INSTRUCTION                      EQU 30         ; I/O Instruction (IN/OUT/INS/OUTS)
EXIT_REASON_MSR_READ                            EQU 31         ; RDMSR Instruction Executed
EXIT_REASON_MSR_WRITE                           EQU 32         ; WRMSR Instruction Executed
EXIT_REASON_INVALID_GUEST_STATE                 EQU 33         ; VM-Entry Failure due to Invalid Guest State
EXIT_REASON_MSR_LOADING                         EQU 34         ; VM-Entry Failure due to MSR Loading
EXIT_REASON_MWAIT                               EQU 36         ; MWAIT Instruction Executed
EXIT_REASON_MONITOR_TRAP_FLAG                   EQU 37         ; Monitor Trap Flag (MTF)
EXIT_REASON_MONITOR                             EQU 39         ; MONITOR Instruction Executed
EXIT_REASON_PAUSE                               EQU 40         ; PAUSE Instruction Executed
EXIT_REASON_EPT_VIOLATION                       EQU 48         ; EPT Violation (W^X / Unauthorized Memory Access)
EXIT_REASON_EPT_MISCONFIGURATION                EQU 49         ; EPT Misconfiguration
EXIT_REASON_INVEPT                              EQU 50         ; INVEPT Instruction Executed
EXIT_REASON_RDTSCP                              EQU 51         ; RDTSCP Instruction Executed
EXIT_REASON_PREEMPTION_TIMER                    EQU 52         ; VMX-Preemption Timer Expired
EXIT_REASON_INVVPID                             EQU 53         ; INVVPID Instruction Executed
EXIT_REASON_WBINVD                              EQU 54         ; WBINVD / WBNOINVD Instruction Executed
EXIT_REASON_XSETBV                              EQU 55         ; XSETBV Instruction Executed











































































