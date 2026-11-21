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
		CI_UBIPART="image1_rootfs"
		nand_do_upgrade "$1"
		;;
	esac
}
