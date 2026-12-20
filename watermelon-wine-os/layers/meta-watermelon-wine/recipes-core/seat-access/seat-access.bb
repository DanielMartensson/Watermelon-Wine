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

# The MAC that pins the seat's Ethernet identity is minted, never copied from
# another bench: it is derived from this build's own machine name, so two benches
# are two DHCP clients without anyone having to remember to edit a file, and the
# number still carries nothing about a particular board. SEAT_MAC overrides that
# derivation - leave it empty for the derived one. A value written by hand is
# rejected unless its six octets present it as a MAC a NIC may claim: the multicast
# bit clear and the locally administered bit set, which is what a first octet of
# "02", "06", "0a" or "0e" all mean.
SEAT_MAC ?= ""
SEAT_MAC_SEED ?= "${MACHINE}"

do_install:append() {
	local mac h
	if [ -n "${SEAT_MAC}" ]; then
		mac="${SEAT_MAC}"
	else
		h=$(printf '%s' "${SEAT_MAC_SEED}" | md5sum | cut -c1-10)
		mac="02:$(printf '%s' "$h" | sed 's/../&:/g; s/:$//')"
	fi
	case "$mac" in
		[0-9a-f][26ae]:[0-9a-f][0-9a-f]:[0-9a-f][0-9a-f]:[0-9a-f][0-9a-f]:[0-9a-f][0-9a-f]:[0-9a-f][0-9a-f]) ;;
		*)
			echo "SEAT_MAC=[$mac] is not a MAC a NIC may claim: six octets whose first octet has the multicast bit clear and the locally administered bit set."
			exit 1
			;;
	esac
	sed -i "s/@SEAT_MAC@/$mac/" \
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
