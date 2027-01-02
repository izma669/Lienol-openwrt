include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-syslog-server
PKG_VERSION:=1.3.1
PKG_RELEASE:=1
PKG_MAINTAINER:=Custom

LUCI_TITLE:=LuCI support for Multi-Client Syslog-NG Log Server
LUCI_DEPENDS:=+syslog-ng
LUCI_PKGARCH:=all

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
