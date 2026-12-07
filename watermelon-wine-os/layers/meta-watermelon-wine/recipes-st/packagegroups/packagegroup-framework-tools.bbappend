# ST's wrynose packagegroup adds netdata to the UI tools when the gplv3 distro
# feature is enabled:
#
#   ${@bb.utils.contains('DISTRO_FEATURES', 'gplv3', 'netdata', '', d)}
#
# The console does not carry a monitoring daemon: netdata.service costs 20 MB
# RSS and its python plugin rereads /proc every few seconds, CPU the compositor
# needs for the 60 FPS stream. st-image-weston.bbappend therefore excludes
# netdata from the packed rootfs, and PACKAGE_EXCLUDE pins it to priority -1 in
# apt's preferences. The packagegroup's hard RDEPENDS then makes do_rootfs fail
# with "packagegroup-framework-tools-ui : Depends: netdata but it is not
# installable". Drop the dependency here, where the image decides what it
# ships, instead of letting the packagegroup pull the daemon back in.
RDEPENDS:packagegroup-framework-tools-ui:remove = " netdata "
