FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# Off for normal use. The patch below puts CONFIG_LOG=y with CONFIG_LOG_MAX_LEVEL=7
# in the stm32mp25 defconfig and wires ST's debug UART to the SoC console block at
# 0x40220000 (serial@40220000 in the seat's own devicetree). It belongs together
# with ST's switch ST_UBOOT_DEBUG_TRACE = "1" in local.conf: with both off the
# loader carries ST's silent_mode patch and its silent fragment and says nothing,
# which is what the seat runs day to day; with both on it narrates the device
# tree, which is how the seat's boot was diagnosed.
#SRC_URI += "file://0001-Add-log-console-output-for-u-boot.patch"

# The trap path ends with a colon like every other append in the layer does:
# with a trailing slash instead it glues itself onto the next FILESEXTRAPATHS
# entry, and BitBake then searches for "files//home/.../0001-....patch" and
# never finds the file.
