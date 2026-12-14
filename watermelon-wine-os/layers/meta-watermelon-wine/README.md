# meta-watermelon-wine

The OS half of this repository: the BSP of the seat named **watermelon-wine**
(STM32MP257F, `watermelon-wine-1a`, `mx` variant) on **OpenSTLinux 6.18**, whose
Yocto is `wrynose` - openembedded-core in this tree describes itself as `yocto-6.0.4`,
and `conf/layer.conf` carries `LAYERSERIES_COMPAT_watermelon-wine = "wrynose"`.
Applications live in `meta-embedded-apps`, games and their engines in
`meta-good-old-games`; anything that decides what the seat *is* - device tree,
network, users, what goes into the root filesystem - lives here.

## The seat, as measured

| Fact | Value |
| --- | --- |
| hostname | `watermelon-wine`, MAC `<a MAC this layer mints per bench>` (a locally administered address, so DHCP mints the peer id) |
| address | DHCP only, no static lease: from the LAN's gateway `192.168.1.x` the board answers as `192.168.1.x`, and that number is a lease, not a setting |
| ssh | dropbear is the daemon, `~/.ssh/authorized_keys` on the board's own user; measured 8 ms to a fresh `sshd` handshake once Ethernet is right |
| Weston session | user `weston`, uid/gid 1000, `XDG_RUNTIME_DIR=/home/weston`, and the Wayland socket in that directory is named **`wayland-1`**, so an ssh shell that keeps the default `wayland-0` gets `Couldn't initialize SDL: wayland not available` |
| root filesystem | 4.2 GB partition, 1.9 GB used, 2.2 GB free; the game data lives on `/gamedata`, an 8 GB partition of its own |

Launching anything graphical from ssh is therefore `su -s /bin/sh weston` with
`XDG_RUNTIME_DIR=/home/weston` and `WAYLAND_DISPLAY=wayland-1`, or the same
environment as root, which is what every probe script of these layers does.

## What this layer fixes, and where the proof is

| Area | Fix | Proof |
| --- | --- | --- |
| Ethernet dead on the seat | the PHY clock is split in the device tree: `eth-ck` keeps `st,ext-phyclk` at 25 MHz and the ETHCR retime moves to its own node `st,eth-clk125-sel`, which the parent commit `408544c2` carries | 500 Mbps upload and download measured over the LAN, 8 ms to sshd, 30 ms to the panel; `ethclr.ko` is the diagnostic tool that found it, not the fix |
| text missing from skins, garbled archive names, UT99 refusing to start | glibc ships its conversion tables as one package per alias in OE, and this image carried only ISO8859-1: `glibc-gconv-utf-16`, `-utf-32`, `-ibm437` (CP437 is an alias of IBM437 in gconv-modules) and `-cp1252` go into `CORE_IMAGE_EXTRA_INSTALL` | Kodi's panel skin draws its text, and the Unreal pair gets past `Could not initialize iconv. ... UT cannot start without them`, whose probe names `WINDOWS-1252` on both sides |
| pointer invisible over the panel | `adwaita-icon-theme-cursors` in the image: XBM/XPM-only builds leave no cursor file at all | Qt/Wayland apps on the seat show the arrow, measured through Weston's own log |
| the free Quake data the fteqw launcher points at by default | `librequake` in the image: the launcher's default tree is `/usr/share/librequake`, and the seat's `dpkg -i` cannot open that package at all (no `ar` on the board, and `dpkg-deb` stops on its 241 MiB data member with `lzma error: compressed data is corrupt`, although the same bytes unpack with `tar` on the build host) | `/usr/bin/fteqw` runs LibreQuake on the seat: `GL_RENDERER: Vivante GCNANOULTRA31_VIP2`, `------- LibreQuake Initialized -------`, 37.4 % of a core, 82 MB |
| Kodi must not decode what the panel can decode in hardware | a rootfs post-process writes `/home/weston/.kodi/userdata/playercorefactory.xml` (1383 B, uid/gid 1000) naming `kodi-gst-player` for local films by extension and for http(s) streams, leaving `plugin://` and `pvr://` to Kodi | both hand-offs measured: a file on disk and the SVT 1 HLS master, `/dev/video0` held, 24.5 % and 31.9 % of a core against 77 % in Kodi's FFmpeg path. It is a post-process rather than a package because no package may own a directory in the home of a user it does not create |

Device-tree edits follow one rule: hand-written DT goes only inside the
`/* USER CODE BEGIN ... */ ... /* USER CODE END ... */` markers of the generated
`.dts`, so regenerating it from the tool does not silently drop the fix.

## Build, flash, and the raw that goes on the card

```
cd watermelon-wine-os
source layers/openembedded-core/oe-init-build-env build-wrynose-openstlinuxweston-stm32mp25-mx
bitbake -k st-image-weston

# then, from tmp/deploy/images/stm32mp25-watermelon-wine-1a:
rm -rf FlashLayout_sdcard_stm32mp257f-watermelon-wine-1a-mx-extensible.raw
./scripts/create_sdcard_from_flashlayout.sh \
    flashlayout_st-image-weston/extensible/FlashLayout_sdcard_stm32mp257f-watermelon-wine-1a-mx-extensible.tsv
```

`extensible` is the layout the seat is partitioned for: the two `fip-a`/`fip-b`
partitions and the `/gamedata` ext4 stay as they are, so the game data survives
a re-flash. The raw it writes is 11,258,560,512 bytes; after writing it,
`sha256sum` it and compare with the copy that leaves for the operator's
desk, because an interrupted copy of a file that size looks complete.

## Commits

One commit per concern, in the repository that owns the file: this layer and
the OS-level image recipes are in the parent repository, while `meta-embedded-apps`
and `meta-good-old-games` are their own repositories and take their own
commits - the parent then carries their gitlinks. Secrets (a YouTube API key,
an IPTV list) stay on the seat and in neither repository. The assistant
commits, the operator pushes.
