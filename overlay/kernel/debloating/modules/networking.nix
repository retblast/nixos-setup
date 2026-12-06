{ prev }:
with prev.lib.kernel;
{

  # Networking
  ATM = prev.lib.mkForce no;
  LOWPAN = prev.lib.mkForce no;
  HAMRADIO = prev.lib.mkForce no;
  AX25 = prev.lib.mkForce no;
  NETROM = prev.lib.mkForce no;
  ROSE = prev.lib.mkForce no;
  SLIP = prev.lib.mkForce no;

  # NIC vendors
  NET_VENDOR_3COM = prev.lib.mkForce no;
  NET_VENDOR_DEC = prev.lib.mkForce no;
  NET_VENDOR_VIA = prev.lib.mkForce no;
  NET_VENDOR_ADAPTEC = prev.lib.mkForce no;
  NET_VENDOR_AGERE = prev.lib.mkForce no;
  NET_VENDOR_ALACRITECH = prev.lib.mkForce no;
  NET_VENDOR_ALTEON = prev.lib.mkForce no;
  NET_VENDOR_AMAZON = prev.lib.mkForce no;
  NET_VENDOR_AMD = prev.lib.mkForce no;
  NET_VENDOR_AQUANTIA = prev.lib.mkForce no;
  NET_VENDOR_ARC = prev.lib.mkForce no;
  NET_VENDOR_ATHEROS = prev.lib.mkForce no;
  NET_VENDOR_BROADCOM = prev.lib.mkForce no;
  NET_VENDOR_CADENCE = prev.lib.mkForce no;
  NET_VENDOR_CAVIUM = prev.lib.mkForce no;
  NET_VENDOR_CHELSIO = prev.lib.mkForce no;
  NET_VENDOR_CISCO = prev.lib.mkForce no;
  NET_VENDOR_CORTINA = prev.lib.mkForce no;
  NET_VENDOR_DAVICOM = prev.lib.mkForce no;
  NET_VENDOR_EMULEX = prev.lib.mkForce no;
  NET_VENDOR_ENGLEDER = prev.lib.mkForce no;
  NET_VENDOR_EZCHIP = prev.lib.mkForce no;
  NET_VENDOR_FUNGIBLE = prev.lib.mkForce no;
  NET_VENDOR_GOOGLE = prev.lib.mkForce no;
  NET_VENDOR_HISILICON = prev.lib.mkForce no;
  NET_VENDOR_HUAWEI = prev.lib.mkForce no;
  NET_VENDOR_I825XX = prev.lib.mkForce no;
  NET_VENDOR_ADI = prev.lib.mkForce no;
  NET_VENDOR_LITEX = prev.lib.mkForce no;
  NET_VENDOR_MARVELL = prev.lib.mkForce no;
  NET_VENDOR_MELLANOX = prev.lib.mkForce no;
  NET_VENDOR_META = prev.lib.mkForce no;
  NET_VENDOR_MICREL = prev.lib.mkForce no;
  NET_VENDOR_MICROCHIP = prev.lib.mkForce no;
  NET_VENDOR_MICROSEMI = prev.lib.mkForce no;
  NET_VENDOR_MICROSOFT = prev.lib.mkForce no;
  NET_VENDOR_MUCSE = prev.lib.mkForce no;
  NET_VENDOR_MYRI = prev.lib.mkForce no;
  NET_VENDOR_NI = prev.lib.mkForce no;
  NET_VENDOR_NATSEMI = prev.lib.mkForce no;
  NET_VENDOR_NETERION = prev.lib.mkForce no;
  NET_VENDOR_NETRONOME = prev.lib.mkForce no;
  NET_VENDOR_8390 = prev.lib.mkForce no;
  NET_VENDOR_NVIDIA = prev.lib.mkForce no;
  NET_VENDOR_OKI = prev.lib.mkForce no;
  NET_VENDOR_PACKET_ENGINES = prev.lib.mkForce no;
  NET_VENDOR_PENSANDO = prev.lib.mkForce no;
  NET_VENDOR_QLOGIC = prev.lib.mkForce no;
  NET_VENDOR_BROCADE = prev.lib.mkForce no;
  NET_VENDOR_QUALCOMM = prev.lib.mkForce no;
  NET_VENDOR_RDC = prev.lib.mkForce no;
  NET_VENDOR_RENESAS = prev.lib.mkForce no;
  NET_VENDOR_ROCKER = prev.lib.mkForce no;
  NET_VENDOR_SAMSUNG = prev.lib.mkForce no;
  NET_VENDOR_SEEQ = prev.lib.mkForce no;
  NET_VENDOR_SILAN = prev.lib.mkForce no;
  NET_VENDOR_SIS = prev.lib.mkForce no;
  NET_VENDOR_SOLARFLARE = prev.lib.mkForce no;
  NET_VENDOR_SOCIONEXT = prev.lib.mkForce no;
  NET_VENDOR_STMICRO = prev.lib.mkForce no;
  NET_VENDOR_SUN = prev.lib.mkForce no;
  NET_VENDOR_SYNOPSYS = prev.lib.mkForce no;
  NET_VENDOR_TEHUTI = prev.lib.mkForce no;
  NET_VENDOR_TI = prev.lib.mkForce no;
  NET_VENDOR_VERTEXCOM = prev.lib.mkForce no;
  NET_VENDOR_WANGXUN = prev.lib.mkForce no;
  NET_VENDOR_WIZNET = prev.lib.mkForce no;
  NET_VENDOR_XILINX = prev.lib.mkForce no;
  NET_VENDOR_DLINK = prev.lib.mkForce no;
  NET_VENDOR_SMSC = prev.lib.mkForce no;
  NET_DSA = prev.lib.mkForce no;

  FDDI = prev.lib.mkForce no;
  HIPPI = prev.lib.mkForce no;

  # DSA
  B53 = prev.lib.mkForce no;
  NET_DSA_BCM_SF2 = prev.lib.mkForce no;
  NET_DSA_LOOP = prev.lib.mkForce no;
  NET_DSA_HIRSCHMANN_HELLCREEK = prev.lib.mkForce no;
  NET_DSA_MT7530 = prev.lib.mkForce no;
  NET_DSA_MV88E6XXX = prev.lib.mkForce no;
  NET_DSA_QCA8K = prev.lib.mkForce no;
  NET_DSA_XRS700X = prev.lib.mkForce no;
  NET_DSA_REALTEK = prev.lib.mkForce no;
  NET_DSA_SMSC_LAN9303 = prev.lib.mkForce no;

  # Wireless
  WLAN_VENDOR_ADMTEK = prev.lib.mkForce no;
  IWLEGACY = prev.lib.mkForce no;
  MWL8K = prev.lib.mkForce no;

  MT76x0E = prev.lib.mkForce no;
  MT76x2E = prev.lib.mkForce no;
  MT7603E = prev.lib.mkForce no;
  MT7615E = prev.lib.mkForce no;
  MT7915E = prev.lib.mkForce no;
  MT7996E = prev.lib.mkForce no;
  MT7925E = prev.lib.mkForce no;

  WLAN_VENDOR_MICROCHIP = prev.lib.mkForce no;
  WLAN_VENDOR_SILABS = prev.lib.mkForce no;
  WLAN_VENDOR_ST = prev.lib.mkForce no;
  WLAN_VENDOR_TI = prev.lib.mkForce no;
  WLAN_VENDOR_QUANTENNA = prev.lib.mkForce no;

  MAC80211_HWSIM = prev.lib.mkForce no;
  VIRT_WIFI = prev.lib.mkForce no;
  WWAN = prev.lib.mkForce no;

  # Bluetooth
  BT_HCIBCM4377 = prev.lib.mkForce no;
  BT_HCIVHCI = prev.lib.mkForce no;
  BT_MRVL = prev.lib.mkForce no;
  BT_QCOMSMD = prev.lib.mkForce no;
  BT_HCIBLUECARD = prev.lib.mkForce no;
  BT_HCIBTUART = prev.lib.mkForce no;
  BT_HCIDTL1 = prev.lib.mkForce no;
  BT_HCIBT3C = prev.lib.mkForce no;
  BT_HCIUART = prev.lib.mkForce no;

  # Other internal WLAN transports.
  ATH10K_PCI = prev.lib.mkForce no;
  ATH11K = prev.lib.mkForce no;
  ATH12K = prev.lib.mkForce no;
  ATH5K = prev.lib.mkForce no;
  ATH9K = prev.lib.mkForce no;
  ATH9K_PCI = prev.lib.mkForce no;
  ATH9K_PCI_NO_EEPROM = prev.lib.mkForce no;
  RTL8180 = prev.lib.mkForce no;
  RTL8188EE = prev.lib.mkForce no;
  RTL8192CE = prev.lib.mkForce no;
  RTL8192DE = prev.lib.mkForce no;
  RTL8192EE = prev.lib.mkForce no;
  RTL8192SE = prev.lib.mkForce no;
  RTL8723AE = prev.lib.mkForce no;
  RTL8723BE = prev.lib.mkForce no;
  RTL8821AE = prev.lib.mkForce no;
  RTLWIFI_PCI = prev.lib.mkForce no;
  RTW88_8723DE = prev.lib.mkForce no;
  RTW88_8814AE = prev.lib.mkForce no;
  RTW88_8821CE = prev.lib.mkForce no;
  RTW88_8822BE = prev.lib.mkForce no;
  RTW88_8822CE = prev.lib.mkForce no;
  RTW88_PCI = prev.lib.mkForce no;
  RTW89_8851BE = prev.lib.mkForce no;
  RTW89_8852AE = prev.lib.mkForce no;
  RTW89_8852BE = prev.lib.mkForce no;
  RTW89_8852BTE = prev.lib.mkForce no;
  RTW89_8852CE = prev.lib.mkForce no;
  RTW89_8922AE = prev.lib.mkForce no;
  RTW89_PCI = prev.lib.mkForce no;
  WCN36XX = prev.lib.mkForce no;
  WIL6210 = prev.lib.mkForce no;
  WLAN_VENDOR_INTEL = prev.lib.mkForce no;

  # PCI-only Ethernet.
  "8139CP" = prev.lib.mkForce no;
  "8139TOO" = prev.lib.mkForce no;
  ALIBABA_EEA = prev.lib.mkForce no;
  BNGE = prev.lib.mkForce no;
  BNX2 = prev.lib.mkForce no;
  BNX2X = prev.lib.mkForce no;
  BNXT = prev.lib.mkForce no;
  CHELSIO_T1 = prev.lib.mkForce no;
  CHELSIO_T3 = prev.lib.mkForce no;
  CHELSIO_T4 = prev.lib.mkForce no;
  CHELSIO_T4VF = prev.lib.mkForce no;
  CX_ECAT = prev.lib.mkForce no;
  E100 = prev.lib.mkForce no;
  E1000 = prev.lib.mkForce no;
  E1000E = prev.lib.mkForce no;
  FEALNX = prev.lib.mkForce no;
  FM10K = prev.lib.mkForce no;
  I40E = prev.lib.mkForce no;
  IDPF = prev.lib.mkForce no;
  IGB = prev.lib.mkForce no;
  IGBVF = prev.lib.mkForce no;
  IGC = prev.lib.mkForce no;
  IXGBE = prev.lib.mkForce no;
  IXGBEVF = prev.lib.mkForce no;
  JME = prev.lib.mkForce no;
  R8169 = prev.lib.mkForce no;
  RTASE = prev.lib.mkForce no;
  TIGON3 = prev.lib.mkForce no;


  # Keep USB and SDIO WLAN paths, including USB-to-SDIO adapters.
  # Exclude PCI frontends restored by USB-capable vendor menus.
  BRCMFMAC_PCIE = prev.lib.mkForce no;
  BRCMSMAC = prev.lib.mkForce no;
  MWIFIEX_PCIE = prev.lib.mkForce no;
  P54_PCI = prev.lib.mkForce no;
  RT2400PCI = prev.lib.mkForce no;
  RT2500PCI = prev.lib.mkForce no;
  RT2800PCI = prev.lib.mkForce no;
  RT61PCI = prev.lib.mkForce no;

}
