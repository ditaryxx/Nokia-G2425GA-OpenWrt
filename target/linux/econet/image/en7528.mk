TRX_ENDIAN := le

define Device/en7528_generic
  $(Device/tcboot_trx)
  DEVICE_VENDOR := EN7528
  DEVICE_MODEL := Generic
  DEVICE_DTS := en7528_generic
endef
TARGET_DEVICES += en7528_generic

define Device/dasan_h660gm-a
  $(call Device/tclinux-ubi)
  DEVICE_VENDOR := DASAN
  DEVICE_MODEL := H660GM-A
  FACTORY_SIZE := 32m
  TRX_MODEL := Dewberry
  DEVICE_PACKAGES := kmod-usb2 kmod-mt7603 kmod-mt7615e kmod-mt7663-firmware-ap
endef

define Device/dasan_h660gm-a-airtel
  $(Device/dasan_h660gm-a)
  DEVICE_VARIANT := Airtel
  DEVICE_DTS := en7528_dasan_h660gm-a-airtel
endef
TARGET_DEVICES += dasan_h660gm-a-airtel

define Device/dasan_h660gm-a-generic
  $(Device/dasan_h660gm-a)
  DEVICE_VARIANT := Generic
  DEVICE_DTS := en7528_dasan_h660gm-a-generic
endef
TARGET_DEVICES += dasan_h660gm-a-generic

define Device/tplink_xc220-g3v
  $(Device/FitVmlinux)
  $(Device/EconetBootUboot)
  DEVICE_VENDOR := TP-Link
  DEVICE_MODEL := XC220
  DEVICE_VARIANT := G3v
  DEVICE_PACKAGES += hostapd-mbedtls wpa-supplicant-mbedtls \
                     kmod-mt7603 kmod-mt7615e kmod-mt7663-firmware-ap kmod-mt7663-firmware-sta \
                     airoha-en7571-firmware
endef
TARGET_DEVICES += tplink_xc220-g3v

define Device/jiofiber_en7528
  $(call Device/tclinux-ubi)
  DEVICE_VENDOR := JioFiber
  FACTORY_SIZE := 40m
  TRX_LOADADDR := 0x80002000
  KERNEL := kernel-bin | append-dtb | tclinux-free-bootbase-jump | lzma | \
    kernel-trx
  KERNEL_INITRAMFS := kernel-bin | append-dtb | tclinux-free-bootbase-jump | lzma | \
    kernel-trx
  DEVICE_PACKAGES := kmod-usb3 kmod-mt7603 kmod-mt7615e kmod-mt7663-firmware-ap
endef

define Device/jiofiber_jcow414
  $(Device/jiofiber_en7528)
  DEVICE_MODEL := JCOW414
  DEVICE_ALT0_VENDOR := JioFiber
  DEVICE_ALT0_MODEL := JCO4032
  DEVICE_DTS := en7528_jiofiber_jcow414
endef
TARGET_DEVICES += jiofiber_jcow414

define Device/jiofiber_jcow407
  $(Device/jiofiber_en7528)
  DEVICE_MODEL := JCOW407
  DEVICE_ALT0_VENDOR := JioFiber
  DEVICE_ALT0_MODEL := JCOW407-IN
  DEVICE_DTS := en7528_jiofiber_jcow407
endef
TARGET_DEVICES += jiofiber_jcow407

# Nokia G-2425G-A: U-Boot for image1 reads LZMA from offset +0x118 (280 bytes)
# but the standard TRX header is only 0x100 (256 bytes). Insert 24 zero bytes
# between the header and the LZMA payload to align with the bootloader's expectation.
define Build/nokia-pad-trx-header
	@dd if=$@ bs=256 count=1 of=$@.new 2>/dev/null
	@dd if=/dev/zero bs=24 count=1 >> $@.new 2>/dev/null
	@dd if=$@ bs=256 skip=1 >> $@.new 2>/dev/null
	@mv $@.new $@
endef

define Device/nokia_g2425ga
  $(call Device/tclinux-ubi)
  DEVICE_VENDOR := Nokia
  DEVICE_MODEL := G-2425G-A
  SUPPORTED_DEVICES := nokia,g-2425g-a nokia,g2425ga
  FACTORY_SIZE := 34m
  IMAGES := tclinux.trx sysupgrade.bin
  IMAGE/sysupgrade.bin := append-kernel | pad-to $$$$(KERNEL_SIZE) | append-ubi | \
    check-size $$$$(FACTORY_SIZE) | append-metadata
  TRX_LOADADDR := 0x80002000
  TRX_MODEL :=
  KERNEL := kernel-bin | append-dtb | tclinux-free-bootbase-jump | lzma | \
    kernel-trx | nokia-pad-trx-header
  KERNEL_INITRAMFS := kernel-bin | append-dtb | tclinux-free-bootbase-jump | lzma | \
    kernel-trx | nokia-pad-trx-header
  DEVICE_PACKAGES := kmod-usb2 kmod-usb3 kmod-mt7603 kmod-mt7615e kmod-mt7663-firmware-ap
  DEVICE_DTS := en7528_nokia_g2425ga
endef
TARGET_DEVICES += nokia_g2425ga
