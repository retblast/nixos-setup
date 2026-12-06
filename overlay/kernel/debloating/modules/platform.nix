{ prev }:
with prev.lib.kernel;
{
  ## Things related to platforms like CPU, SoC

  # AMD Things
  AMD_AE4DMA = prev.lib.mkForce no;
  AMD_PTDMA = prev.lib.mkForce no;
  AMD_QDMA = prev.lib.mkForce no;

  # PINCTL
  PINCTRL_AMD = prev.lib.mkForce no;
  PINCTRL_MCP23S08 = prev.lib.mkForce no;
  PINCTRL_SINGLE = prev.lib.mkForce no;
  PINCTRL_SX150X = prev.lib.mkForce no;
  PINCTRL_BAYTRAIL = prev.lib.mkForce no;
  PINCTRL_CHERRYVIEW = prev.lib.mkForce no;
  PINCTRL_BROXTON = prev.lib.mkForce no;
  PINCTRL_GEMINILAKE = prev.lib.mkForce no;
  PINCTRL_ICELAKE = prev.lib.mkForce no;
  PINCTRL_JASPERLAKE = prev.lib.mkForce no;
  # needed by things in Taihou
  PINCTRL_TIGERLAKE = prev.lib.mkForce yes;
  PINCTRL_CANNONLAKE = prev.lib.mkForce no;
  PINCTRL_CEDARFORK = prev.lib.mkForce no;
  PINCTRL_DENVERTON = prev.lib.mkForce no;
  PINCTRL_ELKHARTLAKE = prev.lib.mkForce no;
  PINCTRL_EMMITSBURG = prev.lib.mkForce no;
  PINCTRL_LEWISBURG = prev.lib.mkForce no;
  PINCTRL_SUNRISEPOINT = prev.lib.mkForce no;

  # Multi-Function Devices
  MFD_ACT8945A = prev.lib.mkForce no;
  MFD_AXP20X = prev.lib.mkForce no;
  MFD_DA9052_SPI = prev.lib.mkForce no;
  MFD_DA9052_I2C = prev.lib.mkForce no;
  MFD_MC13XXX = prev.lib.mkForce no;
  MFD_MAX14577 = prev.lib.mkForce no;
  MFD_MAX77693 = prev.lib.mkForce no;
  MFD_RK808 = prev.lib.mkForce no;
  MFD_RT4831 = prev.lib.mkForce no;
  MFD_SM501 = prev.lib.mkForce no;
  MFD_TPS65217 = prev.lib.mkForce no;
  MFD_WM8400 = prev.lib.mkForce no;

  # Laptop support
  EEEPC_LAPTOP = prev.lib.mkForce no;
  ACER_WMI = prev.lib.mkForce no;
  ALIENWARE_WMI = prev.lib.mkForce no;
  HP_WMI = prev.lib.mkForce no;
  DELL_WMI = prev.lib.mkForce no;
  DELL_SMBIOS = prev.lib.mkForce no;
  THINKPAD_ACPI = prev.lib.mkForce no;
  SAMSUNG_LAPTOP = prev.lib.mkForce no;
  MSI_LAPTOP = prev.lib.mkForce no;
  LG_LAPTOP = prev.lib.mkForce no;
  HUAWEI_WMI = prev.lib.mkForce no;

  # AMD CPU frequency
  X86_AMD_PSTATE = prev.lib.mkForce no;

  # KVM for AMD (keep KVM_INTEL if you use VMs)
  KVM_AMD = prev.lib.mkForce no;
  KVM_AMD_SEV = prev.lib.mkForce no;

  # AMD power/perf stuff
  SENSORS_FAM15H_POWER = prev.lib.mkForce no;
  SENSORS_K8TEMP = prev.lib.mkForce no;
  SENSORS_K10TEMP = prev.lib.mkForce no;

  # AMD IOMMU (you have Intel IOMMU)
  AMD_IOMMU = prev.lib.mkForce no;
  AMD_IOMMU_V2 = prev.lib.mkForce no;

  # AMD ATL/EDAC
  AMD_ATL = prev.lib.mkForce no;

  # AMD uncore/node
  AMD_NB = prev.lib.mkForce no;
  AMD_NODE = prev.lib.mkForce no;

  # AMD SFH (sensor hub - AMD laptops only)
  AMD_SFH_HID = prev.lib.mkForce no;

  # AMD PMC/PMF (power management for AMD)
  AMD_PMC = prev.lib.mkForce no;
  AMD_PMF = prev.lib.mkForce no;
  AMD_3D_VCACHE = prev.lib.mkForce no;
  AMD_HFI = prev.lib.mkForce no;
  AMD_WBRF = prev.lib.mkForce no;
  AMD_ISP_PLATFORM = prev.lib.mkForce no;

  # AMD HSMP
  AMD_HSMP = prev.lib.mkForce no;

  # AMD crypto/CCP
  CRYPTO_DEV_CCP = prev.lib.mkForce no;
  CRYPTO_DEV_SP_CCP = prev.lib.mkForce no;
  CRYPTO_DEV_CCP_CRYPTO = prev.lib.mkForce no;
  CRYPTO_DEV_SP_PSP = prev.lib.mkForce no;

  # AMD EDAC
  EDAC_SKX = prev.lib.mkForce no; # Intel but worth checking

  # CPU - Intel only
  PROCESSOR_SELECT = yes;
  CPU_SUP_AMD = prev.lib.mkForce no;
  CPU_SUP_HYGON = prev.lib.mkForce no;
  CPU_SUP_CENTAUR = prev.lib.mkForce no;
  CPU_SUP_ZHAOXIN = prev.lib.mkForce no;
  X86_MCE_AMD = prev.lib.mkForce no;
  AMD_NUMA = prev.lib.mkForce no;
  AMD_MEM_ENCRYPT = prev.lib.mkForce no;
  PERF_EVENTS_AMD_POWER = prev.lib.mkForce no;
  PERF_EVENTS_AMD_UNCORE = prev.lib.mkForce no;
  PERF_EVENTS_AMD_BRS = prev.lib.mkForce no;


  # Chrome and Google firmware.
  CHROMEOS_ACPI = prev.lib.mkForce no;
  CHROMEOS_LAPTOP = prev.lib.mkForce no;
  CHROMEOS_OF_HW_PROBER = prev.lib.mkForce no;
  CHROMEOS_PRIVACY_SCREEN = prev.lib.mkForce no;
  CHROMEOS_PSTORE = prev.lib.mkForce no;
  CHROMEOS_TBMC = prev.lib.mkForce no;
  CROS_EC_CHARDEV = prev.lib.mkForce no;
  CROS_EC_DEBUGFS = prev.lib.mkForce no;
  CROS_EC_I2C = prev.lib.mkForce no;
  CROS_EC_ISHTP = prev.lib.mkForce no;
  CROS_EC_LIGHTBAR = prev.lib.mkForce no;
  CROS_EC_LPC = prev.lib.mkForce no;
  CROS_EC_RPMSG = prev.lib.mkForce no;
  CROS_EC_SENSORHUB = prev.lib.mkForce no;
  CROS_EC_SPI = prev.lib.mkForce no;
  CROS_EC_SYSFS = prev.lib.mkForce no;
  CROS_EC_TYPEC = prev.lib.mkForce no;
  CROS_EC_TYPEC_ALTMODES = prev.lib.mkForce no;
  CROS_EC_UART = prev.lib.mkForce no;
  CROS_EC_VBC = prev.lib.mkForce no;
  CROS_HPS_I2C = prev.lib.mkForce no;
  CROS_KBD_LED_BACKLIGHT = prev.lib.mkForce no;
  CROS_TYPEC_SWITCH = prev.lib.mkForce no;
  CROS_USBPD_LOGGER = prev.lib.mkForce no;
  CROS_USBPD_NOTIFY = prev.lib.mkForce no;
  GOOGLE_FIRMWARE = prev.lib.mkForce no;
  WILCO_EC = prev.lib.mkForce no;
  WILCO_EC_DEBUGFS = prev.lib.mkForce no;
  WILCO_EC_EVENTS = prev.lib.mkForce no;
  WILCO_EC_TELEMETRY = prev.lib.mkForce no;

  # Lenovo platform drivers.
  IDEAPAD_LAPTOP = prev.lib.mkForce no;
  LENOVO_WMI_CAMERA = prev.lib.mkForce no;
  LENOVO_WMI_CAPDATA = prev.lib.mkForce no;
  LENOVO_WMI_EVENTS = prev.lib.mkForce no;
  LENOVO_WMI_GAMEZONE = prev.lib.mkForce no;
  LENOVO_WMI_HELPERS = prev.lib.mkForce no;
  LENOVO_WMI_HOTKEY_UTILITIES = prev.lib.mkForce no;
  LENOVO_WMI_TUNING = prev.lib.mkForce no;
  LENOVO_YMC = prev.lib.mkForce no;
  THINKPAD_LMI = prev.lib.mkForce no;
  YOGABOOK = prev.lib.mkForce no;
  YT2_1380 = prev.lib.mkForce no;

  # Other CPU and board sensors.
  SENSORS_APPLESMC = prev.lib.mkForce no;
  SENSORS_DELL_SMM = prev.lib.mkForce no;
  SENSORS_GPD = prev.lib.mkForce no;
  SENSORS_HDAPS = prev.lib.mkForce no;
  SENSORS_HP_WMI = prev.lib.mkForce no;
  SENSORS_I5500 = prev.lib.mkForce no;
  SENSORS_I5K_AMB = prev.lib.mkForce no;
  SENSORS_LENOVO_EC = prev.lib.mkForce no;
  SENSORS_VIA686A = prev.lib.mkForce no;
  SENSORS_VIA_CPUTEMP = prev.lib.mkForce no;
  SENSORS_VT8231 = prev.lib.mkForce no;
  SENSORS_YOGAFAN = prev.lib.mkForce no;

  # Other laptop and appliance platforms.
  ACERHDF = prev.lib.mkForce no;
  ACER_WIRELESS = prev.lib.mkForce no;
  ACPI_CMPC = prev.lib.mkForce no;
  AMILO_RFKILL = prev.lib.mkForce no;
  APPLE_GMUX = prev.lib.mkForce no;
  AYANEO_EC = prev.lib.mkForce no;
  BARCO_P50_GPIO = prev.lib.mkForce no;
  BITLAND_MIFS_WMI = prev.lib.mkForce no;
  COMPAL_LAPTOP = prev.lib.mkForce no;
  DASHARO_ACPI = prev.lib.mkForce no;
  EEEPC_WMI = prev.lib.mkForce no;
  FUJITSU_LAPTOP = prev.lib.mkForce no;
  FUJITSU_TABLET = prev.lib.mkForce no;
  GIGABYTE_WMI = prev.lib.mkForce no;
  GPD_POCKET_FAN = prev.lib.mkForce no;
  IBM_RTL = prev.lib.mkForce no;
  INSPUR_PLATFORM_PROFILE = prev.lib.mkForce no;
  MEEGOPAD_ANX7428 = prev.lib.mkForce no;
  MERAKI_MX100 = prev.lib.mkForce no;
  MSI_EC = prev.lib.mkForce no;
  MSI_WMI = prev.lib.mkForce no;
  MSI_WMI_PLATFORM = prev.lib.mkForce no;
  MXM_WMI = prev.lib.mkForce no;
  NVIDIA_WMI_EC_BACKLIGHT = prev.lib.mkForce no;
  OXP_EC = prev.lib.mkForce no;
  PANASONIC_LAPTOP = prev.lib.mkForce no;
  PCENGINES_APU2 = prev.lib.mkForce no;
  REDMI_WMI = prev.lib.mkForce no;
  SAMSUNG_GALAXYBOOK = prev.lib.mkForce no;
  SAMSUNG_Q10 = prev.lib.mkForce no;
  SIEMENS_SIMATIC_IPC = prev.lib.mkForce no;
  SILICOM_PLATFORM = prev.lib.mkForce no;
  SONY_LAPTOP = prev.lib.mkForce no;
  SURFACE_PLATFORMS = prev.lib.mkForce no;
  SYSTEM76_ACPI = prev.lib.mkForce no;
  TOPSTAR_LAPTOP = prev.lib.mkForce no;
  TOSHIBA_BT_RFKILL = prev.lib.mkForce no;
  TOSHIBA_HAPS = prev.lib.mkForce no;
  TOSHIBA_WMI = prev.lib.mkForce no;
  TUXEDO_NB04_WMI_AB = prev.lib.mkForce no;
  WINMATE_FM07_KEYS = prev.lib.mkForce no;
  X86_ANDROID_TABLETS = prev.lib.mkForce no;
  X86_PLATFORM_DRIVERS_DELL = prev.lib.mkForce no;
  X86_PLATFORM_DRIVERS_HP = prev.lib.mkForce no;
  XIAOMI_WMI = prev.lib.mkForce no;


  # Other Intel pin controllers.
  # Alder Lake-P uses PINCTRL_TIGERLAKE and the shared Intel core.
  PINCTRL_ALDERLAKE = prev.lib.mkForce no;
  PINCTRL_INTEL_PLATFORM = prev.lib.mkForce no;
  PINCTRL_LAKEFIELD = prev.lib.mkForce no;
  PINCTRL_LYNXPOINT = prev.lib.mkForce no;
  PINCTRL_METEORLAKE = prev.lib.mkForce no;
  PINCTRL_METEORPOINT = prev.lib.mkForce no;


  # Older Intel platform devices.
  INTEL_ATOMISP2_LED = prev.lib.mkForce no;
  INTEL_ATOMISP2_PM = prev.lib.mkForce no;
  INTEL_BXTWC_PMIC_TMU = prev.lib.mkForce no;
  INTEL_BXT_PMIC_THERMAL = prev.lib.mkForce no;
  INTEL_BYTCRC_PWRSRC = prev.lib.mkForce no;
  INTEL_CHTDC_TI_PWRBTN = prev.lib.mkForce no;
  INTEL_EHL_PSE_IO = prev.lib.mkForce no;
  INTEL_INT0002_VGPIO = prev.lib.mkForce no;
  INTEL_ISHTP_ECLITE = prev.lib.mkForce no;
  INTEL_MRFLD_PWRBTN = prev.lib.mkForce no;
  INTEL_OAKTRAIL = prev.lib.mkForce no;
  INTEL_SOC_DTS_THERMAL = prev.lib.mkForce no;
  INTEL_SOC_PMIC_BXTWC = prev.lib.mkForce no;
  INTEL_SOC_PMIC_CHTDC_TI = prev.lib.mkForce no;
  INTEL_SOC_PMIC_CHTWC = prev.lib.mkForce no;
  INTEL_SOC_PMIC_MRFLD = prev.lib.mkForce no;

}
