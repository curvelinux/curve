.. SPDX-License-Identifier: 0BSD

================================
ADR 0025: libudev implementation
================================

:Status: Accepted
:Date: 2025-09-09

Context
=======

ADR 0017 chose mdevd as the device manager. It left software that needs
libudev for a later decision. systemd's libudev is LGPL-2.1-or-later, and
eudev is GPL. ``audit/libudev-replacement.rst`` evaluated libudev-zero
1.0.5 (ISC):

* It provides every ``udev_*`` function that libinput and wlroots
  import.
* With ``mdevd -O 4``, hotplug events reach its consumers.
* It lists only devices that have a device node.
* It provides no seat, tag, or USB identity properties, so PipeWire
  finds no ALSA cards.

Decision
========

1. **plugd** is Curve's libudev. It is a fork of libudev-zero 1.0.5,
   carries Curve's patches, and is built with its meson build so that
   symbols are versioned.
2. Its first patches close the most visible gaps:

   * enumerate ``/sys/class`` devices that have no device node;
   * set ``SOUND_INITIALIZED`` on sound cards;
   * implement ``udev_enumerate_add_match_parent``;
   * report ``ID_SEAT=seat0``;
   * add basic USB ``ID_*`` properties read from sysfs.

   The patches are written only from permissively licensed sources and
   the public libudev documentation. libudev-zero's open pull requests
   69 to 71 are a starting point.
3. ``mdevd`` runs under runit with ``-O 4``, re-broadcasting processed
   uevents to the netlink group plugd listens on.
4. **Later:** a property layer, in which mdevd hook commands write
   per-device properties (vendor, serial, tags, seat) for plugd to read.
   It is a new component, and its name and design will be set by a
   later decision.

Consequences
============

* ``plugd`` is a fork with its own repository. It tracks libudev-zero
  upstream.
* PipeWire (MIT) is expected to work in ``core`` once the first patches
  land.
* Software that needs the full udev daemon or rules, such as udisks2,
  NetworkManager, PulseAudio, lvm2, and upower, is copyleft and belongs in
  ``extra`` (ADR 0019). Until the property layer exists, it works only
  partly or not at all.
* If plugd reads hwdata's ``usb.ids``, its license must be verified
  before it ships.
* Coldplug under runit and device-node creation must be tested before
  ``core`` relies on them.

Amendments
==========

* **usb.ids.** The license of hwdata's ``usb.ids`` is verified before the
  first ``plugd`` release. Until it is verified, ``plugd`` is built with
  ``-Dusb-ids-path`` set to a path that does not exist, so that the lookup is
  disabled. If the license is not permitted, ``usb.ids`` is not shipped.
* **Version.** ``plugd`` is based on libudev-zero 1.0.5. The version in its
  ``meson.build`` is corrected to match (ADR 0037).
