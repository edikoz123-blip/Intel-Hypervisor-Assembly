; ------------------------------------------------------------------------------
; Natural Width Read-Only Data Fields (VM-Exit Information)
; ------------------------------------------------------------------------------
VMCS_EXIT_QUALIFICATION							EQU 0x00006400 ; you can use it to get info
VMCS_VMEXIT_IO_RCX								EQU 0x00006402
VMCS_VMEXIT_IO_RSX								EQU 0x00006404
VMCS_VMEXIT_IO_RDI								EQU 0x00006406
VMCS_VMEXIT_IO_RIP								EQU 0x00006408
VMCS_EXIT_GUEST_LINEAR_ADDRESS			   	    EQU 0x0000640A

; ------------------------------------------------------------------------------
; 32-Bit VM-Exit Information Fields (Extended Logging Telemetry)
; ------------------------------------------------------------------------------
VMCS_VMEXIT_MTF_QUALIFICATION					EQU 0x00004410 ; Monitor Trap Flag debug status detail (didnt got used)
VMCS_VMEXIT_TERTIARY_EXIT_REASON				EQU 0x00004412 ; Detailed classification for tertiary exit conditions (didnt got used)

; ------------------------------------------------------------------------------
; 64-Bit Read-Only Data Fields (VM-Exit Information)
; ------------------------------------------------------------------------------
VMCS_GUEST_PHYSICAL_ADDRESS						EQU 0x00002400 ; Didnt got used

VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016 ; Didnt got used
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A

; ------------------------------------------------------------------------------
; 32-Bit Read-Only Data Fields (VM-Exit Information) Didnt got used
; ------------------------------------------------------------------------------
VMCS_VM_INSTRUCTION_ERROR                       EQU 0x00004400 
VMCS_EXIT_REASON                                EQU 0x00004402
VMCS_VMEXIT_INTERRUPTION_INFORMATION            EQU 0x00004404
VMCS_VMEXIT_INTERRUPTION_ERROR_CODE             EQU 0x00004406
VMCS_IDT_VECTORING_INFORMATION                  EQU 0x00004408
VMCS_IDT_VECTORING_ERROR_CODE                   EQU 0x0000440A
VMCS_VMEXIT_INSTRUCTION_LENGTH                  EQU 0x0000440C
VMCS_VMEXIT_INSTRUCTION_INFO                    EQU 0x0000440E











































































