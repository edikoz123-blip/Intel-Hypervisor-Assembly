[bits 64]
; ==============================================================================
; GUEST-STATE AREA VMCS FIELD ENCODINGS (Guestmode-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 16-Bit Guest-State Fields (Selectors & Interrupt Status)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_SELECTOR                          EQU 0x00000800 ; Guest ES Selector
VMCS_GUEST_CS_SELECTOR                          EQU 0x00000802 ; Guest CS Selector
VMCS_GUEST_SS_SELECTOR                          EQU 0x00000804 ; Guest SS Selector
VMCS_GUEST_DS_SELECTOR                          EQU 0x00000806 ; Guest DS Selector
VMCS_GUEST_FS_SELECTOR                          EQU 0x00000808 ; Guest FS Selector
VMCS_GUEST_GS_SELECTOR                          EQU 0x0000080A ; Guest GS Selector
VMCS_GUEST_LDTR_SELECTOR                        EQU 0x0000080C ; Guest LDTR Selector
VMCS_GUEST_TR_SELECTOR                          EQU 0x0000080E ; Guest TR Selector
VMCS_GUEST_INTERRUPT_STATUS                     EQU 0x00000810 ; Guest Interrupt Status (RVI / SVI)

; ------------------------------------------------------------------------------
; 2. 64-Bit Guest-State Fields (Link Pointer, MSRs & PDPTEs)
; ------------------------------------------------------------------------------
VMCS_GUEST_VMCS_LINK_POINTER                    EQU 0x00002800 ; VMCS Link Pointer (Set to 0xFFFFFFFFFFFFFFFF)
VMCS_GUEST_DEBUGCTL                             EQU 0x00002802 ; Guest IA32_DEBUGCTL
VMCS_GUEST_PAT                                  EQU 0x00002804 ; Guest IA32_PAT
VMCS_GUEST_EFER                                 EQU 0x00002806 ; Guest IA32_EFER
VMCS_GUEST_PERF_GLOBAL_CTRL                     EQU 0x00002808 ; Guest IA32_PERF_GLOBAL_CTRL
VMCS_GUEST_PDPTE0                               EQU 0x0000280A ; Guest PDPTE0 (For PAE Paging)
VMCS_GUEST_PDPTE1                               EQU 0x0000280C ; Guest PDPTE1
VMCS_GUEST_PDPTE2                               EQU 0x0000280E ; Guest PDPTE2
VMCS_GUEST_PDPTE3                               EQU 0x00002810 ; Guest PDPTE3
VMCS_GUEST_IA32_BNDCFGS                         EQU 0x00002812 ; Guest IA32_BNDCFGS (Corrected from 0x682C)
VMCS_GUEST_IA32_RTIT_CTL                        EQU 0x00002814 ; Guest IA32_RTIT_CTL (Corrected from 0x682E)
VMCS_GUEST_IA32_LBR_CTL                         EQU 0x00002816 ; Guest IA32_LBR_CTL
VMCS_GUEST_IA32_PKRS                            EQU 0x00002818 ; Guest IA32_PKRS (Supervisor Protection Keys)

; ------------------------------------------------------------------------------
; 3. 32-Bit Guest-State Fields (Limits, Access Rights & Activity State)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_LIMIT                             EQU 0x00004800 ; Guest ES Segment Limit
VMCS_GUEST_CS_LIMIT                             EQU 0x00004802 ; Guest CS Segment Limit
VMCS_GUEST_SS_LIMIT                             EQU 0x00004804 ; Guest SS Segment Limit
VMCS_GUEST_DS_LIMIT                             EQU 0x00004806 ; Guest DS Segment Limit
VMCS_GUEST_FS_LIMIT                             EQU 0x00004808 ; Guest FS Segment Limit
VMCS_GUEST_GS_LIMIT                             EQU 0x0000480A ; Guest GS Segment Limit (Added)
VMCS_GUEST_LDTR_LIMIT                           EQU 0x0000480C ; Guest LDTR Segment Limit (Added)
VMCS_GUEST_TR_LIMIT                             EQU 0x0000480E ; Guest TR Segment Limit (Fixed from 0x481C)
VMCS_GUEST_GDTR_LIMIT                           EQU 0x00004810 ; Guest GDTR Limit (Added)
VMCS_GUEST_IDTR_LIMIT                           EQU 0x00004812 ; Guest IDTR Limit (Added)
VMCS_GUEST_ES_ACCESS_RIGHTS                     EQU 0x00004814 ; Guest ES Access Rights (Added)
VMCS_GUEST_CS_ACCESS_RIGHTS                     EQU 0x00004816 ; Guest CS Access Rights (Added)
VMCS_GUEST_SS_ACCESS_RIGHTS                     EQU 0x00004818 ; Guest SS Access Rights (Added)
VMCS_GUEST_DS_ACCESS_RIGHTS                     EQU 0x0000481A ; Guest DS Access Rights (Added)
VMCS_GUEST_FS_ACCESS_RIGHTS                     EQU 0x0000481C ; Guest FS Access Rights (Added)
VMCS_GUEST_GS_ACCESS_RIGHTS                     EQU 0x0000481E ; Guest GS Access Rights (Added)
VMCS_GUEST_LDTR_ACCESS_RIGHTS                   EQU 0x00004820 ; Guest LDTR Access Rights
VMCS_GUEST_TR_ACCESS_RIGHTS                     EQU 0x00004822 ; Guest TR Access Rights
VMCS_GUEST_INTERRUPTIBILITY_STATE               EQU 0x00004824 ; Guest Interruptibility State
VMCS_GUEST_ACTIVITY_STATE                       EQU 0x00004826 ; Guest Activity State (0 = Active)
VMCS_GUEST_SMBASE                               EQU 0x00004828 ; Guest SMBASE
VMCS_GUEST_SYSENTER_CS                          EQU 0x0000482A ; Guest IA32_SYSENTER_CS
VMCS_GUEST_VMX_PREEMPTION_TIMER_VALUE           EQU 0x0000482E ; Guest VMX-Preemption Timer Value

; ------------------------------------------------------------------------------
; 4. Natural-Width Guest-State Fields (Control Registers, Bases, RSP, RIP, RFLAGS)
; ------------------------------------------------------------------------------
VMCS_GUEST_CR0                                  EQU 0x00006800 ; Guest CR0
VMCS_GUEST_CR3                                  EQU 0x00006802 ; Guest CR3
VMCS_GUEST_CR4                                  EQU 0x00006804 ; Guest CR4
VMCS_GUEST_ES_BASE                              EQU 0x00006806 ; Guest ES Base Address
VMCS_GUEST_CS_BASE                              EQU 0x00006808 ; Guest CS Base Address
VMCS_GUEST_SS_BASE                              EQU 0x0000680A ; Guest SS Base Address
VMCS_GUEST_DS_BASE                              EQU 0x0000680C ; Guest DS Base Address
VMCS_GUEST_FS_BASE                              EQU 0x0000680E ; Guest FS Base Address
VMCS_GUEST_GS_BASE                              EQU 0x00006810 ; Guest GS Base Address
VMCS_GUEST_LDTR_BASE                            EQU 0x00006812 ; Guest LDTR Base Address
VMCS_GUEST_TR_BASE                              EQU 0x00006814 ; Guest TR Base Address
VMCS_GUEST_GDTR_BASE                            EQU 0x00006816 ; Guest GDTR Base Address
VMCS_GUEST_IDTR_BASE                            EQU 0x00006818 ; Guest IDTR Base Address
VMCS_GUEST_DR7                                  EQU 0x0000681A ; Guest DR7
VMCS_GUEST_RSP                                  EQU 0x0000681C ; Guest RSP
VMCS_GUEST_RIP                                  EQU 0x0000681E ; Guest RIP
VMCS_GUEST_RFLAGS                               EQU 0x00006820 ; Guest RFLAGS (Bit 1 must be 1)
VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS             EQU 0x00006822 ; Guest Pending Debug Exceptions
VMCS_GUEST_SYSENTER_ESP                         EQU 0x00006824 ; Guest IA32_SYSENTER_ESP
VMCS_GUEST_SYSENTER_EIP                         EQU 0x00006826 ; Guest IA32_SYSENTER_EIP


;								The code starting here for the Guest Mode
;-------------------------------------------------------------------------------------------------------------------------
; rax = The Field
; rbx = The bits into the Field
; rcx = counter
; rdx = data (I dont think I need it)

























































