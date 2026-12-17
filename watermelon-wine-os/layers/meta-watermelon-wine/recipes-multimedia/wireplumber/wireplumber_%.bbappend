# USB headset output selection on the seat: see 60-seat-audio.conf.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://60-seat-audio.conf"

do_install:append() {
    install -d "${D}${sysconfdir}/wireplumber/wireplumber.conf.d"
    install -m 0644 "${UNPACKDIR}/60-seat-audio.conf" \
        "${D}${sysconfdir}/wireplumber/wireplumber.conf.d/60-seat-audio.conf"
}

FILES:${PN} += "${sysconfdir}/wireplumber/wireplumber.conf.d/60-seat-audio.conf"
