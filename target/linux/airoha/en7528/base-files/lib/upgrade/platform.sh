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
    local magic=$(get_magic_long "$1")
    if [ "$magic" = "48445232" -o "$magic" = "32524448" ]; then
      echo "Flashing image directly to Bank 1 (image1)..."
      local mtdnum=$(find_mtd_index "image1")
      if [ -n "$mtdnum" ]; then
        mtd write "$1" "image1"
        local conf_tar="/tmp/sysupgrade.tgz"
        if [ -f "$conf_tar" ]; then
          local ubimtd=$(find_mtd_index "ubi")
          [ -n "$ubimtd" ] && ubiattach -m "$ubimtd" 2>/dev/null || true
          nand_restore_config "$conf_tar" || true
        fi
        return 0
      fi
    fi
    CI_KERNPART="image1_kernel"
    CI_UBIPART="ubi"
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
