.. SPDX-License-Identifier: 0BSD

===========================================================
ADR 0046: Permissive Wayland Live GUI and Cloud CI Farm
===========================================================

:Status: Accepted
:Date: 2025-10-11

Context
=======

Curve Linux Phase 7 delivered a self-contained CLI live installer ISO backed by
60 ``core`` packages. Turning Curve Linux into a practical daily-driver and
live graphical distribution while preserving a 100% non-copyleft userland in
``core`` requires:

1. A complete, Cairo-free and GLib-free Wayland graphics and desktop stack
   built exclusively from permissive licenses (MIT, BSD, ISC, 0BSD, Apache-2.0,
   FTL, Libpng, OFL-1.1, HPND).
2. A minimal, ``0BSD`` Wayland desktop compositor tailored for Curve Linux
   that works reliably on both hardware/virgl GLES2 and software ``pixman``
   KMS outputs.
3. Day-to-day CLI networking, privilege escalation, remote access, and terminal
   multiplexing utilities in ``core``.
4. An off-host reproducible binary build pipeline so large C/C++ packages
   (such as Mesa, FreeType, HarfBuzz, wlroots, and Wayland clients) can be
   compiled cleanly in pure Curve ``lovelibc`` + Clang/LLD 23.1.7 chroots
   without overloading local developer workstations.
5. An expanded opt-in ``extra`` recipe catalog covering Flatpak, NVIDIA GPU
   drivers, PipeWire audio, Xwayland, toolkits, browsers, gaming, and 32-bit
   multilib support (ADR 0019).

Decision
========

1. **Cairo-free and GLib-free permissive Wayland stack in ``core``:**

   * **Day-to-day CLI & base libraries:** ``dhcpcd`` (``BSD-2-Clause``, with
     ``/etc/sv/dhcpcd`` runit service), ``opendoas`` (``ISC``), ``sudo``
     (``ISC``), ``mg`` (Public Domain), ``fastfetch`` (``MIT``),
     ``appimage-run`` (``0BSD``), ``pigz`` (``Zlib AND Apache-2.0``),
     ``brotli`` (``MIT``), ``snappy`` (``BSD-3-Clause``), ``zip`` and
     ``unzip`` (``Info-ZIP``), ``libevent`` (``BSD-3-Clause``), ``tmux``
     (``ISC``), ``pcre2`` (``BSD-3-Clause``), ``sqlite`` (``blessing``),
     ``openssh`` (``SSH-OpenSSH`` with ``/etc/sv/sshd``), ``utf8proc``
     (``MIT``), ``tllist`` (``MIT``), ``wayland-protocols`` (``MIT``),
     ``xkeyboard-config`` (``MIT``), ``vulkan-headers`` (``Apache-2.0``),
     ``libpciaccess`` (``MIT``), ``libevdev`` (``MIT``), ``mtdev`` (``MIT``),
     ``pixman`` (``MIT``), ``libpng`` (``Libpng``), and ``dejavu-fonts``
     (``Bitstream-Vera``).
   * **Wayland, seat, DRM, input, fonts, and GLVND:** ``wayland`` (``MIT``),
     ``seatd`` (``MIT``, with ``/etc/sv/seatd`` runit service), ``libdrm``
     (``MIT``), ``libxkbcommon`` (``MIT``), ``libinput`` (``MIT``, linked
     against Curve's ``plugd`` ``libudev``), ``freetype`` (``FTL``),
     ``harfbuzz`` (``MIT``), ``fontconfig`` (``HPND-sell-variant``), ``fcft``
     (``MIT``), ``libglvnd`` (``MIT``), ``vulkan-loader`` (``Apache-2.0``),
     and ``egl-wayland`` (``MIT``).
   * **3D rendering, compositor, and live GUI applications:** ``mesa`` (``MIT``,
     Wayland/GBM/EGL/GLES2 with ``softpipe``, ``llvmpipe``, and ``virgl``
     gallium drivers and ``swrast``/``virtio`` Vulkan drivers), ``wlroots``
     ``0.18`` (``MIT``), ``curvewm`` (``0BSD``), ``foot`` (``MIT`` terminal
     emulator), ``fuzzel`` (``MIT`` layer-shell application launcher built
     with ``nanosvg`` and ``-Dcairo=disabled``), ``grim`` (``MIT``),
     ``slurp`` (``MIT AND 0BSD``, Cairo-free pixman renderer), ``wlr-randr``
     (``MIT``), and ``xdg-utils`` (``MIT``).
   * **Permissive X11 display server and client stack (``yserver``):**
     ``rust`` (``Apache-2.0 AND MIT``, ``x86_64-unknown-linux-musl`` toolchain
     in ``core`` as build dependency), ``yserver`` (``MIT``, Rust X11 display
     server supporting standalone DRM/KMS + Vulkan, ``--headless``, and
     ``--rootless`` Wayland integration via ``-displayfd``), ``xorgproto``,
     ``xcb-proto``, ``libxau``, ``libxdmcp``, ``libxcb``, ``xcb-util``,
     ``xcb-util-wm``, ``xcb-util-keysyms``, ``xtrans``, ``libx11``,
     ``libxext``, ``libxrender``, ``libxft``, ``libxshmfence``, ``st`` (``MIT``
     X11 terminal), and ``dmenu`` (``MIT`` X11 launcher).

2. **``curvewm`` (``0BSD`` Wayland compositor, X11 WM, and session helpers):**

   * Maintain ``curvewm`` in public repository
     ``https://github.com/curvelinux/curvewm`` under ``0BSD`` (with the
     MIT ``wlr-layer-shell-unstable-v1.xml`` protocol specification).
   * Ship ``curvewm`` (Wayland compositor built on ``wlroots-0.18``,
     ``xdg-shell``, ``xdg-decoration-v1``, ``wlr-layer-shell-v1``,
     ``wlr-screencopy-v1``, ``xdg-output-v1``, ``wlr-output-management-v1``,
     ``pixman``, ``fcft``, and ``libxkbcommon``, with automatic ``pixman``
     renderer fallback and optional ``--yserver`` rootless X11-on-Wayland
     launch), ``curvewm-x11`` (companion XCB/X11 window manager for
     ``yserver``), and POSIX shell session launchers ``startcurve`` and
     ``starty``.
   * Provide a Curve Linux desktop background, a 28 px top status bar
     (distribution badge, focused window title, keybinding hints, and UTC
     clock), window borders and ``fcft`` titlebars, interactive move/resize,
     window cycling, maximize toggle, and ``-s <startup-cmd>``.

3. **Bootable Live GUI ISO (``curve-linux-livegui-x86_64.iso``):**

   * Assemble a hybrid BIOS/UEFI Limine ISO containing the complete shipped
     runtime ``core`` package set (base + KestrelFS + networking + Wayland
     desktop + ``yserver`` / ``curvewm-x11`` / ``st`` / ``dmenu``) and a
     signed on-ISO ``[core-iso]`` repository at ``/media/iso/repo/x86_64/`` so
     ``curvestrap`` can perform offline or online CLI and desktop
     installations.
   * Enable ``runit`` services ``mdevd``, ``klogd``, ``syslogd``, ``dhcpcd``,
     ``seatd``, ``getty-ttyS0`` (headless serial access and automated
     verification), and an auto-started ``livegui`` Wayland session launching
     ``curvewm -s "foot /etc/curve-welcome.sh"`` (with ``startcurve`` and
     ``starty`` documented on login and in the welcome banner).
   * Continue shipping the refreshed CLI installer ISO
     (``curve-linux-x86_64.iso``) alongside ``curve-linux-livegui-x86_64.iso``
     in ``curvelinux/curve-bin``.

4. **GitHub Actions cloud binary build farm (``curvelinux/curve-ci``):**

   * Maintain a ``0BSD`` GitHub Actions workflow repository
     (``https://github.com/curvelinux/curve-ci``) that bootstraps a pure
     Curve ``lovelibc`` + Clang/LLD 23.1.7 chroot from ``curve-bin`` on
     cloud runners, executes two independent reproducible ``repoc-build``
     passes per package, verifies ``repoc-compare`` (``equal``),
     ``repoc-lint --repo core``, and ``llvm-readelf -d`` ELF dependency
     purity, and exports verified ``.pkg.tar.zst`` artifacts.

5. **Expanded opt-in ``extra`` catalog:**

   * Expand ``curvelinux/extra`` (``extra-hf``) to 207 validated
     ``repoc`` recipes covering NVIDIA (``nvidia-open``, ``nvidia-utils``,
     ``nvidia-modprobe``, ``nvidia-settings``), Flatpak and portals, Polkit
     (with ``duktape``), AppImage FUSE (``fuse2``/``libappimage``), MTP, AFC,
     Samba/SMB, CUPS printing, archive/compression tools (``7zip``,
     ``p7zip``, ``unrar``, ``rpm-tools``, ``squashfs-tools``, ``cpio``,
     ``xarchiver``), PipeWire audio, Xwayland and GTK/Qt toolkits, browsers
     (``firefox``, ``firefox-bin``) and desktop apps, security and networking
     tools, gaming, and 32-bit ``lib32-*`` multilib recipes.

Consequences
============

* Curve Linux boots directly into a graphical Wayland desktop with working
  networking, terminal, launcher, and KestrelFS support using zero copyleft
  userland packages and zero Cairo/GLib dependencies in ``core``.
* Heavy ``core`` package builds are reproducible and offloaded from local
  workstations to ``curvelinux/curve-ci`` while preserving the same
  two-pass byte-identity and license-policy gates (ADR 0034).
* Both BIOS and UEFI QEMU/KVM ``virtio-gpu-pci`` graphical framebuffer boots
  can be verified automatically via serial console and QMP ``screendump``
  inspection.
