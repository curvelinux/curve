.. SPDX-License-Identifier: 0BSD

============================================================
libudev replacement candidate: libudev-zero with mdevd
============================================================

:Status: Research result. No decision has been taken; see `Options that
         need a decision`_.
:Question: Can libudev-zero serve as the libudev provider in ``core``,
           together with mdevd (ADR 0017)? The systemd libudev is
           LGPL-2.1-or-later and eudev is GPL, so neither is permitted.
:Not evaluated: Any other libudev-compatible library, and smdev.

Summary
=======

.. list-table::
   :header-rows: 1
   :widths: 22 78

   * - Topic
     - Result
   * - License verdict
     - **PASS.** Every file in the 1.0.5 source tree is ISC (``LICENSE``
       plus an SPDX header in every source, header, build and
       ``contrib/`` file). No copyleft text anywhere. The only runtime
       data file it can read, ``usb.ids`` from hwdata, is not part of the
       package and needs its own check before Curve ships it (see
       `License`_).
   * - Maintenance
     - One principal author (209 of 234 commits). No open issues, five
       open pull requests. Releases were sparse: 1.0.4 and 1.0.5 came
       out close together after a gap of about three years since 1.0.3. Packaged
       by Alpine, KISS, Nix, OpenWrt, Gentoo (GURU overlay), Liguros and
       others.
   * - API coverage
     - 75 of the 92 functions exported by the reference systemd libudev
       (262.2) are exported, plus one extension. All 34 distinct
       ``udev_*`` functions imported by the built libinput 1.32.0 and
       wlroots 0.20.2 are present. libdrm 2.4.134 and libevdev 1.14.0
       import none. A source-level scan of Mesa, the X server, PipeWire,
       SDL and Chromium found no function they call that is missing.
       15 exported functions are stubs that do nothing.
   * - Runtime
     - Device enumeration, ``udev_device_*`` getters, parent lookup and
       monitor receive work in the container against the host's real
       sysfs. Enumeration only returns devices that have a device number
       (271 devices against 1170 for systemd). Rules-derived properties
       (``ID_VENDOR_ID``, ``ID_SERIAL``, ``ID_SEAT``, tags, device
       links) are absent. ``ID_INPUT*`` flags are computed from evdev
       capability bits and matched systemd's result on 16 of 18 event
       devices.
   * - Hotplug with mdevd
     - Works. ``mdevd -O 4`` rebroadcasts handled uevents to netlink
       group 4, which is where libudev-zero listens. Tested end to end
       with real kernel uevents inside a container network namespace.
       Without it, libudev-zero monitors see nothing. The runit service,
       ``mdevd-coldplug`` and boot ordering are untested.
   * - Software that degrades
     - Works with limits: libinput, wlroots, Xorg input hotplug, SDL
       joysticks. Fails or loses devices: PipeWire audio cards (needs
       ``SOUND_INITIALIZED``), PulseAudio, udisks2, NetworkManager, lvm2
       (``udev_queue``), dosfstools-class tools (``add_match_parent``).
   * - Overall
     - Technically viable for a minimal desktop and embedded profile
       with documented gaps. The licence is clean. Four options for
       the gaps are listed at the end.

Method and scope
================

Revisions examined:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Item
     - Revision
   * - libudev-zero
     - ``https://github.com/illiliti/libudev-zero``, tag ``1.0.5``,
       commit ``7a6eee2db11f2eb0f7fd065ae9597fcd270e6734`` (the tag is
       lightweight and unsigned). The default branch is two commits
       ahead; they change only ``README.md`` and add ``.editorconfig``.
   * - libinput
     - tag ``1.32.0``, commit ``5cf833b572f5a33663888da321dce0ba1abd82a2``
       (signed tag; the signing key was not available, so the signature
       was not verified)
   * - libdrm
     - tag ``libdrm-2.4.134`` from ``gitlab.freedesktop.org/mesa/drm``
   * - libevdev
     - tag ``libevdev-1.14.0``
   * - wlroots
     - tag ``0.20.2``, including the ``tinywl`` and ``examples`` programs
   * - mdevd and skalibs
     - ``v0.1.8.2`` and ``v2.16.0.0`` from ``github.com/skarnet``
   * - Mesa, X server, PipeWire, SDL
     - Shallow clones of the default branch, used only for static
       ``grep`` of the libudev calls they make. Not built. Commits
       ``f58a3ce8e6755d7284857add3cd1d57e6206438f``,
       ``a85e1eca0c9f1b08e460f6eb86eeff65ba55797d``,
       ``735de3991a04ef66e70182fae69e0a487fad1b1d`` and
       ``31a04a734f2e8e6f02cb691c70b70a5fa9cbe972``.
   * - Chromium
     - ``device/udev_linux/udev1_loader.cc`` from the main branch, read
       only for its list of libudev calls.
   * - Reference libudev
     - Arch Linux ``systemd-libs`` 262.2-1 and its ``udevadm``, used as a
       black box. No systemd or eudev source code was read.

Environment:

* All builds and runs happened in rootless Podman containers with
  ``--cpus=8 --memory=12g --memory-swap=12g``, ``nice -n 19`` and at most
  eight parallel jobs. No privileged container was used. No built binary
  was run on the host.
* Build container: ``docker.io/library/archlinux:latest`` updated to
  current packages, with GCC 16.2, meson 1.12.1 and ninja. The LFS-based
  ``localhost/curve/base:phase0`` image (GCC 15.2.0, meson, ninja,
  pkg-config) was used to check that libudev-zero builds on Curve's
  toolchain.
* The consumers were built against libudev-zero installed in a separate
  prefix and linked with that prefix first. ``ldd`` confirmed that
  ``libudev.so.1`` resolves to libudev-zero in every consumer.
* The container sees the host's real sysfs, mounted read-only, so
  enumeration ran against real hardware descriptions (18 input event
  devices, a DRM card, USB devices). It has no ``/dev/input``, no
  ``/dev/dri`` and no ``/run/udev``.
* The hotplug test used a second container with ``--cap-add=NET_ADMIN``
  and its own network namespace, in which ``ip link add`` generates real
  kernel uevents.

License
=======

Checked against the source tree at tag ``1.0.5``, not the index entry.

.. list-table::
   :header-rows: 1
   :widths: 30 25 45

   * - Files
     - License found
     - Evidence
   * - ``LICENSE``
     - ISC
     - Standard ISC text with the author's copyright line.
   * - ``udev.c``, ``udev_device.c``, ``udev_enumerate.c``,
       ``udev_list.c``, ``udev_monitor.c``, ``udev.h``, ``udev_list.h``
     - ISC
     - Each starts with ``SPDX-License-Identifier: ISC`` and the full
       ISC notice.
   * - ``contrib/helper.c``
     - ISC
     - Same header. Not built by the default build.
   * - ``contrib/mdev.conf``
     - No header
     - Example configuration comments, no code of another project.
   * - ``Makefile``, ``meson.build``, ``meson_options.txt``,
       ``libudev.sym``, ``libudev.pc.in``
     - ISC
     - ``SPDX-License-Identifier: ISC`` on line 1. ``meson.build``
       declares ``license: 'ISC'``.
   * - ``README.md``
     - No header
     - Documentation. Contains a link to an outside gist and a patch
       link; nothing is copied into the build.
   * - ``.github/workflows/*``
     - No header
     - CI files for CodeQL. Not part of the build or the package.

A search of the whole tree for ``GPL``, ``LGPL``, ``copying`` and
``license`` found no other license. The build links only the C library
(``readelf -d`` shows ``libc.so.6`` as the only ``NEEDED`` entry).

Conditions and notes:

* ``usb.ids``. ``udev_hwdb_get_properties_list_entry`` reads
  ``<prefix>/share/hwdata/usb.ids`` at run time if the file exists. The
  file is not part of libudev-zero and is not required. If Curve ships
  hwdata, its license must be verified first; that was not done here.
  Setting ``-Dusb-ids-path`` to a non-existent path makes the lookup
  return nothing.
* The ``.github`` directory should be left out of the packaged source.
* Verdict: **PASS**. The conditions above concern files outside the
  package; the package itself needs no change.

Maintenance
===========

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Topic
     - Finding
   * - Authorship
     - 209 of 234 commits are by the original author. Seventeen other
       contributors share the remaining 25.
   * - Releases
     - ``1.0.0``, ``1.0.1``, ``1.0.2`` and ``1.0.3`` over about two
       years, then ``1.0.4`` and ``1.0.5`` about three years later. ``1.0.5`` added optional symbol versioning
       (``libudev.sym``, pull request 82). Nine commits separate
       ``1.0.3`` from ``1.0.5``.
   * - Activity
     - The commits after ``1.0.5`` rewrite the README and add an
       ``.editorconfig``. The repository is not archived.
   * - Open items
     - No open issues. Five open pull requests: 85 (integrate the helper
       into meson), 84 (NULL checks in ``udev_list.c``), 71 (scan
       ``/sys/class`` rather than ``/sys/dev``), 70 (RFC for a rules
       helper interface), 69 (add ``SOUND_INITIALIZED`` and a PipeWire
       fix). Pull requests 69 to 71 address gaps found in this document
       and have been open for a long time.
   * - Closed issues of note
     - 77 (undefined reference to ``udev_device_get_tags_list_entry``;
       the symbol is exported now), 73 and 63 (PipeWire), 72
       (NetworkManager workaround), 68 (CUPS), 60 (libgudev), 53
       (installing over eudev breaks libnm).
   * - Packaging (Repology)
     - Alpine (edge has 1.0.5, stable branches 1.0.3 to 1.0.4), KISS,
       Nix, OpenWrt, Gentoo GURU overlay, Liguros, Stalix, Tincan,
       Glaucus. Repology lists no entry for Debian, Fedora, Arch or Void.
   * - Upstream statement
     - The README lists "What doesn't work": dosfstools
       (``udev_enumerate_add_match_parent``), PulseAudio, udisks2,
       android-tools, ldm, lvm2 (``udev_queue``), PipeWire (needs
       udev properties); NetworkManager, libgudev and cups are marked
       "needs investigation".
   * - Build
     - Meson (``>=0.60``) or a POSIX ``Makefile``. Builds on Curve's
       phase 0 toolchain (GCC 15.2.0) with zero warnings. GCC 16.2 emits
       ``-Wformat-truncation`` warnings in ``udev_device.c`` only.
       The ``Makefile`` build has no version script and exports four
       internal helpers (``udev_list_entry_add``, ``_free``,
       ``_free_all`` and ``_init``); the meson build applies
       ``libudev.sym`` and does not.

API coverage
============

Exports
-------

The meson build with symbol versioning exports 76 functions under the
version nodes ``LIBUDEV_183``, ``_189``, ``_196``, ``_199``, ``_247`` and
a ``LIBUDEV_ZERO`` node. 75 of them match the reference library;
``udev_device_new_from_uevent`` is a libudev-zero extension used by its
monitor code. The ``nm -D`` output and ``libudev.sym`` agree. The
``Makefile`` build exports the same functions, unversioned.

Reference functions that libudev-zero does not export (17):

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Function group
     - Note
   * - ``udev_queue_new``, ``_ref``, ``_unref``, ``_get_udev``,
       ``_get_udev_is_active``, ``_get_udev_seqnum``,
       ``_get_kernel_seqnum``, ``_get_queue_is_empty``,
       ``_get_queued_list_entry``, ``_get_seqnum_is_finished``,
       ``_get_seqnum_sequence_is_finished``, ``_get_fd``, ``_flush``
     - The deprecated queue API (13 functions, nodes ``LIBUDEV_183`` and
       ``LIBUDEV_215``). Fails to link or load for consumers such as lvm2.
   * - ``udev_get_userdata``, ``udev_set_userdata``
     - Not used by any consumer examined.
   * - ``udev_util_encode_string``
     - Not used by any consumer examined.
   * - ``udev_device_has_current_tag``
     - Not used by any consumer examined.

The version node ``LIBUDEV_215`` is also missing. A binary built against
the systemd library that refers to ``udev_queue_*@LIBUDEV_215`` fails to
load. Binaries referring only to nodes up to ``LIBUDEV_247`` load
correctly.

Exported functions that are stubs
---------------------------------

These are marked ``XXX NOT IMPLEMENTED`` in the source and do nothing or
return a constant.

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Function
     - Behaviour
   * - ``udev_device_get_is_initialized``
     - Always returns 1. This is what lets libinput accept devices (see
       `Runtime behaviour`_).
   * - ``udev_device_has_tag``
     - Always returns 0.
   * - ``udev_device_get_tags_list_entry``,
       ``udev_device_get_current_tags_list_entry``
     - Always return ``NULL``.
   * - ``udev_device_get_devlinks_list_entry``
     - Always returns ``NULL``.
   * - ``udev_device_new_from_device_id``,
       ``udev_device_new_from_environment``
     - Return ``NULL``.
   * - ``udev_enumerate_scan_subsystems``, ``udev_enumerate_add_syspath``
     - Do nothing, return 0.
   * - ``udev_enumerate_add_match_parent``,
       ``udev_enumerate_add_match_tag``,
       ``udev_enumerate_add_match_is_initialized``
     - Return 0 and add no filter, so the result is over-inclusive.
   * - ``udev_monitor_filter_update``, ``udev_monitor_filter_remove``,
       ``udev_monitor_filter_add_match_tag``
     - Return 0 and do nothing.
   * - ``udev_hwdb_get_properties_list_entry``
     - Implemented only for ``usb:vXXXXpYYYY`` modalias strings, looking up
       ``ID_VENDOR_FROM_DATABASE`` and ``ID_MODEL_FROM_DATABASE`` in
       ``usb.ids``. Not a hardware database.

Functions imported by real consumers
------------------------------------

Method: ``nm -D --undefined-only`` on every built executable and shared
library, filtered for ``udev_``, then compared with the exports above.

.. list-table::
   :header-rows: 1
   :widths: 25 15 60

   * - Consumer (built)
     - Imports
     - Result
   * - libinput 1.32.0 (``libinput.so.10``)
     - 28
     - All exported. Includes ``udev_monitor_*``, ``udev_enumerate_*``,
       ``udev_device_get_is_initialized`` (stub, returns 1).
   * - libinput tools and helpers
     - 5 to 16
     - All exported. ``libinput-record`` additionally uses
       ``udev_device_get_properties_list_entry``.
   * - wlroots 0.20.2 (``libwlroots-0.20.so``)
     - 26
     - All exported. ``tinywl`` and the ten example programs import none
       directly (checked with ``nm -D``).
   * - libdrm 2.4.134 (five libraries)
     - 0
     - Does not use libudev. Its ``udev`` meson option only switches
       between device-node creation and waiting for udev.
   * - libevdev 1.14.0
     - 0
     - Does not use libudev.
   * - Union of all of the above
     - 34
     - **No import is missing from libudev-zero.**

Source-level scan of consumers that were not built:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Consumer
     - Result
   * - Mesa
     - Uses only the monitor functions and ``udev_device_get_property_value``
       (``HOTPLUG``) in the Vulkan display WSI. All exported.
   * - X server (``config/udev.c``)
     - All exported. Calls ``udev_enumerate_add_match_tag`` and
       ``udev_monitor_filter_add_match_tag`` only when the server is not
       on ``seat0``; those are stubs, so a multi-seat setup would see all
       devices.
   * - PipeWire
     - All exported. The ALSA monitor requires the property
       ``SOUND_INITIALIZED`` (see `Gaps`_).
   * - SDL
     - All exported. ``udev_hwdb_*`` is loaded as optional.
   * - Chromium
     - Every function named in ``udev1_loader.cc`` is exported (31
       functions). Not built or run.

Runtime behaviour
=================

Three small C programs (enumeration with property dump, device-number
lookup, and a monitor) were written for this evaluation from the public
libudev man pages and compiled in the container. The same binaries were
run against libudev-zero and against the systemd library by changing the
library search path.

Enumeration
-----------

.. list-table::
   :header-rows: 1
   :widths: 30 20 20 30

   * - Subsystem filter
     - libudev-zero
     - systemd libudev
     - Cause
   * - none (all)
     - 271
     - 1170
     - libudev-zero scans only ``/sys/dev/block`` and ``/sys/dev/char``.
   * - ``input``
     - 20
     - 38
     - The 18 ``inputN`` parent devices have no device number and are
       skipped; ``eventN``, ``mice`` and ``mouse0`` are listed.
   * - ``drm``
     - 2
     - 6
     - DRM connectors (``card1-DP-1`` and so on) are skipped; ``card1``
       and ``renderD128`` are listed.
   * - ``usb``
     - 11
     - 33
     - USB interfaces are skipped.
   * - ``sound``
     - 18
     - 22
     - Cards without a device number are skipped.
   * - ``block``, ``hidraw``, ``misc``
     - 8, 6, 22
     - 8, 6, 22
     - Identical.

Devices without a device number are also invisible to enumeration:
network interfaces, ``power_supply``, ``backlight``, ``leds``,
``thermal``, ``hwmon``, ``pci`` and ``scsi``. Direct lookup by syspath
(``udev_device_new_from_syspath``) and by subsystem and name still works
for them. Pull request 71 upstream would add ``/sys/class`` scanning.

Properties and input classification
-----------------------------------

libudev-zero builds properties from the kernel ``uevent`` file plus a
built-in classifier that reads the evdev ``EV``, ``KEY``, ``ABS`` and
``REL`` bitmasks and sets ``ID_INPUT`` and the ``ID_INPUT_*`` flags. It
also sets ``ID_PATH`` for DRM devices and the non-standard properties
``SYSPATH``, ``SYSNAME`` and ``SYSNUM``, and always lists a ``DRIVER``
property whose value is ``NULL`` when there is no driver.

For the 18 real event devices in the container, the ``ID_INPUT*`` flags
computed by libudev-zero were compared with those that ``udevadm test``
(rules run by systemd) assigns:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Result
     - Devices
   * - Identical (16)
     - Power buttons (``ID_INPUT_KEY``), HDA jack and HDMI switches
       (``ID_INPUT_SWITCH``), PC speaker, two keyboards
       (``ID_INPUT_KEYBOARD``), a mouse (``ID_INPUT_MOUSE``) and a
       receiver interface with only ``ID_INPUT``.
   * - Differs (2)
     - ``event3`` and ``event6``: auxiliary key interfaces of a keyboard
       and of a wireless receiver. systemd sets only ``ID_INPUT_KEY``;
       libudev-zero also sets ``ID_INPUT_KEYBOARD``.

Properties present in the systemd result for ``event6`` and absent in
libudev-zero: ``ID_BUS``, ``ID_VENDOR``, ``ID_VENDOR_ID``, ``ID_VENDOR_ENC``,
``ID_MODEL``, ``ID_MODEL_ID``, ``ID_MODEL_ENC``, ``ID_REVISION``,
``ID_SERIAL``, ``ID_SERIAL_SHORT``, ``ID_TYPE``, ``ID_USB_*``,
``ID_PATH`` and ``ID_PATH_TAG`` (libudev-zero sets ``ID_PATH`` only for
DRM), ``ID_INTEGRATION``, ``ID_SEAT``, ``TAGS``, ``CURRENT_TAGS``,
``DEVLINKS``, ``USEC_INITIALIZED``, ``UDEV_DATABASE_VERSION``.

Consumers
---------

* ``libinput list-devices`` and ``libinput debug-events`` (libinput
  1.32.0 linked against libudev-zero) enumerated the 18 event nodes and
  tried to open each ``/dev/input/eventN``. They failed with "No such
  file or directory" because the container has no ``/dev/input``. The
  device discovery path therefore works; opening devices, reading events
  and the seat/session path could not be tested.
* With the systemd library and no ``udevd`` database in the container,
  the same libinput binary tried none of the devices, because
  ``udev_device_get_is_initialized`` returns 0 and libinput skips
  uninitialized devices. This confirms that the hard-wired return value of
  1 in libudev-zero is what makes libinput work without a udev
  database.
* ``udev_device_new_from_devnum`` resolved character device ``13:70``
  to its ``event6`` sysfs path and block device ``259:0`` to the NVMe
  namespace; ``udev_device_get_parent_with_subsystem_devtype`` found the
  USB parent of ``event6`` and its ``idVendor`` sysattr.
* ``tinywl`` and the wlroots examples were built and linked but not run.
  They need a DRM device and a seat, which the unprivileged container
  cannot provide.

Not tested: opening real input and DRM nodes, a real compositor session,
Xorg, Mesa, PipeWire, SDL, Chromium (static scan only), musl libc (only
glibc was used), and any hardware hotplug on a real machine.

Hotplug with mdevd
==================

How events reach consumers
--------------------------

* libudev-zero cannot listen to the kernel's own netlink group safely,
  because a consumer could see an event before the device node and its
  permissions exist (the README gives this as the reason). Its monitor
  (``udev_monitor_new_from_netlink`` with the name ``"udev"``) binds to
  netlink group ``0x4`` of ``NETLINK_KOBJECT_UEVENT``, and drops
  messages that arrive on group 0 or from a user-space sender on
  group 1. The name ``"kernel"`` binds to group 1 and receives raw kernel
  events.
* Something must therefore rebroadcast uevents to group 4 after the
  device has been handled. mdevd's ``-O`` option does this: after it has
  created or removed the node and run its commands, it sends a copy of
  the uevent to the groups in the mask given to ``-O``.
* The alternative is libudev-zero's ``contrib/helper.c``, which mdev
  style managers run as a ``*`` command; the helper builds a uevent from
  the environment and sends it to group 4. The upstream
  ``contrib/mdev.conf`` says this is unnecessary with ``mdevd -O 4`` and
  gives these lines for use with the helper:

  ::

     SUBSYSTEM=drm;.*   root:video 660 */path/to/helper
     SUBSYSTEM=input;.* root:input 660 */path/to/helper

Configuration Curve would use
-----------------------------

The following has been checked only as far as the ``mdevd`` command line
(see `Test results`_). The runit layout is a design, not a tested
service.

::

   # /etc/sv/mdevd/run
   #!/bin/sh
   exec 2>&1
   exec mdevd -v 2 -O 4 -f /etc/mdev.conf

::

   # /etc/mdev.conf (excerpt; mdev format, not udev rules)
   input/.*      root:input 660
   dri/.*        root:video 660

Coldplug (replaying events for devices present at boot) has two options
that need a choice:

* ``mdevd -C -O 4 ...``: mdevd starts ``mdevd-coldplug`` itself once it
  is listening. This repeats the coldplug whenever the service restarts,
  and consumers cannot wait for it to finish.
* A one-shot step that runs ``mdevd-coldplug -O 4`` after mdevd is up.
  With ``-O``, ``mdevd-coldplug`` does not exit until the last event it
  triggered has been rebroadcast, so later services can be ordered after
  it. It hangs forever if mdevd is not running with a compatible ``-O``.
  runit has no readiness notification, so this needs a wait in stage 2.

Device permissions come only from ``mdev.conf``. There is no logind
``uaccess`` mechanism, so a seat manager such as seatd (MIT) is the way
for a compositor to open input and DRM nodes.

Test results
------------

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Test
     - Result
   * - A. ``contrib/helper`` run with a synthetic environment, monitor on
       the ``udev`` group
     - Passed. The monitor received the event with ``ACTION``,
       ``SUBSYSTEM``, ``DEVNAME``, ``MAJOR``, ``MINOR``, ``SEQNUM`` and the
       derived ``ID_INPUT`` flags.
   * - B. Synthetic events into ``mdevd``
     - Not possible. mdevd discards any netlink message sent from a user
       process (a hard-coded check on the sender's port id), even when
       ``-I`` moves its intake group. mdevd can only be fed by the kernel.
   * - D. ``mdevd -v 2 -O 4`` running; ``ip link add dummy0 type dummy``
       and ``ip link del dummy0`` in the container's own network
       namespace, which produces real kernel ``add`` and ``remove``
       uevents; libudev-zero monitor on the ``udev`` group
     - Passed. The monitor received both events with ``SUBSYSTEM=net``,
       ``INTERFACE``, ``IFINDEX``, ``SEQNUM`` and the same properties as the
       kernel message. A second monitor on the ``kernel`` group also
       received them directly.
   * - E. Same, with mdevd not running
     - The ``udev`` group monitor received nothing. mdevd (or the
       helper) is required.
   * - ``mdevd-coldplug``
     - Not tested. It writes to ``uevent`` files in sysfs, which is
       read-only in the container.
   * - runit service, boot ordering, device-node creation and permissions
       by ``mdev.conf``
     - Not tested. Node creation needs ``CAP_MKNOD`` in the initial user
       namespace.

mdevd and skalibs built with ``./configure`` and ``make`` without
changes; both are ISC (``COPYING`` checked), as already recorded in
``audit/license-verification.rst``.

Gaps
====

.. list-table::
   :header-rows: 1
   :widths: 22 28 50

   * - Gap
     - What is missing
     - Effect
   * - hwdb
     - No ``hwdb.bin``. Only USB vendor and model names from
       ``usb.ids``.
     - ``pciutils`` and ``usbutils`` show no names. libinput's
       ``MOUSE_DPI`` and similar hwdb properties are absent, so mice use
       libinput's default resolution of 1000 DPI. Key remapping and
       sensor-orientation hwdb entries do not apply. libinput's own
       ``quirks`` files (not hwdb) still work.
   * - Rules-derived properties
     - ``ID_VENDOR_ID``, ``ID_MODEL_ID``, ``ID_SERIAL``,
       ``ID_BUS``, ``ID_INTEGRATION``, ``SOUND_INITIALIZED``,
       ``LIBINPUT_DEVICE_GROUP`` and all other values set by rules.
     - libinput groups every device alone (no ``LIBINPUT_DEVICE_GROUP``),
       so a tablet's pad and stylus nodes are not tied together.
       ``ID_INTEGRATION`` unset means internal, so external touchpads and
       pointing sticks are treated as internal. PipeWire ignores every
       ALSA card. SDL's udev path leaves vendor, product and version unset
       (other code paths, not examined, may fill them). Xorg's input hotplug works, but device names and
       vendors come from kernel data only.
   * - Tags and seats
     - No ``TAGS``, ``CURRENT_TAGS``, ``ID_SEAT``; tag functions are
       stubs.
     - Single-seat setups work: libinput, wlroots and the X server
       default to ``seat0``. Multi-seat does not work. ``uaccess`` and
       ``seat`` tags do not exist.
   * - Device links
     - ``udev_device_get_devlinks_list_entry`` returns ``NULL``; no
       ``/dev/input/by-id`` or ``/dev/disk/by-*`` links.
     - Software that looks for ``by-id``, ``by-path`` or ``by-uuid``
       names finds none unless mdev.conf creates them.
   * - Enumeration scope
     - Only devices with a device number.
     - Tools that enumerate ``power_supply``, ``backlight``, ``leds``,
       ``net``, ``thermal`` or USB interfaces see nothing (upower,
       waybar's backlight module, NetworkManager).
   * - ``udev_queue``
     - Not exported.
     - Programs that link it fail at load time: lvm2. Settle-style waits
       are impossible.
   * - ``udevadm``
     - No equivalent. ``udevadm settle``, ``trigger``, ``monitor`` and
       ``info`` are not available.
     - Scripts that call ``udevadm`` fail. ``mdevd-coldplug`` replaces
       ``trigger``.
   * - Rules
     - mdevd uses ``mdev.conf``, not udev rules. Packages that install
       ``*.rules`` files have no effect.
     - Each package that needs rules needs its logic translated into
       mdev.conf lines or scripts. Curve's own scripts must be written
       without reading copyleft rule collections.

Effect on named software:

.. list-table::
   :header-rows: 1
   :widths: 20 20 60

   * - Software
     - Expected result
     - Reason
   * - libinput
     - Works with limits
     - Discovery and hotplug work (tested to the point of opening nodes).
       No device groups, no ``ID_INTEGRATION``, no hwdb DPI.
   * - wlroots compositors
     - Works (not run)
     - Imports all present; uses ``ID_SEAT`` (default seat0),
       ``HOTPLUG`` and ``CONNECTOR`` from the kernel message, and sysfs
       ``boot_vga``. Needs seatd for sessions.
   * - Mesa
     - Works
     - Does not use libudev except for Vulkan display hotplug.
   * - Xorg
     - Works on ``seat0``
     - Input and GPU hotplug through ``ID_INPUT*`` and the monitor.
       Device class flags can differ from systemd's for auxiliary key
       devices.
   * - PipeWire
     - Audio cards not found
     - Requires ``SOUND_INITIALIZED``. Upstream pull request 69 adds it.
   * - PulseAudio
     - Not working
     - Listed upstream as depending on udev internal properties.
   * - SDL
     - Joysticks work with reduced identity data
     - Uses ``ID_INPUT_*`` (provided) and vendor, model and serial
       properties (missing).
   * - Chromium
     - Links and loads (static check only)
     - Uses only exported functions; behaviour not tested.
   * - udisks2, NetworkManager, lvm2, dosfstools, upower
     - Not working
     - Need device properties, ``udev_queue``, ``add_match_parent`` or
       enumeration of devices without a device number.

Options that need a decision
============================

.. list-table::
   :header-rows: 1
   :widths: 6 30 32 32

   * - #
     - Option
     - Gain
     - Cost
   * - 1
     - Adopt libudev-zero 1.0.5 unchanged in ``core``, built with meson
       (symbol versioning on), with ``mdevd -O 4``.
     - Clean license. No code to maintain. Covers libinput, wlroots,
       Xorg and Mesa on a single seat.
     - All gaps in the table above remain. PipeWire, PulseAudio,
       udisks2 and NetworkManager do not work. Upstream has long-open
       pull requests and one maintainer.
   * - 2
     - Adopt libudev-zero and carry Curve patches (ISC permits this):
       scan ``/sys/class``, add ``SOUND_INITIALIZED``, implement
       ``add_match_parent``, ``ID_SEAT=seat0``, and a few USB
       ``ID_*`` properties read from sysfs.
     - Fixes the most visible gaps (PipeWire, enumeration scope).
       Upstream pull requests 69 to 71 are a starting point.
     - Curve owns a fork and must track upstream. Patches are
       written only from permissive sources and public man pages.
   * - 3
     - Option 1 or 2, plus a new property layer: mdevd hook commands
       write per-device property files (vendor, serial, tags, seat) that
       libudev-zero reads.
     - Closest to systemd behaviour without udev rules. Could cover
       udisks2-style consumers later.
     - New component with a new name (a human must choose it), a new
       file format, and a design that no upstream has. Largest effort.
   * - 4
     - Keep libudev out of ``core``; ship libudev-zero only in a
       separate repository for the software that needs it.
     - ``core`` stays free of a half-compatible libudev.
     - Any ``core`` package that needs libudev (libinput, wlroots) is
       excluded from ``core`` as well, unless built with a different
       backend.

Whichever option is chosen, these actions remain:

* Record the choice in a new ADR that supersedes the last consequence of
  ADR 0017, and add libudev-zero to ``audit/license-verification.rst``
  with its ISC result.
* Decide how Curve builds the library: the meson build gives symbol
  versions and no internal exports; the ``Makefile`` build needs only a C
  compiler.
* Decide whether hwdata (``usb.ids``) is shipped; if so, verify its
  license first.
* Decide the coldplug and readiness arrangement under runit (see
  `Configuration Curve would use`_), then test it.
* Decide whether PipeWire, PulseAudio, udisks2 and NetworkManager are in
  scope for ``core``.
