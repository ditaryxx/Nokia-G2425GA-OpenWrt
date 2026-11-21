include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-package-manager
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=Apache-2.0

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-package-manager
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Package management application
  DEPENDS:=+luci-base
  PROVIDES:=luci-app-opkg
endef

define Package/luci-app-package-manager/description
  LuCI package management interface supporting APK and OPKG.
endef

define Build/Compile
endef

define Package/luci-app-package-manager/install
	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d
	$(INSTALL_DATA) ./files/luci-app-package-manager.json $(1)/usr/share/luci/menu.d/
	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./files/acl-package-manager.json $(1)/usr/share/rpcd/acl.d/luci-app-package-manager.json
	$(INSTALL_DIR) $(1)/usr/libexec
	$(INSTALL_BIN) ./files/package-manager-call $(1)/usr/libexec/
	$(INSTALL_DIR) $(1)/www/luci-static/resources/view
	$(INSTALL_DATA) ./files/package-manager.js $(1)/www/luci-static/resources/view/
endef

$(eval $(call BuildPackage,luci-app-package-manager))
