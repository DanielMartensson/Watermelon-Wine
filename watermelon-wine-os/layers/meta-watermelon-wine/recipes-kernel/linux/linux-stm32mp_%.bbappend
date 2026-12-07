# meta-st's linux-stm32mp_6.18.bb sets LINUX_VERSION = "6.18" and keeps its own
# files under file://${LINUX_VERSION}/, so our fragment and patch live beside them
# and follow the same variable instead of a hardcoded release.
FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}/${LINUX_VERSION}:"

SRC_URI:append = " \
    file://tim-pwm.config \
    file://0001-ASoC-stm32-i2s-reprogram-low-kernel-clock.patch \
"

KERNEL_CONFIG_FRAGMENTS:append = " ${UNPACKDIR}/tim-pwm.config"
