; ------------------------------------------------------------------------------
;						DEFENSES VMCS structure
; ------------------------------------------------------------------------------
;Host Mode:
VMCS_HOST_SYSENTER_CS                   EQU 0x00004C00
VMCS_HOST_IA32_PKRS                     EQU 0x00002C06 ; Host Supervisor Protection Key tracking register (didnt got used)
VMCS_HOST_PAT                           EQU 0x00002C00 ; Didnt got used


;Guest Mode:
VMCS_GUEST_PML_INDEX                    EQU 0x00000812 ; Page Modification Log tracker index





































