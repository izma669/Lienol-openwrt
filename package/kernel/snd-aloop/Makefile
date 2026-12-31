#
# ALSA loopback driver (snd-aloop) - in-tree kernel module
#
include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=snd-aloop
PKG_RELEASE:=2
PKG_LICENSE:=GPL-2.0

include $(INCLUDE_DIR)/package.mk

define KernelPackage/snd-aloop
  SUBMENU:=Sound
  TITLE:=ALSA loopback driver
  DEPENDS:=kmod-sound-core
  KCONFIG:=
  FILES:=$(LINUX_DIR)/sound/drivers/snd-aloop.ko
  AUTOLOAD:=$(call AutoLoad,60,snd-aloop)
  MODPARAMS.snd-aloop:=enable=1,0 pcm_substreams=2,2 index=5 id=Loopback
endef

define KernelPackage/snd-aloop/description
 ALSA loopback driver, provides the virtual "Loopback" sound card
 used as the audiomix mix bus for OwnTone / AirPlay / DLNA + Snapcast.
endef

define Build/Compile
	+$(MAKE) $(KERNEL_MAKEOPTS) \
		M="$(LINUX_DIR)/sound/drivers" \
		CONFIG_SND_ALOOP=m \
		modules
endef

$(eval $(call KernelPackage,snd-aloop))
