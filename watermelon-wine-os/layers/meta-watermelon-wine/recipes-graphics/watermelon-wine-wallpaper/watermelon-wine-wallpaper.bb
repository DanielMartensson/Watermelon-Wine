SUMMARY = "The seat's own desktop background"
DESCRIPTION = "One photograph for weston's desktop: a glass of red beside a slice of \
the fruit this image is named for, cropped to cover the 1920x1080 the vendor's own \
background ships at. Installed with the credit line the photograph is under, in the \
directory weston-init already uses for it."

# The photograph is under the Unsplash licence: free to use, including commercially,
# as long as the photographer is credited, so the credit ships with it. "Unsplash" is
# not one of the SPDX ids oe knows, so do_package prints a warning about the name;
# the text file below is the licence text LIC_FILES_CHKSUM reads, which is what
# keeps that warning honest rather than a placeholder.
LICENSE = "Unsplash"
LIC_FILES_CHKSUM = "file://wallpaper-attribution.txt;md5=8158bc741f5cbda89e058b88a0b1758c"

SRC_URI = " \
    file://watermelon-wine-1920x1080.jpg \
    file://wallpaper-attribution.txt \
"

S = "${UNPACKDIR}"

# Nothing new is asked of weston for this. st's own weston-init installs
# ST30739_background-1920x1080.png into ${datadir}/weston/backgrounds and names it
# in weston.ini as [shell] background-image=, with background-type=scale-crop beside
# it, so this recipe only has to put a file in that directory and weston-init.bbappend
# only has to point the same key at it: no patched compositor, no new ini key,
# nothing desktop-shell has to be told about.
#
# The laid-out file cuts none of the photograph away: the whole 3:2 frame sits
# at the panel's height (1620x1080) in the middle, and the 150 px each side are
# filled with the same photograph scaled to cover, blurred and darkened - a
# cover crop cropped the top and bottom off the glass and read as too zoomed
# on the screen. JPEG quality 85, 185 kB, because this is a root filesystem on
# one partition and the vendor's own background is 112 kB.
do_install() {
    install -d -m 0755 ${D}${datadir}/weston/backgrounds
    install -m 0644 ${S}/watermelon-wine-1920x1080.jpg ${D}${datadir}/weston/backgrounds/
    install -m 0644 ${S}/wallpaper-attribution.txt ${D}${datadir}/weston/backgrounds/
}

FILES:${PN} = " \
    ${datadir}/weston/backgrounds/watermelon-wine-1920x1080.jpg \
    ${datadir}/weston/backgrounds/wallpaper-attribution.txt \
"
