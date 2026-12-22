# weston's keyboard panel takes the seat's whole keyboard away from whichever
# client has the focus, so the lite client's game keys never arrive while the
# panel's input-method context is live: the panel answers grab_keyboard and the
# compositor ends the default grab and installs keyboard->input_method_grab
# (compositor/text-backend.c:697, input_method_context_grab_keyboard), whose key
# hook input_method_context_grab_key (:623) answers wl_keyboard.key to
# keyboard->input_method_resource and nothing else - the panel's own wl_keyboard
# resource. Only the default grab answers the focused client at all
# (default_grab_keyboard_key -> weston_keyboard_send_key, libweston/input.c:1050),
# which is why r2.7's round of Nov 8 logged 112 key events on the seat and not
# one of ESC, W, A, S or D among them.
do_install:append() {
    INI="${D}${sysconfdir}/xdg/weston/weston.ini"
    test -f "$INI" || return 0

    # Taking the panel out is not the same as taking its line out:
    # text_backend_configuration (compositor/text-backend.c:1069) reads the
    # [input-method] section's "path" key with wet_get_libexec_path("weston-keyboard")
    # as the default, and an ini with no [input-method] section at all lands on
    # the same default, because weston_config_get_section finds no section and
    # config_section_get_entry (shared/config-parser.c:130) answers no entry.
    # The only value that stops the panel is the empty one: launch_input_method
    # returns on a NULL path at :1001 and on strcmp(path, "") == 0 at :1004. So
    # the key has to be present with an empty value and the section has to exist;
    # commenting meta-st's line would leave the libexec default in force.

    # meta-st's weston.ini ships the key with its value: keep the key, empty the value
    sed -i -e 's,^path=/usr/libexec/weston-keyboard$,path=,' "$INI"
    # the same key kept commented inside the section, so it stays in the section
    sed -i -e '/^\[input-method\]/,/^\[/s,^#path=/usr/libexec/weston-keyboard$,path=,' "$INI"
    # oe-core's weston.ini comments the whole section out: give it one whose path is empty
    grep -q '^\[input-method\]' "$INI" || printf '\n[input-method]\npath=\n' >> "$INI"

    # The built-in desktop-shell panel slides off-screen unless the pointer is
    # over its strip at the edge of the output (weston_%.bbappend carries the
    # compositor patch that reads this key). meta-st's weston.ini already has
    # a [shell] section; oe-core's comments the section out, so add one there.
    if ! grep -q '^panel-autohide=' "$INI"; then
        if grep -q '^\[shell\]$' "$INI"; then
            sed -i -e '/^\[shell\]$/a panel-autohide=true' "$INI"
        else
            printf '\n[shell]\npanel-autohide=true\n' >> "$INI"
        fi
    fi

    # The pointer needs a theme the compositor can open. libwayland-cursor falls
    # back to the name "default" when XCURSOR_THEME is unset and then looks for
    # /usr/share/icons/default/cursors; this image carries the images in Adwaita
    # (the -cursors package), so give that name a directory to resolve to.
    install -d "${D}${datadir}/icons"
    ln -sfn Adwaita "${D}${datadir}/icons/default"

    # The seat's keyboard is Swedish: set the XKB layout in weston.ini where
    # the stock file carries one (us), and add a [keyboard] section if it has
    # none. xkeyboard-config on the image already ships the se layout.
    if grep -q '^keymap_layout=' "$INI"; then
        sed -i -e 's,^keymap_layout=.*,keymap_layout=se,' "$INI"
    elif grep -q '^\[keyboard\]$' "$INI"; then
        sed -i -e '/^\[keyboard\]$/a keymap_layout=se' "$INI"
    else
        printf '\n[keyboard]\nkeymap_layout=se\n' >> "$INI"
    fi

    # The desktop background. The vendor ships its own picture at the same path
    # (ST30739_background-1920x1080.png in /usr/share/weston/backgrounds) and
    # names it in [shell] background-image=, with background-type=scale-crop
    # already beside it; the seat wears this layer's photograph through the same
    # key instead. The key is replaced rather than added, because desktop-shell
    # reads one background-image for the shell and a second line would only
    # leave file order to decide which one wins.
    if grep -q '^background-image=' "$INI"; then
        sed -i -e 's,^background-image=.*$,background-image=/usr/share/weston/backgrounds/watermelon-wine-1920x1080.jpg,' "$INI"
    else
        sed -i -e '/^\[shell\]$/a background-image=/usr/share/weston/backgrounds/watermelon-wine-1920x1080.jpg' "$INI"
    fi
}

# The default-theme symlink is this package's file: without this line do_package
# fails with "installed but not shipped in any package".
FILES:${PN} += "${datadir}/icons/default"

# The picture the ini now names lives in this layer's own package, so the
# dependency has to be real: a rebuild of weston-init alone would otherwise ship
# an ini pointing at a file no package in the image installs.
RDEPENDS:${PN} += "watermelon-wine-wallpaper"
