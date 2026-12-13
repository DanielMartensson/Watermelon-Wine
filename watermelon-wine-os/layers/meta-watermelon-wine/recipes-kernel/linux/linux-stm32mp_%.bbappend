FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}/6.6:"

SRC_URI:append = " \
    file://tim-pwm.config \
    file://0001-ASoC-stm32-i2s-reprogram-low-kernel-clock.patch \
    file://0002-net-stmmac-dwmac-stm32-keep-ETH_CLK125-with-eth-ck.patch \
"

KERNEL_CONFIG_FRAGMENTS:append = " ${UNPACKDIR}/tim-pwm.config"
