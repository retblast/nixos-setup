{ prev }:
with prev.lib.kernel;
{
  # Keep IIO and MMC for USB devices, and EDAC for the Intel host bridge.
  # Keep watchdog support for USB devices and supported host watchdogs.
  # Disable host hardware that is not present.
  ATA = prev.lib.mkForce no;
  USB_GADGET = prev.lib.mkForce no;

  # Intel Xe is not used; the laptop uses i915.
  DRM_XE = prev.lib.mkForce no;

  # Smart-battery drivers; the laptop uses ACPI battery.
  BATTERY_DS2760 = prev.lib.mkForce no;
  BATTERY_DS2782 = prev.lib.mkForce no;

  # PCI-only leaf drivers.
  AGP_SIS = prev.lib.mkForce no;
  AGP_VIA = prev.lib.mkForce no;
  BCM_VK = prev.lib.mkForce no;
  CB710_CORE = prev.lib.mkForce no;
  DW_EDMA_PCIE = prev.lib.mkForce no;
  DW_XDATA_PCIE = prev.lib.mkForce no;
  GENWQE = prev.lib.mkForce no;
  GPIO_AMD8111 = prev.lib.mkForce no;
  GPIO_BT8XX = prev.lib.mkForce no;
  GPIO_ML_IOH = prev.lib.mkForce no;
  GPIO_PCIE_IDIO_24 = prev.lib.mkForce no;
  GPIO_PCI_IDIO_16 = prev.lib.mkForce no;
  GPIO_RDC321X = prev.lib.mkForce no;
  GPIO_VX855 = prev.lib.mkForce no;
  GP_PCI1XXXX = prev.lib.mkForce no;
  HW_RANDOM_AMD = prev.lib.mkForce no;
  HW_RANDOM_INTEL = prev.lib.mkForce no;
  IE6XX_WDT = prev.lib.mkForce no;
  I2C_ALI1535 = prev.lib.mkForce no;
  I2C_ALI1563 = prev.lib.mkForce no;
  I2C_ALI15X3 = prev.lib.mkForce no;
  I2C_AMD756 = prev.lib.mkForce no;
  I2C_AMD8111 = prev.lib.mkForce no;
  I2C_AMD_MP2 = prev.lib.mkForce no;
  I2C_ISCH = prev.lib.mkForce no;
  I2C_ISMT = prev.lib.mkForce no;
  I2C_NFORCE2 = prev.lib.mkForce no;
  I2C_NVIDIA_GPU = prev.lib.mkForce no;
  I2C_PCI1XXXX = prev.lib.mkForce no;
  I2C_PIIX4 = prev.lib.mkForce no;
  I2C_SIS5595 = prev.lib.mkForce no;
  I2C_SIS630 = prev.lib.mkForce no;
  I2C_SIS96X = prev.lib.mkForce no;
  I2C_VIA = prev.lib.mkForce no;
  I2C_VIAPRO = prev.lib.mkForce no;
  INTEL_IDXD = prev.lib.mkForce no;
  INTEL_IOATDMA = prev.lib.mkForce no;
  INTEL_MEI_CSC = prev.lib.mkForce no;
  INTEL_MEI_TXE = prev.lib.mkForce no;
  KEBA_CP500 = prev.lib.mkForce no;
  LPC_SCH = prev.lib.mkForce no;
  MCHP_LAN966X_PCI = prev.lib.mkForce no;
  MFD_INTEL_QUARK_I2C_GPIO = prev.lib.mkForce no;
  MFD_JANZ_CMODIO = prev.lib.mkForce no;
  MFD_RDC321X = prev.lib.mkForce no;
  MFD_VX855 = prev.lib.mkForce no;
  MISC_ALCOR_PCI = prev.lib.mkForce no;
  MISC_RP1 = prev.lib.mkForce no;
  MISC_RTSX_PCI = prev.lib.mkForce no;
  PCI_ENDPOINT_TEST = prev.lib.mkForce no;
  PHANTOM = prev.lib.mkForce no;
  PLX_DMA = prev.lib.mkForce no;
  SENSORS_SIS5595 = prev.lib.mkForce no;
  SENSORS_PROM21_XHCI = prev.lib.mkForce no;
  SPI_DW_PCI = prev.lib.mkForce no;
  SPI_PCI1XXXX = prev.lib.mkForce no;
  SWITCHTEC_DMA = prev.lib.mkForce no;
  TIFM_7XX1 = prev.lib.mkForce no;
  USB_EHCI_PCI = prev.lib.mkForce no;
  USB_EHCI_HCD = prev.lib.mkForce no;
  USB_OHCI_HCD = prev.lib.mkForce no;
  USB_HCD_BCMA = prev.lib.mkForce no;
  USB_HCD_SSB = prev.lib.mkForce no;
  USB_CDNS_SUPPORT = prev.lib.mkForce no;
  USB_OHCI_HCD_PCI = prev.lib.mkForce no;
  USB_UHCI_HCD = prev.lib.mkForce no;
  USB_XHCI_PCI_PROM21 = prev.lib.mkForce no;
  USB_XHCI_PCI_RENESAS = prev.lib.mkForce no;


  # Internal card readers; keep USB and SPI card hosts.
  MEMSTICK_JMICRON_38X = prev.lib.mkForce no;
  MEMSTICK_R592 = prev.lib.mkForce no;
  MEMSTICK_TIFM_MS = prev.lib.mkForce no;
  MMC_ALCOR = prev.lib.mkForce no;
  MMC_CB710 = prev.lib.mkForce no;
  MMC_REALTEK_PCI = prev.lib.mkForce no;
  MMC_SDHCI = prev.lib.mkForce no;
  MMC_TIFM_SD = prev.lib.mkForce no;
  MMC_TOSHIBA_PCI = prev.lib.mkForce no;
  MMC_VIA_SDMMC = prev.lib.mkForce no;
  MMC_WBSD = prev.lib.mkForce no;
  TIFM_CORE = prev.lib.mkForce no;


  # Other Intel memory controllers; keep EDAC_IGEN6 and generic GHES support.
  EDAC_E752X = prev.lib.mkForce no;
  EDAC_I10NM = prev.lib.mkForce no;
  EDAC_I3000 = prev.lib.mkForce no;
  EDAC_I3200 = prev.lib.mkForce no;
  EDAC_I5100 = prev.lib.mkForce no;
  EDAC_I5400 = prev.lib.mkForce no;
  EDAC_I7300 = prev.lib.mkForce no;
  EDAC_I7CORE = prev.lib.mkForce no;
  EDAC_I82975X = prev.lib.mkForce no;
  EDAC_IE31200 = prev.lib.mkForce no;
  EDAC_IMH = prev.lib.mkForce no;
  EDAC_PND2 = prev.lib.mkForce no;
  EDAC_SBRIDGE = prev.lib.mkForce no;
  EDAC_X38 = prev.lib.mkForce no;


  # Fixed PCI and memory-mapped devices; keep external I2C/SPI frameworks.
  FB_SM750 = prev.lib.mkForce no;
  FPGA_DFL = prev.lib.mkForce no;
  FPGA_MGR_ALTERA_CVP = prev.lib.mkForce no;
  MTD_INTEL_DG = prev.lib.mkForce no;
  MTD_PMC551 = prev.lib.mkForce no;
  XIL_AXIS_FIFO = prev.lib.mkForce no;

}
