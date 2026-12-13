SUMMARY = "Deterministic access to the Watermelon Wine seat"
DESCRIPTION = "Root authorized key, stable Ethernet identity and a fixed hostname \
so the seat can be reached after a flash without console work."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit systemd

# the report unit is enabled in the image, so systemd.bbclass has to know it
SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "seat-net-report.service"

SRC_URI = " \
    file://authorized_keys \
    file://10-seat-mac.link \
    file://no-mac-suffix.conf \
    file://seat-net-report \
    file://seat-net-report.service \
"

S = "${UNPACKDIR}"

do_install() {
	# The seat's test scripts log in as root over dropbear; the key is the
	# laptop's id_rsa_ubuntu, the same key that reaches the build host.
	install -d -m 0700 ${D}/root/.ssh
	install -m 0600 ${S}/authorized_keys ${D}/root/.ssh/authorized_keys

	# networkd reads its own directory, which nothing in this recipe has
	# created yet in the image root: the link file below is the first thing
	# that goes there, so the directory is made for it explicitly. Without
	# this the task dies with "install: cannot create regular file
	# .../image/etc/systemd/network/10-seat-mac.link: No such file or directory".
	install -d -m 0755 ${D}${sysconfdir}/systemd/network
	install -m 0644 ${S}/10-seat-mac.link ${D}${sysconfdir}/systemd/network/10-seat-mac.link

	# st-hostname.service builds the name from end0's MAC. The seat has a fixed
	# name now, and a fixed MAC would make the generated name long and ugly, so
	# turn the vendor service's ExecStart into a no-op via a drop-in.  A mask
	# would fight systemctl enable at image build time.
	install -d ${D}${sysconfdir}/systemd/system/st-hostname.service.d
	install -m 0644 ${S}/no-mac-suffix.conf \
		${D}${sysconfdir}/systemd/system/st-hostname.service.d/no-mac-suffix.conf

	# The seat says one line about its own Ethernet in the boot log, so a flash
	# can be checked without a console session: the address end0 answers on, the
	# gateway the DHCP reply gave, and that the ssh listener is up.
	install -d ${D}${libexecdir}
	install -m 0755 ${S}/seat-net-report ${D}${libexecdir}/seat-net-report
	install -d ${D}${systemd_unitdir}/system
	install -m 0644 ${S}/seat-net-report.service ${D}${systemd_unitdir}/system/seat-net-report.service
}

FILES:${PN} = " \
    /root/.ssh/authorized_keys \
    ${sysconfdir}/systemd/network/10-seat-mac.link \
    ${sysconfdir}/systemd/system/st-hostname.service.d/no-mac-suffix.conf \
    /usr/libexec/seat-net-report \
    ${systemd_unitdir}/system/seat-net-report.service \
"
