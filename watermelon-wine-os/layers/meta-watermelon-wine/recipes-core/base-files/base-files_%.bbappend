# One OS-level switch for this board: the media partition the seat's films and
# game payloads live on. /gamedata is its own ext4 partition and the vendor's
# fstab leaves it unmounted, so every reboot left the media path empty: the
# players read an empty directory, and the root filesystem, which has about a
# fifth of its space free, carries nothing the players need anyway.
#
# The line is appended to the vendor's fstab rather than replacing the file:
# the fstab is a conffile the base-files recipe installs from its own directory,
# and the vendor's own lines - the commented boot, vendor and usr-local ones -
# are what this seat's boot layout is described by.
#
# The device is named by its partition label, not by its uuid: the seat's
# by-partuuid/e91c4e10-16e6-4c0e-bd0e-77becf4a3582 link now resolves to
# mmcblk0p10, the rootfs partition, so the uuid this layer used to name is
# stale, while by-partlabel/gamedata still resolves to mmcblk0p11, the
# partition the media is on. systemd's fstab generator resolves the symlink and
# makes the mount wait for the device, so the mount does not race the
# partition's arrival.
#
# fsck pass 0: the partition carries media, not the root filesystem, and an
# fsck of 2.5 GB of ext4 on every boot is boot time the seat does not need.
do_install:append() {
    printf '%s\n' '' '# Added by meta-watermelon-wine: the media partition.' '/dev/disk/by-partlabel/gamedata /gamedata ext4 defaults 0 0' >> ${D}${sysconfdir}/fstab

    # the mount point has to exist in the rootfs or the fstab line has nothing
    # to mount onto
    install -d ${D}/gamedata

    # The vendor's st-hostname.service appends end0's MAC to the hostname. The
    # seat is reached by a fixed name instead (seat-access masks that service),
    # and this is also what avahi publishes as watermelon-wine.local.
    printf 'watermelon-wine\n' > ${D}${sysconfdir}/hostname
    printf '127.0.1.1\twatermelon-wine\n' >> ${D}${sysconfdir}/hosts
}
