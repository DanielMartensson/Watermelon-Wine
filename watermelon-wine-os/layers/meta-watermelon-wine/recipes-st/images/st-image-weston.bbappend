# vulkan-tools ships vulkaninfo (+ vkcube, enabled by the ST bbappend) used to
# validate the GCNano/Vivante Vulkan driver on STM32MP25.
# qtwayland + qtwayland-plugins ship the Qt6 QPA "wayland" platform plugin
# (libqwayland-egl.so + libqwayland-generic.so in /usr/lib/plugins/platforms)
# required by nano_browser and ytgst on the weston display; without it the
# apps crash with "no Qt platform plugin".
CORE_IMAGE_EXTRA_INSTALL:append = " \
    vulkan-tools \
    qtwayland \
    qtwayland-plugins \
"
# gstreamer1.0-plugins-base-opus ships libgstopus.so, the Opus element the
# seat's game audio needs: opennow-streamer's NVST transport negotiates Opus
# 48 kHz stereo on every cloud session, and layers/meta-watermelon-wine's
# plugins-base bbappend turns that feature on, so the element the feature
# builds has to be in the rootfs as well or the switch has no effect.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    gstreamer1.0-plugins-base-opus \
"
# The console needs its RAM, not the demo tooling. netdata alone costs
#   netdata.service  20 MB RSS plus /usr/libexec/netdata/plugins.d/python.d.plugin
#   19 MB of python3, and it re-reads /proc every few seconds on a 60 FPS
#   stream, which is CPU the compositor then has to skip frames around.
# ModemManager has no modem on the board. PACKAGE_EXCLUDE drops them from the
# packed rootfs; nothing in the game stack depends on them.
PACKAGE_EXCLUDE:append = " netdata modem-manager-modemsinifo "

# libsdl2-mixer ships libSDL2_mixer.so, the SDL audio playback library the games
# need for their sound effects: the engine's own default snd_sfxdevice is
# SNDDEVICE_SB (src/i_sound.c:52) and the SDL2_mixer module is what owns
# SNDDEVICE_SB (src/i_sdlsound.c:1120), the only alternative in that table being
# the pcsound module, which wants a /dev/dsp the seat does not have. The seat
# carries no libSDL2_mixer today, so without this line the engine the games run
# on is linked against a library the rootfs does not have. Its pkgconfig entry
# is the one layers/meta-watermelon-wine/recipes-graphics/libsdl/
# libsdl2-mixer_2.0.4.bbappend writes, which is what the engine's own
# PKG_CHECK_MODULES(SDLMIXER, [SDL2_mixer >= 2.0.2]) probe reads.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    libsdl2-mixer \
"

# The seat's test scripts log in as root with the empty password the
# OpenSTLinux dev image allows.  meta-st's own local.conf template carries
# empty-root-password; this build's local.conf lost it, so the root account was
# left locked (root:* in /etc/shadow) and dropbear -B had nothing to accept.
EXTRA_IMAGE_FEATURES:append = " empty-root-password"

# Root authorized key, a MAC that does not change per boot, a fixed fallback
# address and the fixed hostname: after a flash the seat is reachable without
# console work.
CORE_IMAGE_EXTRA_INSTALL:append = " seat-access"

# Weston draws the pointer from an Xcursor theme, and the image installed only
# adwaita-icon-theme-symbolic: /usr/share/icons/Adwaita had no cursors/ directory
# at all, so the seat showed no mouse arrow even after the USB pointer worked.
# OE splits the cursor images into their own package; weston-init.bbappend adds
# the /usr/share/icons/default name that libwayland-cursor falls back to.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    adwaita-icon-theme-cursors \
"

# Kodi converts its text through iconv: WCHAR_T -> UTF-32LE for the GUI, UTF-16
# for subtitles and CP437 -> UTF-8 for archive names. OE splits those modules out
# of glibc, and the image carried only ISO8859-1, so every label went through
#   GetConverter: iconv_open() for "WCHAR_T" -> "UTF-32LE" failed, errno = 22
# and the panel drew the skin with no text in it. CP437 is an alias of IBM437 in
# glibc's own gconv-modules table.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    glibc-gconv-utf-16 \
    glibc-gconv-utf-32 \
    glibc-gconv-ibm437 \
    glibc-gconv-cp1252 \
"

# kodi-addons-iptvsimple is the IPTV Simple PVR client: the add-on that turns
# an M3U playlist into Kodi's live-TV list. It is built by meta-embedded-apps
# because Kodi's mirrors carry no Linux binary build of this binary add-on.
# The channel list itself is generated on the seat's card under /gamedata/iptv
# and never committed here, and the settings naming that file are written with
# the rootfs post-process below.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    kodi-addons-iptvsimple \
"

# Samsung TV Plus is the second live-TV list on the seat: slyguy.samsung.tv.plus
# and the two add-ons it needs, built by meta-embedded-apps' kodi-addons-
# samsungtvplus from the zips at slyguy.uk. It costs the image nothing to watch:
# the add-on asks for no account and no credential, its channels are plain
# HLS, so the resolved address goes through the same playercorefactory rule
# as the IPTV channels and decodes on the VPU. The recipe patches out the
# repository.slyguy import and the service's check_repo() call, so nothing
# here can replace itself from a third-party repository at runtime.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    kodi-addons-samsungtvplus \
"

# The fteqw launcher this layer writes has a default tree, and that tree is
# LibreQuake: README.md of recipes-games/fteqw line 13, "/usr/bin/fteqw  the
# launcher this recipe writes; default = the LibreQuake tree", and the same file
# at line 89 spells the row out (-basedir /usr/share/librequake -game id1
# -quake). That payload is the only game data the layer fetches at all, because
# it is LibreQuake's own free content (its recipe's own LICENSE = "BSD-3-Clause
# & GPL-2.0-only", two checksums, docs/COPYING and docs/misc-docs/COPYING),
# so it belongs in the image rather than in a hand install.
#
# Hand-installing it on the seat does not work here, measured: the board has
# no ar at all (sh: ar: not found), and dpkg's own extractor stops on this
# package's data member -
#
#   dpkg-deb (subprocess): decompressing archive '...librequake.deb' member
#   'data.tar': lzma error: compressed data is corrupt
#   cannot copy extracted data for './usr/share/librequake/id1/maps/lqdm8.bsp':
#   unexpected end of file or stream
#
# while the identical bytes (sha256 85331d33b9523a8c1c310f0bf37735867b2af3354582b2bde368164ae4fe4459
# on both sides) unpack with tar on the build host, so it is the seat's
# dpkg-deb/xz path that cannot take this member, not the package. Shipping it
# in the image removes the hand install, and the apt/dpkg path is not asked to
# do it either: the deb is installed at do_rootfs by the image itself.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    librequake \
"

# Kodi must hand its films and its live streams to kodi-gst-player, which decodes
# H.264 on the VPU: measured on the seat at 24.5% of a core against 77% in
# Kodi's own FFmpeg player on the same 1080p60 film. The rule lives in the seat
# user's userdata, so Kodi's stock system file stays untouched and a user can
# still override it. It is written here rather than shipped by a package because
# a package cannot own a path under /home/weston: do_package cannot resolve uid
# 1000 on the target ("owned by uid 1000 ... doesn't match any user/group on
# target"). The text is a heredoc because neither ${THISDIR} nor ${LAYERDIR} is
# set when an image task function runs - both expand to nothing there.
#
# The add-on package can carry pvr.iptvsimple's own payload, but not the seat's
# choice of playlist: that path belongs to the seat user's userdata too, and a
# generated card file is not part of the repository. The instance file below is
# the settings file Kodi's own value loader reads for instance 1: version 2 is
# the current value format, and only m3uPathType and m3uPath have to be written
# because every other setting starts from the add-on's own default.
#
# Kodi's system add-on manifest is written after dpkg has installed the kodi
# package. The IPTV add-on package cannot own that manifest as well, or dpkg
# reports a file conflict with kodi, and Kodi creates the row for a newly
# discovered add-on during its own database sync: an optional entry makes that
# row enabled once, without a hand-made database row that would later override a
# user's disabled choice.
rootfs_kodi_seat_config() {
    install -d ${IMAGE_ROOTFS}/home/weston/.kodi/userdata
    cat > ${IMAGE_ROOTFS}/home/weston/.kodi/userdata/playercorefactory.xml <<'KODIRULE'
<?xml version="1.0" encoding="UTF-8"?>
<!-- The seat's Kodi hands its films and its live streams to kodi-gst-player,
     which decodes H.264 on the VPU and draws the picture in its own framed
     window inside the compositor. The picture and sound never pass through
     Kodi's FFmpeg then, which is the difference measured on the seat: 24.5% of
     a core in this player against 77% in Kodi's own player.

     Local films are matched by extension. A live stream (the IPTV playlist's
     HLS address, or any remote mp4) is matched by internetstream. Kodi reads a
     PVR row's real stream address into the item's dynamic path before the player
     is chosen, so an IPTV channel counts as that live stream and is handed to
     this player. Only a plugin:// item stays with Kodi: a plugin is a tree of
     add-on calls, not an address this player can be launched with. -->
<playercorefactory>
  <players>
    <player name="KodiGstPlayer" type="ExternalPlayer" audio="false" video="true">
      <filename>/usr/bin/kodi-gst-player</filename>
      <args>"{1}"</args>
      <hidexbmc>true</hidexbmc>
      <hideconsole>true</hideconsole>
      <warpcursor>none</warpcursor>
    </player>
  </players>
  <rules action="prepend">
    <rule name="films on the disk" video="true"
          filetypes="mp4|mkv|avi|mov|m4v|webm|ts|m2ts|mpg|mpeg|wmv|flv|ogv|3gp|vob"
          player="KodiGstPlayer" />
    <rule name="live streams" video="true" internetstream="true"
          player="KodiGstPlayer" />
  </rules>
</playercorefactory>
KODIRULE
    install -d ${IMAGE_ROOTFS}/home/weston/.kodi/userdata/addon_data/pvr.iptvsimple
    cat > ${IMAGE_ROOTFS}/home/weston/.kodi/userdata/addon_data/pvr.iptvsimple/instance-settings-1.xml <<'KODIIPTV'
<?xml version="1.0" encoding="UTF-8"?>
<settings version="2">
  <setting id="m3uPathType">0</setting>
  <setting id="m3uPath">/gamedata/iptv/sweden-france.m3u8</setting>
</settings>
KODIIPTV
    if [ -f ${IMAGE_ROOTFS}/usr/share/kodi/system/addon-manifest.xml ] && \
       ! grep -q '<addon optional="true">pvr.iptvsimple</addon>' \
            ${IMAGE_ROOTFS}/usr/share/kodi/system/addon-manifest.xml; then
        sed -i 's#</addons>#  <addon optional="true">pvr.iptvsimple</addon>\n</addons>#' \
            ${IMAGE_ROOTFS}/usr/share/kodi/system/addon-manifest.xml
    fi
    chown -R 1000:1000 ${IMAGE_ROOTFS}/home/weston/.kodi
}
ROOTFS_POSTPROCESS_COMMAND += "rootfs_kodi_seat_config; "

# The seat's session runs in the C locale until the image names one: systemd
# takes LANG from /etc/locale.conf for every service and user manager, and
# this image had no such file, so weston's environment (and every program
# started from its panel) carried LANG=C with the ANSI_X3.4-1968 charset.
# Qt 6 says so on every start:
#   Detected locale "C" with character encoding "ANSI_X3.4-1968", which is not UTF-8.
#   Qt depends on a UTF-8 locale, but has failed to switch to one.
# (measured with FeatherPad 1.6.5 before this line existed). The locale data is
# already on the image - meta-st's st-image-weston.bb sets IMAGE_LINGUAS to
# "en-us" and glibc-binary-localedata-en-us installs /usr/lib/locale/en_US - so
# the default locale is all that is missing.
rootfs_seat_locale() {
    printf 'LANG=en_US.UTF-8\n' > ${IMAGE_ROOTFS}/etc/locale.conf
}
ROOTFS_POSTPROCESS_COMMAND += "rootfs_seat_locale; "


# A flash must not shrink the card the games live on. Measured on the seat right
# after flashing this round's previous raw: /gamedata mounted, `df -h /gamedata`
# said "14M 46K 13M", `ls /gamedata` said only lost+found, and every byte of the
# partition past 16 MiB was zero, so the flash had replaced the card's game data.
# Two upstream facts add up to that:
#   - the filesystem the flashlayout ships for a partition is sized from its own
#     content, and this partition has none: image_types-stsplitpartitions.bbclass
#     455-465, the branch for a partition that is not boot or vendor, sets
#     partition_size=$CALCULATED_SIZE, the du of the split partition directory, and
#     only clamps that up to 16384 KiB, whatever the size in the machine conf says.
#     Measured on the payload: .../st-image-weston-...-extensible.splitted-gamedata
#     .ext4 was 16,777,216 bytes with dumpe2fs Block count 16384, Inode count 4096
#     and Block size 1024.
#   - the flasher writes that payload into the partition with dd at the partition
#     offset, and nothing resizes it: grep finds no resize2fs in create_sdcard_from_
#     flashlayout.sh, so the 5.7 GiB partition sgdisk clamps to the raw's end kept
#     14 MiB of usable filesystem.
# GAMEDATA_FS_KIB is what the partition can hold inside the raw: DEFAULT_RAW_SIZE
# is 10737 MiB (create_sdcard_from_flashlayout.sh:36) and the generated TSV starts
# gamedata at 0x1332FC400 = 5,153,215,744 bytes, leaving 6,105,344,768 bytes; 1 MiB
# is held back for the GPT the flasher writes at the end of the raw, so 5,960,704 KiB
# fits. -m 0 because the 5% superuser reserve would otherwise cost 284 MiB on a card
# holding no root files, and mke2fs's own density then gives ~363k inodes instead of
# 4096, which is what a tree of thousands of game files needs. Growing the card's
# filesystem after a flash, measured on this seat: resize2fs /dev/mmcblk0p11 took it
# to 5961724 (1k) blocks, 1490944 inodes, 5.4G for 46K used.
# What no flash can do is keep the card's content: the payload is part of the flash,
# so /gamedata is re-installed after every flash. The build host keeps the copy at
# ~/scratch/gamedata-backup, and the layer README carries the backup and restore
# one-liner, host to local to seat, because the build host cannot ssh to the seat.
#
# The hook is IMAGE_CMD:stsplitpartitions:append and not do_image_stsplitpartitions:
# append: openembedded-core's meta/classes-recipe/image.bbclass:500-522 builds do_image
# _<type> after the recipe, and so after this bbappend, by inlining IMAGE_CMD:<type> -
# measured here, an append on the task name parses but is not in the `bitbake -e
# st-image-weston` body of that task, while the IMAGE_CMD flag is. IMAGE_CMD:ext4:
# append has the same shape in openembedded-core's own recipes-core/images/
# build-appliance-image_15.0.0.bb:45.
GAMEDATA_FS_KIB ?= "5960704"
IMAGE_CMD:stsplitpartitions:append() {
    local gfs
    # "-type f" and the dash before the version keep the payload's own symlink out
    # of the loop: writing through it would replace it by a second 5.7 GiB file.
    for gfs in $(find "${IMGDEPLOYDIR}" -maxdepth 1 -type f -name "*splitted-gamedata-*.ext4"); do
        bbnote "gamedata: the empty partition payload is rebuilt at ${GAMEDATA_FS_KIB} KiB"
        rm -f "${gfs}"
        dd if=/dev/zero of="${gfs}" bs=1024 count=0 seek="${GAMEDATA_FS_KIB}" 2>/dev/null
        mkfs.ext4 -q -F -m 0 -L gamedata "${gfs}" 2>/dev/null
    done
}
