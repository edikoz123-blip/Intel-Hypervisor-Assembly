[bits 64]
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













































































