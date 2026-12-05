REQUIRE_IMAGE_METADATA=1
RAMFS_COPY_BIN='fitblk fit_check_sign'

platform_do_upgrade() {
  local board=$(board_name)

  case "$board" in
  dasan,h660gm-a-airtel|\
  dasan,h660gm-a-generic|\
  jiofiber,jcow407|\
  jiofiber,jcow414)
    CI_KERNPART="tclinux_kernel"
    nand_do_upgrade "$1"
    ;;
  nokia,g-2425g-a|\
  nokia,g2425ga)
    [ -x /sbin/en75_chboot ] && /sbin/en75_chboot openwrt || true
    CI_KERNPART="image1_kernel"
    CI_UBIPART="ubi"
    local magic=$(get_magic_long "$1")
    if [ "$magic" = "48445232" -o "$magic" = "32524448" ]; then
      echo "Flashing HDR2 image to Bank 1 ($CI_KERNPART + $CI_UBIPART)..."
      local ubimtd=$(find_mtd_index "$CI_UBIPART")
      local total_bytes=$(wc -c < "$1")
      local ubi_bytes=$((total_bytes - 4194304))
      if [ -n "$ubimtd" ] && [ "$ubi_bytes" -gt 0 ]; then
        nand_detach_ubi "$CI_UBIPART" || true
        dd if="$1" bs=131072 count=32 2>/dev/null | mtd write - "$CI_KERNPART"
        dd if="$1" bs=131072 skip=32 2>/dev/null | \
          ubiformat "/dev/mtd$ubimtd" -S "$ubi_bytes" -y -f - && \
          ubiattach -m "$ubimtd" 2>/dev/null || true
        nand_do_restore_config || true
        return 0
      fi
    fi
    nand_do_upgrade "$1"
    ;;
  tplink,xc220-g3v)
    # Raw NOR, no UBI: the whole sysupgrade.bin (FIT kernel + squashfs
    # rootfs + metadata) goes straight into the "firmware" MTD partition.
    # nand_do_upgrade (the default below) assumes a NAND/UBI layout and
    # will ubiformat this partition instead -- wrong for this device.
    PART_NAME="firmware"
    default_do_upgrade "$1"
    ;;
  *)
    nand_do_upgrade "$1"
    ;;
  esac
  sync
}

platform_check_image() {
  local board=$(board_name)

  case "$board" in
  nokia,g-2425g-a|\
  nokia,g2425ga)
    local magic=$(get_magic_long "$1")
    if [ "$magic" = "48445232" -o "$magic" = "32524448" ]; then
      return 0
    fi
    ;;
  esac
  return 0
}
