#
# ALSA loopback driver (snd-aloop) - in-tree kernel module
#
include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=snd-aloop
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0

include $(INCLUDE_DIR)/package.mk

define KernelPackage/snd-aloop
  SUBMENU:=Sound
  TITLE:=ALSA loopback driver
  DEPENDS:=kmod-sound-core
  KCONFIG:=CONFIG_SND_ALOOP
  FILES:=$(LINUX_DIR)/sound/drivers/snd-aloop.ko
  AUTOLOAD:=$(call AutoLoad,60,snd-aloop)
endef

define KernelPackage/snd-aloop/description
 ALSA loopback driver, provides the virtual "Loopback" sound card
 used as the input of CamillaDSP.
endef

define Build/Compile
	+$(MAKE) -C $(LINUX_DIR) \
		ARCH="$(LINUX_KARCH)" \
		CROSS_COMPILE="$(TARGET_CROSS)" \
		M="$(LINUX_DIR)/sound/drivers" \
		modules
endef

$(eval $(call KernelPackage,snd-aloop))
