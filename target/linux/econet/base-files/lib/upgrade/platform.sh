platform_check_image() {
	local board=$(board_name)

	case "$board" in
	chinamobile,gs3101|\
	dasan,h660gm-a-airtel|\
	dasan,h660gm-a-generic|\
	jiofiber,jcow407|\
	jiofiber,jcow414|\
	nokia,g-2425g-a|\
	nokia,g2425ga)
		return 0
		;;
	esac

	return 1
}

platform_do_upgrade() {
	local board=$(board_name)

	case "$board" in
	chinamobile,gs3101|\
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
			echo "Flashing image directly to Bank 1 (image1)..."
			local mtdnum=$(find_mtd_index "image1")
			if [ -n "$mtdnum" ]; then
				# The "ubi" concat covers image1_rootfs, which is
				# part of "image1"; detach before overwriting it.
				nand_detach_ubi "ubi" || true
				if ! mtd write "$1" "image1"; then
					echo "failed to write the image to image1"
					return 1
				fi
				local conf_tar="/tmp/sysupgrade.tgz"
				if [ -f "$conf_tar" ]; then
					local ubimtd=$(find_mtd_index "ubi")
					local ubidev
					[ -n "$ubimtd" ] && ubiattach -m "$ubimtd" 2>/dev/null || true
					ubidev=$(nand_find_ubi "ubi")
					# A freshly flashed image only contains the
					# read-only rootfs volume. Create rootfs_data so
					# nand_restore_config() has somewhere to write.
					if [ -n "$ubidev" ] && \
					   [ -z "$(nand_find_volume "$ubidev" rootfs_data)" ]; then
						ubimkvol "/dev/$ubidev" -N rootfs_data -m 2>/dev/null || true
					fi
					nand_restore_config "$conf_tar" || true
				fi
				sync
				return 0
			fi
			echo "cannot find the image1 MTD partition"
			return 1
		fi
		nand_do_upgrade "$1"
		;;
	esac
}
