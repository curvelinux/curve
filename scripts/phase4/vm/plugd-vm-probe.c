/* SPDX-License-Identifier: 0BSD */
/*
 * Guest-side libudev (plugd) verification tool for Phase 4 W14 VM tests.
 *
 * Modes:
 *   plugd-vm-probe enumerate
 *     Exercises plugd enumeration across virtual PCI, virtio, USB, input,
 *     sound and DRM devices inside the booted guest VM, verifying:
 *       - block devices vda, vdb, vdc (DEVNAME, DEVTYPE=disk)
 *       - net interface eth0 (virtio_net autoloaded via $MODALIAS)
 *       - USB device (ID_VENDOR_ID=0627, ID_MODEL_ID=0001) and child input
 *         device filtering via udev_enumerate_add_match_parent()
 *       - sound device SOUND_INITIALIZED=1 (intel-hda / snd_hda_intel)
 *       - drm device ID_SEAT=seat0 (virtio-gpu)
 *
 *   plugd-vm-probe monitor <ready-file> <out-file> <timeout-ms>
 *     Subscribes to udev_monitor_new_from_netlink(udev, "udev") (multicast
 *     group 4 rebroadcast by mdevd -O 4), writes READY to <ready-file>, and
 *     records live add + remove uevents triggered by QEMU device_add /
 *     device_del hotplug.
 */

#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <libudev.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static long now_ms(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long)ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

static int streq(const char *a, const char *b)
{
	return a && b && strcmp(a, b) == 0;
}

static int run_enumerate(void)
{
	struct udev *u = udev_new();
	if (!u) {
		fprintf(stderr, "FAIL: udev_new returned NULL\n");
		return 1;
	}

	int fail = 0;
	int have_vda = 0, have_vdb = 0, have_vdc = 0;
	int have_eth = 0;
	int have_sound_init = 0;
	int have_drm_seat = 0;
	int have_usb_tablet = 0;
	int have_parent_input = 0;
	char usb_syspath[512] = {0};

	/* 1. block */
	{
		struct udev_enumerate *en = udev_enumerate_new(u);
		udev_enumerate_add_match_subsystem(en, "block");
		udev_enumerate_scan_devices(en);
		struct udev_list_entry *it;
		udev_list_entry_foreach(it, udev_enumerate_get_list_entry(en)) {
			struct udev_device *d = udev_device_new_from_syspath(
				u, udev_list_entry_get_name(it));
			if (!d)
				continue;
			const char *dn = udev_device_get_devnode(d);
			const char *dt = udev_device_get_devtype(d);
			if (streq(dn, "/dev/vda") && streq(dt, "disk"))
				have_vda = 1;
			if (streq(dn, "/dev/vdb") && streq(dt, "disk"))
				have_vdb = 1;
			if (streq(dn, "/dev/vdc") && streq(dt, "disk"))
				have_vdc = 1;
			udev_device_unref(d);
		}
		udev_enumerate_unref(en);
	}
	if (have_vda && have_vdb && have_vdc)
		printf("PASS: block enumeration found /dev/vda, /dev/vdb, /dev/vdc (DEVTYPE=disk)\n");
	else {
		fprintf(stderr, "FAIL: block enumeration vda=%d vdb=%d vdc=%d\n",
			have_vda, have_vdb, have_vdc);
		fail++;
	}

	/* 2. net */
	{
		struct udev_enumerate *en = udev_enumerate_new(u);
		udev_enumerate_add_match_subsystem(en, "net");
		udev_enumerate_scan_devices(en);
		struct udev_list_entry *it;
		udev_list_entry_foreach(it, udev_enumerate_get_list_entry(en)) {
			struct udev_device *d = udev_device_new_from_syspath(
				u, udev_list_entry_get_name(it));
			if (!d)
				continue;
			const char *sn = udev_device_get_sysname(d);
			if (sn && strcmp(sn, "lo") != 0 && strncmp(sn, "dummy", 5) != 0)
				have_eth = 1;
			udev_device_unref(d);
		}
		udev_enumerate_unref(en);
	}
	if (have_eth)
		printf("PASS: net enumeration found virtual network interface\n");
	else {
		fprintf(stderr, "FAIL: net enumeration found no non-loopback interface\n");
		fail++;
	}

	/* 3. usb + add_match_parent -> input */
	{
		struct udev_enumerate *en = udev_enumerate_new(u);
		udev_enumerate_add_match_subsystem(en, "usb");
		udev_enumerate_scan_devices(en);
		struct udev_list_entry *it;
		udev_list_entry_foreach(it, udev_enumerate_get_list_entry(en)) {
			struct udev_device *d = udev_device_new_from_syspath(
				u, udev_list_entry_get_name(it));
			if (!d)
				continue;
			const char *vid = udev_device_get_property_value(d, "ID_VENDOR_ID");
			const char *pid = udev_device_get_property_value(d, "ID_MODEL_ID");
			const char *dt = udev_device_get_devtype(d);
			if (streq(dt, "usb_device") && streq(vid, "0627") && streq(pid, "0001")) {
				have_usb_tablet = 1;
				snprintf(usb_syspath, sizeof(usb_syspath), "%s",
					 udev_device_get_syspath(d));
			}
			udev_device_unref(d);
		}
		udev_enumerate_unref(en);
	}
	if (have_usb_tablet) {
		printf("PASS: usb enumeration found usb-tablet (ID_VENDOR_ID=0627 ID_MODEL_ID=0001 at %s)\n",
		       usb_syspath);
		struct udev_device *parent = udev_device_new_from_syspath(u, usb_syspath);
		if (parent) {
			struct udev_enumerate *en2 = udev_enumerate_new(u);
			udev_enumerate_add_match_parent(en2, parent);
			udev_enumerate_add_match_subsystem(en2, "input");
			udev_enumerate_scan_devices(en2);
			struct udev_list_entry *it2;
			int outside = 0;
			size_t plen = strlen(usb_syspath);
			udev_list_entry_foreach(it2, udev_enumerate_get_list_entry(en2)) {
				const char *sp = udev_list_entry_get_name(it2);
				if (strncmp(sp, usb_syspath, plen) != 0)
					outside++;
				struct udev_device *ch = udev_device_new_from_syspath(u, sp);
				if (ch) {
					const char *dn = udev_device_get_devnode(ch);
					const char *id_in = udev_device_get_property_value(ch, "ID_INPUT");
					if (dn && strncmp(dn, "/dev/input/event", 16) == 0 && streq(id_in, "1"))
						have_parent_input = 1;
					udev_device_unref(ch);
				}
			}
			udev_enumerate_unref(en2);
			udev_device_unref(parent);
			if (have_parent_input && outside == 0)
				printf("PASS: udev_enumerate_add_match_parent found USB child input event node (ID_INPUT=1)\n");
			else {
				fprintf(stderr, "FAIL: add_match_parent have_input=%d outside=%d\n",
					have_parent_input, outside);
				fail++;
			}
		} else {
			fprintf(stderr, "FAIL: could not reopen usb parent syspath\n");
			fail++;
		}
	} else {
		fprintf(stderr, "FAIL: usb enumeration did not find usb-tablet 0627:0001\n");
		fail++;
	}

	/* 4. sound (SOUND_INITIALIZED=1) */
	{
		struct udev_enumerate *en = udev_enumerate_new(u);
		udev_enumerate_add_match_subsystem(en, "sound");
		udev_enumerate_scan_devices(en);
		struct udev_list_entry *it;
		udev_list_entry_foreach(it, udev_enumerate_get_list_entry(en)) {
			struct udev_device *d = udev_device_new_from_syspath(
				u, udev_list_entry_get_name(it));
			if (!d)
				continue;
			const char *si = udev_device_get_property_value(d, "SOUND_INITIALIZED");
			if (streq(si, "1"))
				have_sound_init = 1;
			udev_device_unref(d);
		}
		udev_enumerate_unref(en);
	}
	if (have_sound_init)
		printf("PASS: sound enumeration reported SOUND_INITIALIZED=1\n");
	else {
		fprintf(stderr, "FAIL: sound enumeration missing SOUND_INITIALIZED=1\n");
		fail++;
	}

	/* 5. drm (ID_SEAT=seat0) */
	{
		struct udev_enumerate *en = udev_enumerate_new(u);
		udev_enumerate_add_match_subsystem(en, "drm");
		udev_enumerate_scan_devices(en);
		struct udev_list_entry *it;
		udev_list_entry_foreach(it, udev_enumerate_get_list_entry(en)) {
			struct udev_device *d = udev_device_new_from_syspath(
				u, udev_list_entry_get_name(it));
			if (!d)
				continue;
			const char *seat = udev_device_get_property_value(d, "ID_SEAT");
			const char *dn = udev_device_get_devnode(d);
			if (streq(seat, "seat0") && dn && strncmp(dn, "/dev/dri/card", 13) == 0)
				have_drm_seat = 1;
			udev_device_unref(d);
		}
		udev_enumerate_unref(en);
	}
	if (have_drm_seat)
		printf("PASS: drm enumeration reported /dev/dri/card* with ID_SEAT=seat0\n");
	else {
		fprintf(stderr, "FAIL: drm enumeration missing /dev/dri/card* with ID_SEAT=seat0\n");
		fail++;
	}

	udev_unref(u);
	return fail ? 1 : 0;
}

static int run_monitor(const char *ready_path, const char *out_path, long timeout_ms)
{
	struct udev *u = udev_new();
	if (!u)
		return 1;
	struct udev_monitor *mon = udev_monitor_new_from_netlink(u, "udev");
	if (!mon) {
		fprintf(stderr, "FAIL: udev_monitor_new_from_netlink failed\n");
		udev_unref(u);
		return 1;
	}
	if (udev_monitor_enable_receiving(mon) < 0) {
		fprintf(stderr, "FAIL: udev_monitor_enable_receiving failed\n");
		udev_monitor_unref(mon);
		udev_unref(u);
		return 1;
	}

	FILE *out = fopen(out_path, "w");
	if (!out) {
		perror("fopen out_path");
		udev_monitor_unref(mon);
		udev_unref(u);
		return 1;
	}

	FILE *rf = fopen(ready_path, "w");
	if (!rf) {
		perror("fopen ready_path");
		fclose(out);
		udev_monitor_unref(mon);
		udev_unref(u);
		return 1;
	}
	fprintf(rf, "READY\n");
	fclose(rf);

	int fd = udev_monitor_get_fd(mon);
	long deadline = now_ms() + timeout_ms;
	int got_usb_add = 0, got_input_add = 0, got_usb_rem = 0;

	while (now_ms() < deadline) {
		long rem = deadline - now_ms();
		if (rem < 1)
			rem = 1;
		struct pollfd pfd = { .fd = fd, .events = POLLIN };
		int prc = poll(&pfd, 1, (int)(rem > 250 ? 250 : rem));
		if (prc < 0) {
			if (errno == EINTR)
				continue;
			break;
		}
		if (prc == 0)
			continue;

		struct udev_device *d = udev_monitor_receive_device(mon);
		if (!d)
			continue;
		const char *act = udev_device_get_action(d);
		const char *sub = udev_device_get_subsystem(d);
		const char *sp = udev_device_get_syspath(d);
		const char *dn = udev_device_get_devnode(d);
		const char *vid = udev_device_get_property_value(d, "ID_VENDOR_ID");
		const char *pid = udev_device_get_property_value(d, "ID_MODEL_ID");
		const char *idin = udev_device_get_property_value(d, "ID_INPUT");

		fprintf(out, "EVENT action=%s subsys=%s syspath=%s devnode=%s vid=%s pid=%s input=%s\n",
			act ? act : "-", sub ? sub : "-", sp ? sp : "-",
			dn ? dn : "-", vid ? vid : "-", pid ? pid : "-",
			idin ? idin : "-");
		fflush(out);

		if (streq(act, "add") && streq(sub, "usb") && streq(vid, "0627"))
			got_usb_add = 1;
		if (streq(act, "add") && streq(sub, "input"))
			got_input_add = 1;
		if (streq(act, "remove") && streq(sub, "usb"))
			got_usb_rem = 1;

		udev_device_unref(d);

		if (got_usb_add && got_input_add && got_usb_rem)
			break;
	}

	fprintf(out, "SUMMARY usb_add=%d input_add=%d usb_remove=%d\n",
		got_usb_add, got_input_add, got_usb_rem);
	fclose(out);
	udev_monitor_unref(mon);
	udev_unref(u);
	return (got_usb_add && got_input_add && got_usb_rem) ? 0 : 1;
}

int main(int argc, char **argv)
{
	if (argc == 2 && strcmp(argv[1], "enumerate") == 0)
		return run_enumerate();
	if (argc == 5 && strcmp(argv[1], "monitor") == 0)
		return run_monitor(argv[2], argv[3], strtol(argv[4], NULL, 10));
	fprintf(stderr, "usage: plugd-vm-probe enumerate | monitor READY OUT TIMEOUT_MS\n");
	return 2;
}
