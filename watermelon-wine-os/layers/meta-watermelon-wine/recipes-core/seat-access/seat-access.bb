SUMMARY = "Deterministic access to the Watermelon Wine seat"
DESCRIPTION = "Stable Ethernet identity, a fixed hostname and a boot line \
so the seat can be reached after a flash without console work. No key material and nothing naming one particular bench lives in this layer."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit systemd

# the report unit is enabled in the image, so systemd.bbclass has to know it
SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "seat-net-report.service"

SRC_URI = " \
    file://10-seat-mac.link \
    file://no-mac-suffix.conf \
    file://seat-net-report \
    file://seat-net-report.service \
"

S = "${UNPACKDIR}"

# The MAC that pins the seat's Ethernet identity is minted per bench, never
# copied from another one: a locally administered address (first octet 02,
# 06, ...) any bench may pick, and two benches that ever share a LAN should
# pick different ones. Put yours in the machine conf or local.conf as
# SEAT_MAC; the default below is a placeholder, not any board's number.
SEAT_MAC ?= "02:00:00:00:00:01"

do_install:append() {
	sed -i "s/@SEAT_MAC@/${SEAT_MAC}/" \
		${D}${sysconfdir}/systemd/network/10-seat-mac.link
}

do_install() {
	# No key material lives here. Whoever sits at this bench keeps their own
	# public key on the desk and puts it in place after a flash:
	#	ssh root@SEAT 'install -d -m 700 /root/.ssh'
	#	cat ~/seat-keys/authorized_keys | ssh root@SEAT 'cat > /root/.ssh/authorized_keys'
	# so the image ships the vendor's own access and this layer says nothing
	# about who holds a key to it, while the seat still answers ssh the moment
	# Ethernet is up.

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
    ${sysconfdir}/systemd/network/10-seat-mac.link \
    ${sysconfdir}/systemd/system/st-hostname.service.d/no-mac-suffix.conf \
    /usr/libexec/seat-net-report \
    ${systemd_unitdir}/system/seat-net-report.service \
"
