[bits 64]
; ==============================================================================
; Intel Hardware Defenses: VT-d IOMMU, EPT, MBEC, HLAT & PML (HardwareDefenses-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. VMCS Hardware Defense Fields (EPT, PML, MBEC & HLAT)
; ------------------------------------------------------------------------------
VMCS_CTRL_EPTP_INDEX                    EQU 0x00000004 ; 16-Bit EPTP Index Slot
VMCS_GUEST_PML_INDEX                    EQU 0x00000812 ; 16-Bit Page Modification Log Index
VMCS_CTRL_EPT_POINTER                   EQU 0x0000201A ; 64-Bit Extended Page Table Pointer (EPTP)
VMCS_CTRL_EPT_POINTER_LIST_ADDRESS      EQU 0x00002024 ; 64-Bit EPTP List Address (EPTP Switching)
VMCS_CTRL_HLAT_POINTER                  EQU 0x00002040 ; 64-Bit Hypervisor-Managed Linear Translation Root

VMCS_CTRL_SECONDARY_EXEC_MBEC           EQU 0x00400000 ; Secondary Exec Bit 22: Mode-Based Execute Control (XS/XU)
VMCS_CTRL_TERTIARY_EXEC_HLAT            EQU 0x00000002 ; Tertiary Exec Bit 1: Hypervisor-Managed Linear Translation

; ------------------------------------------------------------------------------
; 2. EPT & VT-d IOMMU Physical Memory Structural Anchors (4KB Aligned)
; ------------------------------------------------------------------------------
EPT_PML4_BASE_ADDRESS                   EQU 0x00011000 ; Root Matrix for Sandbox Isolation EPT
EPT_PDPT_BASE_ADDRESS                   EQU 0x00012000 ; Page Directory Pointer Table Anchor
EPT_PD_ARRAY_START                      EQU 0x00013000 ; Start Address of 10 Continuous PD Pages

VTD_PAGE_TABLE_ROOT                     EQU 0x00095000 ; Secure Allocation for VT-d Page Directory Root
VTD_PAGE_TABLE_LEVEL2                   EQU 0x00096001 ; Secondary Pointer Matrix Target with Attributes

; ------------------------------------------------------------------------------
; 3. Intel VT-d IOMMU Hardware MMIO Registers (Base: 0xFED90000)
; ------------------------------------------------------------------------------
VTD_IOMMU_MMIO_BASE                     EQU 0x00000000FED90000 ; Physical Motherboard MMIO Gate Address
VTD_IOMMU_VERSION_REG                   EQU 0x00               ; Read-Only: Architectural Version Offset
VTD_IOMMU_CAP_REG                       EQU 0x08               ; Read-Only: Hardware Capabilities Matrix (64-Bit)
VTD_IOMMU_EXT_CAP_REG                   EQU 0x10               ; Read-Only: Extended Capabilities Matrix (64-Bit)
VTD_IOMMU_GCMD_REG                      EQU 0x18               ; Read-Write: Global Command Register (Activation)
VTD_IOMMU_GSTS_REG                      EQU 0x1C               ; Read-Only: Global Status Register (Sync Polling)
VTD_IOMMU_RTADDR_REG                    EQU 0x20               ; Read-Write: Root Entry Table Address Pointer

VMCS_CTRL_SPECULATION_CTRL_BITMAP               EQU 0x00004030 ; 32-Bit Speculation Control Bitmap
VMCS_CTRL_PML_ADDRESS                           EQU 0x0000200E ; 64-Bit Page-Modification Log (PML) Address
VMCS_CTRL_HLAT_RESERVED_SHADOW                  EQU 0x00006010 ; Natural-Width HLAT Prefix Size / Reserved Shadow

































