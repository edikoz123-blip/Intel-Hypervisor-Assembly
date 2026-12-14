; ==============================================================================
; [SGX-MODULE-05] RING 0 -> RING 3 TRAMPOLINE & ENCLU [EENTER / EEXIT] EXECUTION
; File:         05_sgx_enter_ring3.asm
; Architecture: x86_64 Bare-Metal / Type-1 Hypervisor (Ring 0 <-> Ring 3)
;
; Execution Flow:
;   1. Arms TSS.RSP0 (0x00030000) so Ring 3 -> Ring 0 INT 0x80 transitions cleanly.
;   2. Drops privilege from Ring 0 (CPL=0) to Ring 3 (CPL=3) via IRETQ.
;   3. Executes ENCLU[EENTER] (EAX=2) targeting TCS at 0x80001000.
;   4. Runs secret payload inside hardware-encrypted EPC (0x80002000).
;   5. Exits enclave cleanly via ENCLU[EEXIT] (EAX=4) to .enclave_clean_exit.
;   6. Triggers INT 0x80 (IDT Gate 0x80, DPL=3) to return control back to Ring 0.
;
; Hardware Prerequisites (Must be configured in GDT/IDT/Page Tables before entry):
;   * GDT Selectors: 0x1B (Ring 3 Data, DPL=3) & 0x23 (Ring 3 64-Bit Code, DPL=3).
;   * Page Tables: U/S Bit (Bit 2 = 1) set on .ring3_enclave_launcher, 0x2E000
;     (Ring 3 Stack), and 0x80000000..0x80003FFF (EPC Virtual Range).
;   * IDT Gate 0x80: Interrupt Gate pointing to `sgx_ring0_return_gate` with DPL=3.
; ==============================================================================

; --- Privilege Transition Constants & Stack Boundaries ---
GDT_RING3_DATA_SEL              EQU (0x18 | 3)  ; 0x1B: Ring 3 Data Segment Selector (RPL=3)
GDT_RING3_CODE64_SEL            EQU (0x20 | 3)  ; 0x23: Ring 3 64-Bit Code Segment Selector (RPL=3)
RING3_TEMP_STACK_TOP            EQU 0x0002F000  ; Top of 4KB Ring 3 Stack Page (0x2E000 - 0x2EFFF)
RING0_RETURN_STACK_TOP          EQU 0x00030000  ; Top of 4KB Ring 0 TSS.RSP0 Page (0x2F000 - 0x2FFFF)

; --- ENCLU Leaf Constants (Ring 3 Unprivileged Enclave Instructions) ---
ENCLU_EENTER                    EQU 0x00000002  ; Enter Hardware-Encrypted Enclave
ENCLU_ERESUME                   EQU 0x00000003  ; Resume Enclave after Asynchronous Exit (AEX)
ENCLU_EEXIT                     EQU 0x00000004  ; Exit Enclave Cleanly to Target RIP

; ==============================================================================
; STEP 1: RING 0 -> RING 3 PRIVILEGE DROP TRAMPOLINE
; ==============================================================================
sgx_enter_enclave_trampoline:
    ; 1.1 Arm TSS.RSP0 (Offset +0x04 in 64-bit TSS) for Ring 3 -> Ring 0 INT 0x80
    mov qword [TSS_BASE_ADDRESS + 4], RING0_RETURN_STACK_TOP

    ; 1.2 Build 5-QWORD Hardware IRETQ Frame at RING0_RETURN_STACK_TOP - 40
    mov rsp, (RING0_RETURN_STACK_TOP - 40)
    lea rax, [rel .ring3_enclave_launcher]
    mov [rsp + 0], rax                      ; Target RIP (Ring 3 Launcher)
    mov qword [rsp + 8], GDT_RING3_CODE64_SEL ; Target CS (0x23)
    mov qword [rsp + 16], 0x0000000000000002  ; RFLAGS (Reserved Bit 1 = 1, IF = 0)
    mov qword [rsp + 24], RING3_TEMP_STACK_TOP; Target RSP (16-Byte Aligned Ring 3 Stack)
    mov qword [rsp + 32], GDT_RING3_DATA_SEL  ; Target SS (0x1B)

    ; 1.3 Transition CPU from CPL=0 to CPL=3
    iretq

; ==============================================================================
; STEP 2: RING 3 LAUNCHER, EENTER & ASYNCHRONOUS EXIT (AEP) HANDLER (CPL = 3)
; ==============================================================================
ALIGN 16
.ring3_enclave_launcher:
    endbr64                                 ; Mandatory CET/IBT landing pad for IRETQ
    mov eax, ENCLU_EENTER                   ; Leaf 0x02 = EENTER
    mov rbx, SGX_EPC_TCS_ADDRESS            ; RBX = Virtual Address of TCS (0x80001000)
    lea rcx, [rel .sgx_aep_handler]         ; RCX = Asynchronous Exit Pointer (AEP)
    lea rdx, [rel .enclave_clean_exit]      ; RDX = Clean Return RIP for EEXIT (Preserved across EENTER)
    enclu                                   ; Enter Silicon-Encrypted SGX Enclave!

; Enclave jumps directly here upon executing ENCLU[EEXIT]
ALIGN 16
.enclave_clean_exit:
    endbr64                                 ; Mandatory CET/IBT landing pad for EEXIT
    int 0x80                                ; Invoke Ring 0 Return Gate (IDT[0x80], DPL=3)

; Asynchronous Exit Pointer (CPU jumps here if an interrupt/exception forces AEX)
ALIGN 16
.sgx_aep_handler:
    endbr64                                 ; Mandatory CET/IBT landing pad for AEX
    mov eax, ENCLU_ERESUME                  ; Leaf 0x03 = ERESUME
    mov rbx, SGX_EPC_TCS_ADDRESS            ; Virtual Address of TCS (0x80001000)
    lea rcx, [rel .sgx_aep_handler]         ; Keep AEP pointed here
    enclu                                   ; Re-enter encrypted enclave execution

; ==============================================================================
; STEP 3: RING 0 RETURN GATE HANDLER (IDT VECTOR 0x80, DPL = 3)
;         Restores flat Ring 0 execution after enclave finishes its work.
; ==============================================================================
ALIGN 16
sgx_ring0_return_gate:
    endbr64                                 ; Mandatory CET/IBT landing pad for IDT vector
    ; CPU automatically switched RSP to TSS.RSP0 (0x00030000) and pushed 40-byte frame.
    ; Discard the Ring 3 interrupt frame cleanly and continue flat Ring 0 hypervisor flow!
    mov rsp, RING0_RETURN_STACK_TOP
    jmp sgx_post_enclave_continue           ; Continue to next hypervisor stage (e.g. VMCS / VMLAUNCH)

; ==============================================================================
; STEP 4: INSIDE-ENCLAVE SECRET CODE PAYLOAD (4KB Page -> EPC 0x80002000)
;         Executes 100% encrypted inside CPU Silicon MEE Cache!
; ==============================================================================
ALIGN 4096
enclave_secret_payload:
    endbr64                                 ; Mandatory CET/IBT landing pad for TCS.oentry!

    ; Register state upon EENTER:
    ;   RBX = AEP (.sgx_aep_handler)  <-- Never use for EEXIT!
    ;   RCX = CSSA (Current SSA Frame Index = 0)
    ;   RDX = Caller Clean Exit RIP (.enclave_clean_exit)
    mov r10, rdx                            ; Save clean exit target RIP in R10

    ; Set private stack pointer inside encrypted EPC Data Page (0x80003000 - 0x80003FFF)
    mov rsp, (SGX_EPC_DATA_ADDRESS + 0x0800)

    ; --------------------------------------------------------------------------
    ; [SECURE VAULT EXECUTION ZONE — ZERO PLAINTEXT RAM EXPOSURE]
    ; Example: Write verified secret signature/magic into encrypted EPC Data Vault
    ; --------------------------------------------------------------------------
    mov rax, 0x5347585F5641554C             ; "SGX_VAUL"
    mov [SGX_EPC_DATA_ADDRESS + 0x000], rax
    mov rax, 0x545F414354495645             ; "T_ACTIVE"
    mov [SGX_EPC_DATA_ADDRESS + 0x008], rax

    ; Scrub temporary registers before exiting enclave
    xor eax, eax
    xor rsp, rsp

    ; --------------------------------------------------------------------------
    ; Cleanly Exit Enclave & Jump to .enclave_clean_exit (in R10)
    ; --------------------------------------------------------------------------
    mov rbx, r10                            ; Target RIP outside enclave for EEXIT
    mov eax, ENCLU_EEXIT                    ; Leaf 0x04 = EEXIT
    enclu                                   ; Exit enclave & flush enclave CPU state!

times 4096 - ($ - enclave_secret_payload) db 0x90
