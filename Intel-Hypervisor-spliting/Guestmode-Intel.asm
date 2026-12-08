; ------------------------------------------------------------------------------
; 16-Bit Guest State Fields
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_SELECTOR                  EQU 0x00000800
VMCS_GUEST_CS_SELECTOR                  EQU 0x00000802
VMCS_GUEST_SS_SELECTOR                  EQU 0x00000804
VMCS_GUEST_DS_SELECTOR                  EQU 0x00000806
VMCS_GUEST_FS_SELECTOR                  EQU 0x00000808
VMCS_GUEST_GS_SELECTOR                  EQU 0x0000080A
VMCS_GUEST_LDTR_SELECTOR                EQU 0x0000080C
VMCS_GUEST_TR_SELECTOR                  EQU 0x0000080E

; ------------------------------------------------------------------------------
; 32-Bit Guest State Fields (Segment Limits)
; ------------------------------------------------------------------------------
VMCS_GUEST_ES_LIMIT                             EQU 0x00004800
VMCS_GUEST_CS_LIMIT                             EQU 0x00004802
VMCS_GUEST_SS_LIMIT                             EQU 0x00004804
VMCS_GUEST_DS_LIMIT                             EQU 0x00004806
VMCS_GUEST_FS_LIMIT                             EQU 0x00004808

VMCS_GUEST_LDTR_ACCESS_RIGHTS           EQU 0x00004820 ; Didnt got used
VMCS_GUEST_TR_ACCESS_RIGHTS             EQU 0x00004822 ; didnt got used
VMCS_GUEST_INTERRUPTIBILITY_STATE       EQU 0x00004824
VMCS_GUEST_ACTIVITY_STATE               EQU 0x00004826
VMCS_GUEST_SMBASE                       EQU 0x00004828
VMCS_GUEST_SYSENTER_CS                  EQU 0x0000482A
VMCS_GUEST_VMX_PREEMPTION_TIMER_VALUE   EQU 0x0000482E ; didnt got used
VMCS_HOST_SYSENTER_CS                   EQU 0x00004C00


; ------------------------------------------------------------------------------
; 64-Bit Guest State Fields
; ------------------------------------------------------------------------------
VMCS_GUEST_VMCS_LINK_POINTER            EQU 0x00002800
VMCS_GUEST_DEBUGCTL                     EQU 0x00002802
VMCS_GUEST_PAT                          EQU 0x00002804
VMCS_GUEST_EFER                         EQU 0x00002806
VMCS_GUEST_PERF_GLOBAL_CTRL             EQU 0x00002808
VMCS_GUEST_PDPTE0                       EQU 0x0000280A
VMCS_GUEST_PDPTE1                       EQU 0x0000280C
VMCS_GUEST_PDPTE2                       EQU 0x0000280E
VMCS_GUEST_PDPTE3                       EQU 0x00002810

; ------------------------------------------------------------------------------
; 64-Bit Guest State Fields (Advanced Security / Protection Keys)
; ------------------------------------------------------------------------------
VMCS_GUEST_IA32_PKRU                    EQU 0x00002812 ; Guest Protection Key Register for User Pages 
VMCS_GUEST_IA32_PASID                   EQU 0x00002814 ; Guest Process Address Space ID MSR tracking (all of them didnt got used)
VMCS_GUEST_SHARED_VIRT_MEM_POINTER      EQU 0x00002816 ; Shared Virtual Memory Pointer block


; ------------------------------------------------------------------------------
; Natural Width Guest State Fields (Bases & Registers)
; ------------------------------------------------------------------------------
VMCS_GUEST_CR0                          EQU 0x00006800 ; the CRS didnt got used
VMCS_GUEST_CR3                          EQU 0x00006802
VMCS_GUEST_CR4                          EQU 0x00006804
VMCS_GUEST_ES_BASE                      EQU 0x00006806
VMCS_GUEST_CS_BASE                      EQU 0x00006808
VMCS_GUEST_SS_BASE                      EQU 0x0000680A
VMCS_GUEST_DS_BASE                      EQU 0x0000680C
VMCS_GUEST_FS_BASE                      EQU 0x0000680E
VMCS_GUEST_GS_BASE                      EQU 0x00006810
VMCS_GUEST_LDTR_BASE                    EQU 0x00006812
VMCS_GUEST_IA32_BNDCFGS                 EQU 0x0000682C ; Natural-Width Guest MPX Bounds Configuration
VMCS_GUEST_IA32_RTIT_CTL                EQU 0x0000682E ; Natural-Width Guest Processor Trace Control
VMCS_GUEST_IA32_LBR_CTL                 EQU 0x00006830 ; Natural-Width Guest Last Branch Record Control
VMCS_GUEST_IA32_SPEC_CTRL               EQU 0x00006844 ; Natural-Width Guest Speculation Mitigation Control
VMCS_GUEST_TR_LIMIT                     EQU 0x0000481C ; 32-Bit Guest TR Limit control register encoding

; ------------------------------------------------------------------------------
; Natural Width Guest State Fields (Remaining Bases & Registers)
; ------------------------------------------------------------------------------
VMCS_GUEST_TR_BASE                      EQU 0x00006814
VMCS_GUEST_GDTR_BASE                    EQU 0x00006816
VMCS_GUEST_IDTR_BASE                    EQU 0x00006818
VMCS_GUEST_DR7                          EQU 0x0000681A
VMCS_GUEST_RSP                          EQU 0x0000681C
VMCS_GUEST_RIP                          EQU 0x0000681E
VMCS_GUEST_RFLAGS                       EQU 0x00006820
VMCS_GUEST_PENDING_DEBUG_EXCEPTIONS     EQU 0x00006822
VMCS_GUEST_SYSENTER_ESP                 EQU 0x00006824
VMCS_GUEST_SYSENTER_EIP                 EQU 0x00006826
VMCS_GUEST_INTERRUPT_STATUS             EQU 0x00000810 ; Tracking virtual execution interrupt requests






























































