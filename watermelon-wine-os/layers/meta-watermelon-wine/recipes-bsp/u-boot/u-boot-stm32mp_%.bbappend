FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# The seat's u-boot stage prints nothing at all once OP-TEE jumps to it at
# 0x84000000, so the loader's own trace switches go back on: this patch puts
# CONFIG_LOG=y with CONFIG_LOG_MAX_LEVEL=7 in the stm32mp25 defconfig and wires
# ST's debug UART to the SoC console block at 0x40220000, which is the console
# the seat's devicetree already declares (serial@40220000) and what the ST
# "U-Boot - How to debug" page asks for.
SRC_URI += "file://0001-Add-log-console-output-for-u-boot.patch"

# The trap path ends with a colon like every other append in the layer does:
# with a trailing slash instead it glues itself onto the next FILESEXTRAPATHS
# entry, and BitBake then searches for "files//home/.../0001-....patch" and
# never finds the file.