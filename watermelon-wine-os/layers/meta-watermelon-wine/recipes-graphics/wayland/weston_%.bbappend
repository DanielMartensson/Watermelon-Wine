# Slide the seat's built-in Weston panel off-screen when the pointer is not
# over it. The patch adds an opt-in "panel-autohide" key under [shell] in
# weston.ini; weston-init.bbappend turns it on for the seat.
FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += "file://0001-desktop-shell-slide-panel-away-unless-hovered.patch"
