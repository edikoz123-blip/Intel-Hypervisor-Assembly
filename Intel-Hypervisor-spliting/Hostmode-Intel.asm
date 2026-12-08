; ------------------------------------------------------------------------------
; 16-Bit Host State Fields
; ------------------------------------------------------------------------------
VMCS_HOST_ES_SELECTOR                   EQU 0x00000C00
VMCS_HOST_CS_SELECTOR                   EQU 0x00000C02
VMCS_HOST_SS_SELECTOR                   EQU 0x00000C04
VMCS_HOST_DS_SELECTOR                   EQU 0x00000C06
VMCS_HOST_FS_SELECTOR                   EQU 0x00000C08
VMCS_HOST_GS_SELECTOR                   EQU 0x00000C0A
VMCS_HOST_TR_SELECTOR                   EQU 0x00000C0C

; ------------------------------------------------------------------------------
; Natural Width Host State Fields (Registers & Stack)
; ------------------------------------------------------------------------------
VMCS_HOST_CR0                           EQU 0x00006C00
VMCS_HOST_CR3                           EQU 0x00006C02
VMCS_HOST_CR4                           EQU 0x00006C04
VMCS_HOST_FS_BASE                       EQU 0x00006C06
VMCS_HOST_GS_BASE                       EQU 0x00006C08
VMCS_HOST_TR_BASE                       EQU 0x00006C0A
VMCS_HOST_GDTR_BASE                     EQU 0x00006C0C
VMCS_HOST_IDTR_BASE                     EQU 0x00006C0E
VMCS_HOST_SYSENTER_ESP                  EQU 0x00006C10
VMCS_HOST_SYSENTER_EIP                  EQU 0x00006C12
VMCS_HOST_RSP                           EQU 0x00006C14
VMCS_HOST_RIP                           EQU 0x00006C16

; ------------------------------------------------------------------------------
;						DEFENSES VMCS structure
; ------------------------------------------------------------------------------

VMCS_HOST_SYSENTER_CS                   EQU 0x00004C00
VMCS_HOST_IA32_S_CET_BASE               EQU 0x00006C18 ; Host Supervisor Mode CET Shadow Stack base pointer  (didnt got used)
VMCS_HOST_IA32_PKRS                     EQU 0x00002C06 ; Host Supervisor Protection Key tracking register (didnt got used)
VMCS_HOST_PAT                           EQU 0x00002C00 ; Didnt got used
VMCS_HOST_IA32_S_CET_BASE               EQU 0x00006C18 ; Host Supervisor Mode CET Shadow Stack base pointer  (didnt got used)












































































