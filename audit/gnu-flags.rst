.. SPDX-License-Identifier: 0BSD

===================
GNU flags inventory
===================

:Status: Phase 0 research result
:Method: Black-box tracing of the build systems of four stress-test packages.
         No GNU or other GPL source code was opened, read, searched, or quoted.


Purpose
=======

Later phases replace the GNU tools in the base system (see ``docs/roadmap.rst``).
A replacement is useful only if it accepts what real build systems pass to
it. This document records the command lines that the build systems of
libarchive, curl, musl, and the Linux kernel actually passed to the tools
listed in the roadmap, and states for each option whether POSIX.1-2024
specifies it or whether it is a GNU or BSD extension.

The data answers "what must the replacement accept?". It does not answer
"what does the tool support?"; that is the job of each replacement's
own design notes.

Method
======

Every run used a throw-away rootless Podman container started from
``localhost/curve/base:phase0`` (LFS 12.4, SysV) with the limits from
``scripts/config.sh``: 8 CPUs, 12 GiB, ``nice -n 19``, ``make -j8``.
The harness is ``scripts/trace/``:

* ``mkwrappers.sh -i`` copies each tool listed in ``tools.list`` below
  ``/opt/trace`` and puts a POSIX sh wrapper at its original path. The
  wrapper appends one line, ``tool<TAB>cwd<TAB>arg1<TAB>arg2...``, to the
  log and then ``exec``\ s the real program. Because the wrapper replaces
  the program in place, calls by absolute path (``/usr/bin/sed``) are
  captured as well as calls through ``$PATH``. Tab, newline, and backslash
  inside an argument are written as ``\t``, ``\n``, and ``\\``; records
  longer than 3900 bytes are truncated so that every record is written
  with one ``write()`` and parallel builds cannot interleave records.
* GCC finds its helper programs relative to its own binary, so the compiler
  drivers (``cc gcc c++ g++ cpp``, ``compilers.list``) cannot be moved.
  They are wrapped in ``$PATH`` mode instead. Their helpers ``as`` and
  ``ld`` are wrapped in place and are therefore captured.
* The source tarball is extracted before the wrappers are installed, so
  unpacking is not part of the data. Each recipe in ``scripts/trace/recipes``
  is split into phases (configure, build, install) and every phase has its
  own log.
* ``summarize.sh`` turns the logs into a table of option forms and
  invocation counts. A form is counted once per invocation that uses it.
  POSIX status comes from ``options.txt``, whose ``posix`` lines were
  extracted from the OPTIONS sections of the POSIX.1-2024 utility pages.
  An option of a POSIX utility that is absent there is an extension; a
  tool with no POSIX page (``install``, ``gzip``, ``stat``, ``pkg-config``,
  the binutils tools other than ``ar`` and ``nm``) is not specified at all.

Three passes were made, each with the same four recipes:

* **bash pass.** The image as built: ``/bin/sh`` is bash. This is the
  reference data and the source of every table below.
* **oksh pass.** oksh 7.9 (built with ``--enable-small``) replaced
  ``/bin/sh``; bash stayed installed for ``#!/bin/bash`` scripts. Any
  bash-only construct in a script or recipe run through ``/bin/sh``
  would make the build fail.
* **discovery pass.** Kernel only. Every executable in the standard
  directories, except the names in ``skip.list``, was wrapped, to find
  tools missing from ``tools.list``.

Packages
========

All four were built from the latest stable release available at the time of
the run. Signatures were checked against the upstream signing keys before
use.

.. list-table::
   :header-rows: 1
   :widths: 10 8 18 34 20 10

   * - Package
     - Version
     - Build system
     - Configuration and phases
     - Verification
     - Wrapped calls
   * - libarchive
     - 3.8.11
     - autotools (pre-generated ``configure``)
     - ``--prefix=/usr --disable-static``; ``make install DESTDIR``
     - detached signature, key C040B508D63D2B36
     - 7586
   * - curl
     - 8.23.0
     - autotools (pre-generated ``configure``)
     - ``--with-openssl`` plus ``--without-libpsl --without-nghttp2 --without-brotli --without-zstd --without-libidn2 --disable-ldap --disable-ldaps --disable-static``; ``make install DESTDIR``
     - detached signature, key 5CC908FDB71E12C2
     - 13507
   * - musl
     - 1.2.6
     - hand-written ``configure`` and GNU make Makefile
     - ``--prefix=/usr/local/musl``; ``make install DESTDIR``
     - detached signature, key 56BCDB593020450F
     - 4365
   * - linux
     - 7.3.6
     - kbuild (GNU make)
     - ``x86_64_defconfig``; ``make -j8 bzImage modules``; then ``modules_install`` and ``headers_install``
     - detached signature over the uncompressed tar, key 38DBBDC86092693E
     - 29756

"Wrapped calls" counts every logged invocation of any traced tool in the
bash pass.

Results: every phase of every package exited 0 in all three passes except
the kernel's ``headers_install`` phase, which exited 2 in all three because
``rsync`` is not installed in the image (see `Findings that need a
decision`_). That phase stopped at its last step, so the log is complete
up to the ``rsync`` call.

Versions of the tools that were traced (the image's GNU userland):
sed 4.9, grep 3.12, gawk 5.3.2, findutils 4.10.0, coreutils 9.7, tar 1.35,
gzip 1.14, bzip2 1.0.8, xz 5.8.1, make 4.4.1, m4 1.4.20, diffutils 3.12,
patch 2.8, bash 5.3.0, binutils 2.45, gcc 15.2.0, bison 3.8.2, flex 2.6.4,
bc 7.0.3, perl 5.42.0, Python 3.13.7, OpenSSL 3.5.2, file 5.46, pkgconf 2.5.1.

Coverage and limits
===================

* **Shell built-ins are invisible.** ``printf``, ``echo``, ``test``,
  ``[``, ``true``, ``false``, ``pwd``, ``cd``, ``kill`` are built into
  bash, so a script that uses them leaves no trace. They appear only when
  something executes the external program, as ``make`` does for
  a simple recipe line. The oksh pass shows the consequence for
  ``printf``; see `Shells`_.
* **Input is not captured.** Program text read from a file or from stdin
  is not in the logs: ``sed -f``, ``awk -f``, ``m4`` input, ``bc``
  expressions (the kernel runs ``bc`` about a thousand times with the
  expression on stdin).
* **Makefile syntax is not an option.** What GNU make features a
  Makefile needs cannot be seen by tracing the commands it runs. Only
  the ``make`` invocations themselves are listed.
* **Tools never started.** These tools in ``tools.list`` were not
  started by any build: ``tar``, ``stat``, ``readlink``, ``realpath``,
  ``patch``, ``xz``, ``bzip2``, ``zcat``, ``tee``, ``od``, ``id``,
  ``nproc``, ``which``, ``kmod`` (apart from ``depmod``), ``pkgconf`` by
  that name, ``gmake``, ``ninja``, and ``meson``. Their option
  needs are unknown, not "none". Packages that unpack, patch, or
  compress at build time (for example distro-style recipes) need
  their own pass.
* **Driver-issued calls.** Almost every ``as`` and ``ld`` call comes from
  the ``gcc`` driver, not from a Makefile. They show what the
  compiler driver of the Phase 5 toolchain must hand to its assembler
  and linker, not what a build system types.
* **Compiler drivers by absolute path** (``/usr/bin/gcc``) are not
  captured (the wrappers for them live in ``$PATH`` only). All four
  builds invoke the compiler by name.
* **Heuristic rows.** ``feature:`` rows (GNU constructs in ``sed``,
  ``grep``, and ``awk`` program text) and ``directive:`` rows (format
  directives in ``date``, ``stat``, ``find -printf``, and ``printf``
  arguments) come from pattern matching on the logged arguments and
  can miss or over-match.
* **Counts are per package and per pass.** They say how often a form
  appeared, not how important it is. A form that appears once can still
  break a build.

What the replacements must accept
=================================

The table lists only what goes beyond POSIX.1-2024 or is easy to miss.
"Calls" are invocations summed over the four packages in the bash pass.
Details and counts per option are in `Per-tool inventory`_.

.. list-table::
   :header-rows: 1
   :widths: 18 62 20

   * - Replacement
     - Beyond POSIX or easy to miss
     - Calls
   * - sed (``curio``)
     - Everything observed except the items below is POSIX.1-2024, including ``-E``, ``-n``, ``-e``, ``-f``, labels and branches, ``N``, ``P``, and ``y``. Extensions: ``-r`` as a synonym for ``-E`` (1 call); ``--version`` (a configure probe); in program text, GNU BRE operators ``\+``, ``\?``, and ``\|``, and the escapes ``\s``, ``\w``, and ``\t`` (about 10 calls, all in the kernel and the configure scripts). ``-i`` was never used.
     - About 9,500 calls; the kernel accounts for 4,200.
   * - grep (``curio``)
     - POSIX options only: ``-E -F -c -e -f -i -q -v``. Extensions: ``--version`` (probe) and ``\w`` inside a basic regular expression (2 calls).
     - 384 calls.
   * - awk (``curio`` or onetrue-awk)
     - Configure scripts call ``gawk`` by name when it exists and ``awk`` otherwise; both run ``-f`` script files (generated ``subs.awk`` and ``defines.awk``). The kernel runs ``awk -f`` with in-tree scripts and a few one-line programs such as ``!x[$0]++``. No program text on a command line uses a gawk-only function. The ``-f`` scripts themselves are not captured, so gawk-specific features inside them are unknown.
     - 62 calls (38 ``gawk``, 24 ``awk``).
   * - find, xargs (``curio``)
     - ``find``: ``-name`` and ``!`` (POSIX); ``-maxdepth`` and ``-printf %T@\n`` (GNU). ``xargs``: no options in the kernel (it runs ``ld -r -o`` and ``ar`` through it); ``-n`` once in libarchive. No ``-0``, ``-print0``, ``-exec +``, or ``-P``.
     - 11 and 312 calls, nearly all in the kernel.
   * - coreutils (``curio``)
     - Almost entirely POSIX. Extensions seen: ``install -c -m`` (``install`` has no POSIX page); ``ln -n``; ``mktemp -d`` with a ``XXXXXX`` template; ``sleep`` with fractional seconds (``0.01``); ``dd bs=4k conv=sync status=none``; ``uname -p`` and ``-X`` (configure probes); ``date`` with no operands; ``hostname``, ``whoami``, ``sha1sum`` without options; ``sort -f -n -r -u -c``; ``chmod`` with numeric, ``u+w``, and ``+x`` modes; ``rm -f -r`` and ``mkdir -p`` (the two most frequent calls after ``sed``). ``cp``, ``cat``, and ``touch`` take no options; ``mv`` takes ``-f``. ``getconf LFS_CFLAGS`` and its two siblings are autoconf large-file probes.
     - About 17,000 calls, dominated by ``rm`` (7,764), ``mkdir`` (2,921), ``cat`` (2,631), and ``mv`` (2,400).
   * - make (bmake or samurai)
     - Only 30 ``make`` processes were started by the builds: ``make -f FILE``, ``-j``, ``-s``, ``VAR=value``, and plain targets. The kernel's recursive make is internal to GNU make and never starts a second process. Makefile syntax is not covered; see `Coverage and limits`_.
     - 30 calls.
   * - bison, flex, m4 (byacc, OpenBSD m4)
     - Only the kernel's Kconfig tool uses them, once each, in the ``defconfig`` phase: ``bison -o OUT --defines=HDR -t -l FILE.y`` and ``flex -oOUT -L FILE.l``. Bison starts GNU m4 as ``m4 --gnu -I DIR FILES...``, and flex as ``m4 -P``. byacc has to take ``-o`` and the long ``--defines=`` form, or the kernel keeps bison under ADR 0005. m4 compatibility matters only to flex and bison themselves.
     - 1 call each, plus 2 ``m4`` calls.
   * - tar, gzip, bzip2, xz (bsdtar, pigz)
     - The builds never started ``tar``, ``bzip2``, or ``xz`` (the unpacking that precedes the build is outside the trace). ``gzip -n -f -9`` ran once (kernel).
     - 1 call in total.
   * - sh (oksh)
     - All four builds pass with oksh as ``/bin/sh``: 12,155 ``sh`` processes, no failure. bash was never started by any package, including the kernel (see `Shells`_). oksh has no built-in ``printf``, so ``printf`` must exist as an external program: 10,907 external calls in the oksh pass (3,764 in curl alone).
     - 12,155 calls (``sh``); 10,907 (external ``printf``).
   * - pkg-config (pkgconf)
     - Long options only: ``--cflags``, ``--libs``, ``--exists``, ``--modversion``, ``--atleast-pkgconfig-version``, ``--print-errors``, ``--short-errors``, ``--libs-only-l``, ``--libs-only-L``, ``--libs-only-other``, ``--cflags-only-I``.
     - 37 calls.
   * - binutils (LLVM tools, lld)
     - The kernel uses ``ar`` with the old-style cluster ``cDPrST`` (deterministic, full-path names, no symbol table, thin archives); ``objcopy`` with ``--remove-section``, ``--prefix-symbols``, ``--dump-section``, ``--extract-dwo``, ``--strip-dwo``, ``--strip-unneeded-symbol``, ``-O``, ``-R``, ``-S``, ``-j``, ``-w``; ``strip --strip-debug -o``; ``readelf -rW``; ``objdump -r``; ``nm -n -S``. ``ld`` is driven by ``gcc`` and by ``ld -r -o`` (kernel), with ``--orphan-handling``, ``--force-group-allocation``, ``--no-ld-generated-unwind-info``, ``--emit-relocs``, ``--pack-dyn-relocs``, ``-z``, and ``-T``. Whether the LLVM equivalents accept each of these has to be checked in Phase 5.
     - ar 810, ld 365, objcopy 32, strip 20, nm 25, objdump 20, as 5,852.
   * - kmod
     - ``depmod -ae -F System.map -b ROOT VERSION`` (module install).
     - 1 call.
   * - Other build-time programs
     - ``perl`` (kernel: one script; curl: 533 calls for man-page and help generation); ``python3 -c "import lxml"`` (a probe); ``openssl list -key-managers``; ``pkg-config`` for ``libcrypto`` and ``libelf``; ``bc`` with the expression on stdin (1,052 calls) and ``bc -q FILE`` once. ``rsync`` is needed by ``headers_install`` (not installed).
     - 


Per-tool inventory
==================

One table per tool, from the bash pass. Columns:

Form
    The option form. Short options are split out of clusters (``-xzf``
    becomes ``-x``, ``-z``, ``-f``). Long options are shown without their
    value. ``-NUM`` is a numeric option such as ``-9`` or ``-5``.
    ``VAR=value`` is a make macro argument. ``(old-style)`` is a leading
    option cluster without a dash. ``feature:`` and ``directive:`` rows are
    the heuristic rows described under `Coverage and limits`_.

POSIX
    ``yes`` if POSIX.1-2024 specifies the option for that utility, ``no``
    if it is an extension (GNU, BSD, or both) or the utility is not in
    POSIX, ``n/a`` for pseudo-forms.

Packages
    Invocations that used the form, per package. Extensions are listed
    first.

Tools that were started but never given an option, or only by
configure probes, still appear with their call counts in the first
table.

.. list-table::
   :header-rows: 1
   :widths: 20 12 68

   * - Tool
     - Calls
     - Per package
   * - ``sh``
     - 12155
     - libarchive 1200, curl 2225, musl 244, linux 8486
   * - ``sed``
     - 9483
     - libarchive 1583, curl 3687, musl 2, linux 4211
   * - ``rm``
     - 7764
     - libarchive 1186, curl 1168, musl 245, linux 5165
   * - ``gcc``
     - 6177
     - libarchive 567, curl 825, musl 1425, linux 3360
   * - ``as``
     - 5852
     - libarchive 452, curl 722, musl 1416, linux 3262
   * - ``mkdir``
     - 2921
     - libarchive 905, curl 709, musl 292, linux 1015
   * - ``cat``
     - 2631
     - libarchive 745, curl 841, musl 238, linux 807
   * - ``mv``
     - 2400
     - libarchive 409, curl 1691, musl 235, linux 65
   * - ``bc``
     - 1053
     - linux 1053
   * - ``ar``
     - 810
     - libarchive 3, curl 4, musl 9, linux 794
   * - ``perl``
     - 534
     - curl 533, linux 1
   * - ``env``
     - 530
     - curl 529, linux 1
   * - ``wc``
     - 417
     - curl 2, linux 415
   * - ``tr``
     - 415
     - libarchive 5, curl 31, musl 2, linux 377
   * - ``grep``
     - 384
     - libarchive 160, curl 149, musl 2, linux 73
   * - ``ld``
     - 365
     - libarchive 182, curl 104, musl 10, linux 69
   * - ``xargs``
     - 312
     - libarchive 1, linux 311
   * - ``chmod``
     - 247
     - libarchive 7, curl 5, musl 235
   * - ``install``
     - 69
     - libarchive 12, curl 57
   * - ``dirname``
     - 59
     - libarchive 11, curl 43, linux 5
   * - ``expr``
     - 53
     - libarchive 15, curl 32, linux 6
   * - ``head``
     - 42
     - linux 42
   * - ``gawk``
     - 38
     - libarchive 5, curl 33
   * - ``pkg-config``
     - 37
     - libarchive 19, curl 8, linux 10
   * - ``objcopy``
     - 32
     - linux 32
   * - ``uname``
     - 31
     - libarchive 10, curl 10, linux 11
   * - ``make``
     - 30
     - libarchive 10, curl 14, musl 2, linux 4
   * - ``basename``
     - 26
     - libarchive 7, curl 14, linux 5
   * - ``touch``
     - 26
     - libarchive 21, linux 5
   * - ``ln``
     - 25
     - libarchive 11, curl 11, musl 1, linux 2
   * - ``nm``
     - 25
     - libarchive 5, curl 6, linux 14
   * - ``awk``
     - 24
     - libarchive 3, curl 3, linux 18
   * - ``cmp``
     - 22
     - libarchive 2, curl 2, linux 18
   * - ``cp``
     - 22
     - libarchive 1, curl 1, musl 6, linux 14
   * - ``sort``
     - 22
     - libarchive 6, curl 12, linux 4
   * - ``diff``
     - 20
     - libarchive 3, curl 3, linux 14
   * - ``objdump``
     - 20
     - libarchive 1, curl 1, linux 18
   * - ``strip``
     - 20
     - libarchive 1, curl 1, linux 18
   * - ``getconf``
     - 14
     - libarchive 1, curl 1, linux 12
   * - ``find``
     - 11
     - linux 11
   * - ``ls``
     - 11
     - libarchive 5, curl 4, linux 2
   * - ``dd``
     - 10
     - libarchive 6, curl 3, linux 1
   * - ``rmdir``
     - 10
     - libarchive 5, curl 5
   * - ``sleep``
     - 7
     - libarchive 6, curl 1
   * - ``cc``
     - 6
     - libarchive 3, curl 3
   * - ``hostname``
     - 6
     - libarchive 3, curl 3
   * - ``mktemp``
     - 6
     - libarchive 2, curl 2, linux 2
   * - ``uniq``
     - 6
     - libarchive 1, curl 2, linux 3
   * - ``cut``
     - 5
     - curl 2, linux 3
   * - ``echo``
     - 4
     - libarchive 3, curl 1
   * - ``ranlib``
     - 4
     - libarchive 1, curl 2, musl 1
   * - ``sha1sum``
     - 4
     - linux 4
   * - ``file``
     - 2
     - libarchive 1, curl 1
   * - ``m4``
     - 2
     - linux 2
   * - ``readelf``
     - 2
     - linux 2
   * - ``true``
     - 2
     - libarchive 1, curl 1
   * - ``bison``
     - 1
     - linux 1
   * - ``date``
     - 1
     - linux 1
   * - ``depmod``
     - 1
     - linux 1
   * - ``flex``
     - 1
     - linux 1
   * - ``gzip``
     - 1
     - linux 1
   * - ``openssl``
     - 1
     - linux 1
   * - ``python3``
     - 1
     - linux 1
   * - ``tail``
     - 1
     - linux 1
   * - ``whoami``
     - 1
     - linux 1


Text processing
---------------


``sed``
~~~~~~~

Calls: libarchive 1583, curl 3687, musl 2, linux 4211 (total 9483).

In-place editing (``-i``) was not used by any of the four builds. Program text uses POSIX commands plus the GNU escapes counted in the ``feature:`` rows. Calls with no option form at all pass the script as the first operand (``sed s/x/y/``). ``--version`` is an autoconf probe.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--version``
     - no
     - libarchive 1
   * - ``-r``
     - no
     - linux 1
   * - ``feature:\n in program text``
     - n/a
     - libarchive 40, curl 103, linux 1025
   * - ``feature:BRE \+ \? \| (GNU)``
     - n/a
     - libarchive 1, curl 1, linux 2
   * - ``feature:\t escape (GNU)``
     - n/a
     - linux 3
   * - ``feature:\b \w \s \< \> (GNU)``
     - n/a
     - libarchive 1, curl 1
   * - ``-e``
     - yes
     - libarchive 76, curl 102, musl 1, linux 3101
   * - ``-n``
     - yes
     - libarchive 20, curl 86, musl 1, linux 1587
   * - ``-E``
     - yes
     - linux 1025
   * - ``-f``
     - yes
     - musl 1, linux 3


``grep``
~~~~~~~~

Calls: libarchive 160, curl 149, musl 2, linux 73 (total 384).

``--version`` is an autoconf probe. ``-E`` is POSIX; ``\w`` in a basic expression is a GNU extension.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--version``
     - no
     - libarchive 1
   * - ``feature:\b \w \s \< \> (GNU)``
     - n/a
     - linux 2
   * - ``-v``
     - yes
     - libarchive 125, curl 51, linux 3
   * - ``-E``
     - yes
     - libarchive 3, curl 34, linux 9
   * - ``-q``
     - yes
     - linux 39
   * - ``-F``
     - yes
     - libarchive 1, curl 2, linux 6
   * - ``-c``
     - yes
     - libarchive 2, curl 2
   * - ``-i``
     - yes
     - linux 2
   * - ``-e``
     - yes
     - curl 1
   * - ``-f``
     - yes
     - linux 1


``gawk``
~~~~~~~~

Calls: libarchive 5, curl 33 (total 38).

Named explicitly by the configure scripts (they try ``gawk`` before ``awk``), so removing gawk shifts these calls to ``awk``. ``-f`` is POSIX.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-f``
     - yes
     - libarchive 3, curl 29


``awk``
~~~~~~~

Calls: libarchive 3, curl 3, linux 18 (total 24).

The kernel runs awk with in-tree script files and short programs; only POSIX options appear.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-f``
     - yes
     - linux 4


``cut``
~~~~~~~

Calls: curl 2, linux 3 (total 5).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-d``
     - yes
     - curl 2, linux 1
   * - ``-f``
     - yes
     - curl 2, linux 1
   * - ``-b``
     - yes
     - linux 2


``tr``
~~~~~~

Calls: libarchive 5, curl 31, musl 2, linux 377 (total 415).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-d``
     - yes
     - curl 3
   * - ``-s``
     - yes
     - libarchive 1


``sort``
~~~~~~~~

Calls: libarchive 6, curl 12, linux 4 (total 22).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-c``
     - yes
     - libarchive 1, curl 2
   * - ``-u``
     - yes
     - libarchive 1, curl 2
   * - ``-f``
     - yes
     - curl 2
   * - ``-n``
     - yes
     - linux 1
   * - ``-r``
     - yes
     - linux 1


``uniq``
~~~~~~~~

Calls: libarchive 1, curl 2, linux 3 (total 6).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-d``
     - yes
     - linux 1


``wc``
~~~~~~

Calls: curl 2, linux 415 (total 417).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-c``
     - yes
     - linux 415
   * - ``-l``
     - yes
     - curl 1
   * - ``-w``
     - yes
     - curl 1


``head``
~~~~~~~~

Calls: linux 42 (total 42).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-n``
     - yes
     - linux 42


``tail``
~~~~~~~~

Calls: linux 1 (total 1).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-n``
     - yes
     - linux 1


``cat``
~~~~~~~

Calls: libarchive 745, curl 841, musl 238, linux 807 (total 2631).

No option forms: every call passed operands only.


``expr``
~~~~~~~~

Calls: libarchive 15, curl 32, linux 6 (total 53).

All operands are of the form ``STRING : REGEX`` (POSIX); no ``length``, ``substr``, ``index``, or ``match`` keyword was used.

No option forms: every call passed operands only.


``bc``
~~~~~~

Calls: linux 1053 (total 1053).

Expression on stdin in 1,052 calls (not captured); ``-q`` with a file once. The ``bc`` in the image is version 7.0.3, not GNU bc.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-q``
     - no
     - linux 1


Files and directories
---------------------


``find``
~~~~~~~~

Calls: linux 11 (total 11).

``%T@`` (seconds since the epoch, with the ``@`` modifier) is a GNU ``-printf`` directive; the heuristic row records only ``%T``.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-maxdepth``
     - no
     - linux 1
   * - ``-printf``
     - no
     - linux 1
   * - ``directive:%T``
     - n/a
     - linux 1
   * - ``-name``
     - yes
     - linux 10


``xargs``
~~~~~~~~~

Calls: libarchive 1, linux 311 (total 312).

Nearly all calls take the command and its fixed arguments from the command line and the file list from stdin, with no options.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-n``
     - yes
     - libarchive 1


``install``
~~~~~~~~~~~

Calls: libarchive 12, curl 57 (total 69).

``install`` is not in POSIX. ``-c`` is accepted and ignored by GNU and BSD ``install``. No ``-D``, ``-d``, ``-s``, or ``-t`` was used. Call forms: ``install -c -m MODE FILE... DIR`` and ``install -c -m MODE FILE FILE``.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-c``
     - no
     - libarchive 12, curl 57
   * - ``-m``
     - no
     - libarchive 5, curl 51


``cp``
~~~~~~

Calls: libarchive 1, curl 1, musl 6, linux 14 (total 22).

No option forms: every call passed operands only.


``mv``
~~~~~~

Calls: libarchive 409, curl 1691, musl 235, linux 65 (total 2400).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-f``
     - yes
     - libarchive 404, curl 1657, musl 235, linux 65


``ln``
~~~~~~

Calls: libarchive 11, curl 11, musl 1, linux 2 (total 25).

``-n`` is an extension (GNU; BSD spells it ``-h`` and also accepts ``-n``).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-n``
     - no
     - linux 1
   * - ``-s``
     - yes
     - libarchive 11, curl 11, musl 1, linux 2
   * - ``-f``
     - yes
     - libarchive 2, curl 2, linux 1


``rm``
~~~~~~

Calls: libarchive 1186, curl 1168, musl 245, linux 5165 (total 7764).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-f``
     - yes
     - libarchive 1166, curl 1167, musl 244, linux 5165
   * - ``-r``
     - yes
     - libarchive 197, curl 141, linux 143


``rmdir``
~~~~~~~~~

Calls: libarchive 5, curl 5 (total 10).

No option forms: every call passed operands only.


``mkdir``
~~~~~~~~~

Calls: libarchive 905, curl 709, musl 292, linux 1015 (total 2921).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--version``
     - no
     - libarchive 1, curl 1
   * - ``-p``
     - yes
     - libarchive 892, curl 683, musl 292, linux 961


``chmod``
~~~~~~~~~

Calls: libarchive 7, curl 5, musl 235 (total 247).

No option forms: every call passed operands only.


``touch``
~~~~~~~~~

Calls: libarchive 21, linux 5 (total 26).

No option forms: every call passed operands only.


``mktemp``
~~~~~~~~~~

Calls: libarchive 2, curl 2, linux 2 (total 6).

``mktemp`` is not in POSIX. Templates are ``DIR/XXXXXX`` style.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-d``
     - no
     - libarchive 2, curl 2


``ls``
~~~~~~

Calls: libarchive 5, curl 4, linux 2 (total 11).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-d``
     - yes
     - libarchive 2, curl 2, linux 2
   * - ``-i``
     - yes
     - libarchive 2, curl 2
   * - ``-t``
     - yes
     - libarchive 3, curl 1
   * - ``-L``
     - yes
     - libarchive 1, curl 1
   * - ``-n``
     - yes
     - linux 2


``dd``
~~~~~~

Calls: libarchive 6, curl 3, linux 1 (total 10).

Operands only: ``bs=4096``, ``bs=32``, ``bs=4k``, ``count=1``, ``if=``, ``conv=sync``, ``status=none``. The ``k`` suffix and ``status=`` are extensions.

No option forms: every call passed operands only.


``basename``
~~~~~~~~~~~~

Calls: libarchive 7, curl 14, linux 5 (total 26).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--``
     - n/a
     - libarchive 7, curl 14


``dirname``
~~~~~~~~~~~

Calls: libarchive 11, curl 43, linux 5 (total 59).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--``
     - n/a
     - libarchive 11, curl 43


System and miscellaneous
------------------------


``env``
~~~~~~~

Calls: curl 529, linux 1 (total 530).

No option forms: every call passed operands only.


``echo``
~~~~~~~~

Calls: libarchive 3, curl 1 (total 4).

No option forms: every call passed operands only.


``true``
~~~~~~~~

Calls: libarchive 1, curl 1 (total 2).

No option forms: every call passed operands only.


``uname``
~~~~~~~~~

Calls: libarchive 10, curl 10, linux 11 (total 31).

``-p`` and ``-X`` are autoconf probes (``-X`` exists only on Solaris).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-X``
     - no
     - libarchive 1, curl 1
   * - ``-p``
     - no
     - libarchive 1, curl 1
   * - ``-m``
     - yes
     - libarchive 2, curl 2, linux 9
   * - ``-r``
     - yes
     - libarchive 2, curl 2, linux 1
   * - ``-s``
     - yes
     - libarchive 2, curl 2
   * - ``-v``
     - yes
     - libarchive 2, curl 2
   * - ``-n``
     - yes
     - linux 1


``hostname``
~~~~~~~~~~~~

Calls: libarchive 3, curl 3 (total 6).

No option forms: every call passed operands only.


``getconf``
~~~~~~~~~~~

Calls: libarchive 1, curl 1, linux 12 (total 14).

No option forms: every call passed operands only.


``sleep``
~~~~~~~~~

Calls: libarchive 6, curl 1 (total 7).

Arguments seen: ``0.01``, ``0.001``, ``1``. Fractional seconds are an extension.

No option forms: every call passed operands only.


``date``
~~~~~~~~

Calls: linux 1 (total 1).

Called once without operands.

No option forms: every call passed operands only.


``whoami``
~~~~~~~~~~

Calls: linux 1 (total 1).

No option forms: every call passed operands only.


``sha1sum``
~~~~~~~~~~~

Calls: linux 4 (total 4).

No option forms: every call passed operands only.


Comparison
----------


``diff``
~~~~~~~~

Calls: libarchive 3, curl 3, linux 14 (total 20).

``-I`` (ignore lines matching a regular expression) is an extension; the kernel passes it a regular expression when it compares copies of headers.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-I``
     - no
     - linux 4


``cmp``
~~~~~~~

Calls: libarchive 2, curl 2, linux 18 (total 22).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-s``
     - yes
     - libarchive 2, curl 2, linux 18


Build tools and generators
--------------------------


``make``
~~~~~~~~

Calls: libarchive 10, curl 14, musl 2, linux 4 (total 30).

Only 30 processes; see the summary.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``VAR=value``
     - n/a
     - libarchive 1, curl 1, musl 1, linux 2
   * - ``-f``
     - yes
     - libarchive 8, curl 12
   * - ``-j``
     - yes
     - libarchive 1, curl 1, musl 1, linux 1
   * - ``-s``
     - yes
     - libarchive 1, curl 1


``bison``
~~~~~~~~~

Calls: linux 1 (total 1).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--defines``
     - no
     - linux 1
   * - ``-l``
     - no
     - linux 1
   * - ``-o``
     - no
     - linux 1
   * - ``-t``
     - no
     - linux 1


``flex``
~~~~~~~~

Calls: linux 1 (total 1).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-L``
     - no
     - linux 1
   * - ``-o``
     - no
     - linux 1


``m4``
~~~~~~

Calls: linux 2 (total 2).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--gnu``
     - no
     - linux 1
   * - ``-I``
     - no
     - linux 1
   * - ``-P``
     - no
     - linux 1


``perl``
~~~~~~~~

Calls: curl 533, linux 1 (total 534).

Always started with a script path as its first operand (curl's man-page and help generators, one kernel generator); no perl option was used.

No option forms: every call passed operands only.


``python3``
~~~~~~~~~~~

Calls: linux 1 (total 1).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-c``
     - no
     - linux 1


``openssl``
~~~~~~~~~~~

Calls: linux 1 (total 1).

No option forms: every call passed operands only.


``pkg-config``
~~~~~~~~~~~~~~

Calls: libarchive 19, curl 8, linux 10 (total 37).

Every form is a ``--`` long option. ``pkg-config`` is not in POSIX.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--cflags``
     - no
     - libarchive 3, curl 1, linux 5
   * - ``--exists``
     - no
     - libarchive 6, curl 2
   * - ``--libs``
     - no
     - libarchive 3, linux 5
   * - ``--print-errors``
     - no
     - libarchive 7
   * - ``--atleast-pkgconfig-version``
     - no
     - libarchive 4
   * - ``--modversion``
     - no
     - libarchive 4
   * - ``--libs-only-L``
     - no
     - curl 2
   * - ``--libs-only-l``
     - no
     - curl 2
   * - ``--cflags-only-I``
     - no
     - curl 1
   * - ``--libs-only-other``
     - no
     - curl 1
   * - ``--short-errors``
     - no
     - libarchive 1


``file``
~~~~~~~~

Calls: libarchive 1, curl 1 (total 2).

No option forms: every call passed operands only.


``gzip``
~~~~~~~~

Calls: linux 1 (total 1).

``gzip`` is not in POSIX. ``-n``, ``-f``, ``-9`` are options every common gzip accepts.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-NUM``
     - no
     - linux 1
   * - ``-f``
     - no
     - linux 1
   * - ``-n``
     - no
     - linux 1


``depmod``
~~~~~~~~~~

Calls: linux 1 (total 1).

From kmod. Options come from the kernel's ``modules_install``.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-F``
     - no
     - linux 1
   * - ``-a``
     - no
     - linux 1
   * - ``-b``
     - no
     - linux 1
   * - ``-e``
     - no
     - linux 1


Binutils
--------


``ar``
~~~~~~

Calls: libarchive 3, curl 4, musl 9, linux 794 (total 810).

``(old-style)`` is the leading cluster without a dash: the kernel uses ``cDPrST`` (785 calls) and ``cDPrsT``, curl and libarchive use ``cr``, and musl uses ``rc``. ``D``, ``P``, ``S`` are GNU binutils modifiers (deterministic, full path names, no symbol table); ``T`` makes a thin archive.

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-P``
     - no
     - linux 790
   * - ``-D``
     - no
     - linux 789
   * - ``-S``
     - no
     - linux 785
   * - ``--help``
     - no
     - linux 1
   * - ``(old-style)``
     - n/a
     - libarchive 3, curl 4, musl 9, linux 793
   * - ``-c``
     - yes
     - libarchive 3, curl 4, musl 9, linux 790
   * - ``-r``
     - yes
     - libarchive 3, curl 4, musl 9, linux 790
   * - ``-T``
     - yes
     - linux 789
   * - ``-s``
     - yes
     - linux 5
   * - ``-t``
     - yes
     - linux 2
   * - ``-i``
     - yes
     - linux 1
   * - ``-m``
     - yes
     - linux 1


``ranlib``
~~~~~~~~~~

Calls: libarchive 1, curl 2, musl 1 (total 4).

No option forms: every call passed operands only.


``nm``
~~~~~~

Calls: libarchive 5, curl 6, linux 14 (total 25).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-B``
     - no
     - libarchive 5, curl 6
   * - ``-n``
     - no
     - linux 5
   * - ``--help``
     - no
     - libarchive 1, curl 1, linux 1
   * - ``-V``
     - no
     - libarchive 1, curl 1
   * - ``-S``
     - no
     - linux 1


``objcopy``
~~~~~~~~~~~

Calls: linux 32 (total 32).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--remove-section``
     - no
     - linux 21
   * - ``-O``
     - no
     - linux 5
   * - ``-S``
     - no
     - linux 4
   * - ``--prefix-symbols``
     - no
     - linux 2
   * - ``-R``
     - no
     - linux 2
   * - ``--dump-section``
     - no
     - linux 1
   * - ``--extract-dwo``
     - no
     - linux 1
   * - ``--strip-dwo``
     - no
     - linux 1
   * - ``--strip-unneeded-symbol``
     - no
     - linux 1
   * - ``--version``
     - no
     - linux 1
   * - ``-j``
     - no
     - linux 1
   * - ``-w``
     - no
     - linux 1


``objdump``
~~~~~~~~~~~

Calls: libarchive 1, curl 1, linux 18 (total 20).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-r``
     - no
     - linux 18
   * - ``-p``
     - no
     - libarchive 1, curl 1


``readelf``
~~~~~~~~~~~

Calls: linux 2 (total 2).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-W``
     - no
     - linux 2
   * - ``-r``
     - no
     - linux 2


``strip``
~~~~~~~~~

Calls: libarchive 1, curl 1, linux 18 (total 20).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``--strip-debug``
     - no
     - linux 18
   * - ``-o``
     - no
     - linux 18
   * - ``-V``
     - no
     - libarchive 1, curl 1


``as``
~~~~~~

Calls: libarchive 452, curl 722, musl 1416, linux 3262 (total 5852).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-o``
     - no
     - libarchive 452, curl 722, musl 1416, linux 3262
   * - ``--64``
     - no
     - libarchive 452, curl 722, musl 1416, linux 3219
   * - ``-I``
     - no
     - libarchive 152, curl 511, musl 1357, linux 3141
   * - ``--noexecstack``
     - no
     - musl 1360
   * - ``--gdwarf-5``
     - no
     - libarchive 443, curl 2, linux 63
   * - ``--fatal-warnings``
     - no
     - linux 62
   * - ``--32``
     - no
     - linux 43
   * - ``-mrelax-relocations``
     - no
     - linux 17
   * - ``--compress-debug-sections``
     - no
     - linux 2
   * - ``-W``
     - no
     - linux 2
   * - ``--help``
     - no
     - curl 1
   * - ``--version``
     - no
     - linux 1
   * - ``-v``
     - no
     - curl 1


``ld``
~~~~~~

Calls: libarchive 182, curl 104, musl 10, linux 69 (total 365).

.. list-table::
   :header-rows: 1
   :widths: 40 10 50

   * - Form
     - POSIX
     - Packages
   * - ``-m``
     - no
     - libarchive 180, curl 102, musl 10, linux 53
   * - ``-o``
     - no
     - libarchive 174, curl 97, musl 10, linux 55
   * - ``--eh-frame-hdr``
     - no
     - libarchive 174, curl 98, musl 10, linux 28
   * - ``-L<arg>``
     - no
     - libarchive 175, curl 99, musl 10, linux 24
   * - ``-plugin``
     - no
     - libarchive 175, curl 99, musl 10, linux 24
   * - ``-plugin-opt``
     - no
     - libarchive 175, curl 99, musl 10, linux 24
   * - ``-l<arg>``
     - no
     - libarchive 174, curl 98, musl 2, linux 24
   * - ``--as-needed``
     - no
     - libarchive 173, curl 97, linux 24
   * - ``--pop-state``
     - no
     - libarchive 173, curl 97, linux 24
   * - ``--push-state``
     - no
     - libarchive 173, curl 97, linux 24
   * - ``-pie``
     - no
     - libarchive 172, curl 96, linux 25
   * - ``-dynamic-linker``
     - no
     - libarchive 172, curl 96, linux 24
   * - ``--fatal-warnings``
     - no
     - linux 42
   * - ``-z``
     - no
     - linux 26
   * - ``--no-warn-rwx-segments``
     - no
     - linux 24
   * - ``-r``
     - no
     - linux 21
   * - ``-v``
     - no
     - libarchive 4, curl 3, linux 13
   * - ``-shared``
     - no
     - libarchive 2, curl 2, musl 10, linux 4
   * - ``--build-id``
     - no
     - linux 17
   * - ``-T``
     - no
     - linux 17
   * - ``--force-group-allocation``
     - no
     - linux 13
   * - ``--gc-sections``
     - no
     - libarchive 5, musl 2, linux 1
   * - ``--end-group``
     - no
     - libarchive 1, curl 1, linux 4
   * - ``--help``
     - no
     - libarchive 3, curl 3
   * - ``--orphan-handling``
     - no
     - linux 6
   * - ``--start-group``
     - no
     - libarchive 1, curl 1, linux 4
   * - ``--emit-relocs``
     - no
     - linux 4
   * - ``--hash-style``
     - no
     - musl 2, linux 2
   * - ``--no-ld-generated-unwind-info``
     - no
     - linux 4
   * - ``--no-undefined``
     - no
     - musl 2, linux 2
   * - ``--no-whole-archive``
     - no
     - linux 4
   * - ``--whole-archive``
     - no
     - linux 4
   * - ``-Bsymbolic``
     - no
     - linux 4
   * - ``-soname``
     - no
     - libarchive 1, curl 1, linux 2
   * - ``--discard-none``
     - no
     - linux 3
   * - ``--script``
     - no
     - linux 3
   * - ``--compress-debug-sections``
     - no
     - linux 2
   * - ``--dynamic-list``
     - no
     - musl 2
   * - ``--exclude-libs``
     - no
     - musl 2
   * - ``--no-dynamic-linker``
     - no
     - linux 2
   * - ``--sort-common``
     - no
     - musl 2
   * - ``--sort-section``
     - no
     - musl 2
   * - ``--strip-debug``
     - no
     - linux 2
   * - ``-rpath``
     - no
     - libarchive 1, curl 1
   * - ``-static``
     - no
     - libarchive 1, curl 1
   * - ``--pack-dyn-relocs``
     - no
     - linux 1
   * - ``--version``
     - no
     - linux 1
   * - ``-e``
     - no
     - musl 1
   * - ``-u``
     - no
     - linux 1


Compiler drivers
----------------

``gcc``, ``cc``, and ``c++`` are listed for completeness. Compiler
flags belong to the Phase 5 toolchain work, and the kernel alone passes
over two hundred distinct ones. The table groups the distinct flags by
family; ``summarize.sh`` on the logs lists every one.

.. list-table::
   :header-rows: 1
   :widths: 10 26 10 54

   * - Prefix
     - Meaning
     - Distinct forms
     - Examples
   * - ``-W*``
     - warnings
     - 101
     - ``-Wa,--fatal-warnings``, ``-Wa,--noexecstack``, ``-Wa,--version``, ``-Wa,-mrelax-relocations``, ``-Waddress``, ``-Waddress-of-packed-member``
   * - ``-f*``
     - code generation and language
     - 80
     - ``-fPIC``, ``-fPIE``, ``-falign-jumps``, ``-falign-loops``, ``-falloc-token-max``, ``-fasynchronous-unwind-tables``
   * - ``-m*``
     - target options
     - 29
     - ``-m16``, ``-m32``, ``-m64``, ``-march``, ``-max-store-memset``, ``-mcmodel``
   * - ``-*``
     - other single-dash and ``--`` options
     - 17
     - ``--help``, ``--param``, ``--verbose``, ``--version``, ``-C``, ``-P``
   * - ``-M*``
     - dependency output
     - 4
     - ``-MD``, ``-MF``, ``-MP``, ``-MT``
   * - ``-g*``
     - debug information
     - 4
     - ``-g``, ``-ggdb3``, ``-gsplit-dwarf``, ``-gz``
   * - ``-print``
     - ``-print-*`` queries
     - 4
     - ``-print-file-name``, ``-print-multi-os-directory``, ``-print-prog-name``, ``-print-search-dirs``
   * - ``-O*``
     - optimization
     - 3
     - ``-O2``, ``-O3``, ``-Os``
   * - ``-I*``
     - include paths
     - 2
     - ``-I``, ``-I<arg>``
   * - ``-no**``
     - ``-nostdinc``, ``-nostdlib``, and similar
     - 2
     - ``-nostdinc``, ``-nostdlib``
   * - ``-s*``
     - 
     - 2
     - ``-shared``, ``-static``
   * - ``-v*``
     - verbose or version
     - 2
     - ``-v``, ``-version``
   * - ``-x``
     - language override
     - 2
     - ``-x``, ``-xc``
   * - ``-D*``
     - macro definitions
     - 1
     - ``-D<arg>``
   * - ``-E*``
     - 
     - 1
     - ``-E``
   * - ``-S*``
     - 
     - 1
     - ``-S``
   * - ``-c``
     - compile only
     - 1
     - ``-c``
   * - ``-include``
     - forced include
     - 1
     - ``-include``
   * - ``-l*``
     - libraries
     - 1
     - ``-l<arg>``
   * - ``-o``
     - output file
     - 1
     - ``-o``
   * - ``-pipe``
     - 
     - 1
     - ``-pipe``
   * - ``-std*``
     - language standard
     - 1
     - ``-std``

The kernel passes the options ``-fconserve-stack``, ``-fno-allow-store-data-races``,
``-fmin-function-alignment=N``, ``-fzero-init-padding-bits=all``,
``-fstrict-flex-arrays=N``, ``-fno-stack-clash-protection``, and many
``-Wno-*`` and ``-Werror=*`` options. Each of these has to be accepted or
ignored by the Phase 5 compiler; that check is part of the toolchain
phase, not of this audit.

Shells
======

``sh`` is the most frequently started program: 12,155 processes in the bash
pass, almost all of them ``sh -c COMMAND`` from ``make`` recipes and from
``libtool``. ``bash`` was started **zero** times by any package, including the
kernel: no script with a ``#!/bin/bash`` line ran, and the kernel's
``Makefile`` machinery used ``/bin/sh`` only.

.. list-table::
   :header-rows: 1
   :widths: 16 16 16 16 36

   * - Package
     - ``sh`` processes
     - ``sh -c``
     - ``sh SCRIPT``
     - External ``printf`` calls (oksh pass)
   * - libarchive
     - 1200
     - 1051
     - 149
     - 3431
   * - curl
     - 2225
     - 1752
     - 473
     - 3764
   * - musl
     - 244
     - 6
     - 238
     - 235
   * - linux
     - 8486
     - 7288
     - 1092
     - 3477

Scripts started as ``sh SCRIPT`` (the base name of the script):

* libarchive and curl: ``configure``, ``config.status``, ``config.guess``,
  ``config.sub``, ``libtool`` (455 calls in curl, 141 in libarchive),
  ``depcomp``, ``missing``, ``run-compiler`` (curl), and ``config.rpath``
  (libarchive).
* musl: ``configure``, ``tools/install.sh`` (235 calls), ``version.sh``,
  and ``musl-gcc.specs.sh``.
* linux: ``as-version.sh``, ``build-version``, ``cc-can-link.sh``, ``cc-version.sh``, ``check-function-names.sh``, ``checksyscalls.sh``, ``depmod.sh``, ``file-size.sh``, ``gen_initramfs.sh``, ``headers_install.sh``, ``ld-version.sh``, ``link-vmlinux.sh``, ``min-tool-version.sh``, ``mkcapflags.sh``, ``mkcompile_h``, ``modules-check.sh``, ``orc_hash.sh``, ``pahole-version.sh``, ``remove-stale-files``, ``rust_is_available.sh``, ``rustc-llvm-version.sh``, ``rustc-version.sh``, ``setlocalversion``, ``sync-check.sh``, ``syscallhdr.sh``, ``syscalltbl.sh``, ``tools-support-relr.sh``. ``headers_install.sh`` accounts for 1,025 of the 1,093
  script starts.

Because the oksh pass built all four packages, none of those scripts nor any
``make`` recipe uses a bash-only construct on its executed path. The
shell used by the builds was oksh 7.9; ``configure`` scripts, ``libtool``,
and every ``sh -c`` recipe line ran under it without a syntax error.
This holds for the paths these four builds took; a different kernel
configuration or an optional configure feature can run other scripts.

The one behavioural difference between the passes is ``printf``. bash
built it in, so the bash pass has no ``printf`` process. oksh has no
built-in ``printf``, so every ``printf`` in a script became a call to
the external program: 10,907 in total, 3,764 in curl's configure and build
alone. The format arguments are almost all ``%s`` (``printf '%s\n'``);
``%b`` appears three times. So ``/bin/sh`` plus ``curio`` must provide
``printf`` as a standalone, fast program with at least ``%s``, ``%b``
and the POSIX escape sequences, or oksh must get a built-in one.

Shell options seen on the command line (bash pass): ``-c`` (10,203 calls), ``-e`` and ``-u`` once
each, and ``--`` 106 times, all
POSIX. No ``-o pipefail``, ``-O``, or ``+O`` appeared.

Kernel build
============

The kernel build (``x86_64_defconfig``, then ``make -j8 bzImage modules``,
then ``modules_install`` and ``headers_install``) is allowed GNU make, bison, and
bash by ADR 0005. This is every other program it started, in the bash pass;
the discovery pass, which wrapped every program in the standard
directories, found no program that ``tools.list`` did not already cover.

.. list-table::
   :header-rows: 1
   :widths: 20 12 68

   * - Program
     - Calls
     - Note
   * - ``sh``
     - 8486
     - every recipe line and script
   * - ``rm``
     - 5165
     - 
   * - ``sed``
     - 4211
     - 
   * - ``gcc``
     - 3360
     - compiler driver
   * - ``as``
     - 3262
     - called by gcc
   * - ``bc``
     - 1053
     - expression on stdin (1,052 calls)
   * - ``mkdir``
     - 1015
     - 
   * - ``cat``
     - 807
     - 
   * - ``ar``
     - 794
     - 
   * - ``wc``
     - 415
     - 
   * - ``tr``
     - 377
     - 
   * - ``xargs``
     - 311
     - 
   * - ``grep``
     - 73
     - 
   * - ``ld``
     - 69
     - called by gcc and by ``ld -r``
   * - ``mv``
     - 65
     - 
   * - ``head``
     - 42
     - 
   * - ``objcopy``
     - 32
     - 
   * - ``awk``
     - 18
     - 
   * - ``cmp``
     - 18
     - 
   * - ``objdump``
     - 18
     - 
   * - ``strip``
     - 18
     - 
   * - ``cp``
     - 14
     - 
   * - ``diff``
     - 14
     - 
   * - ``nm``
     - 14
     - 
   * - ``getconf``
     - 12
     - ``LFS_CFLAGS``, ``LFS_LDFLAGS``, ``LFS_LIBS`` probes
   * - ``find``
     - 11
     - 
   * - ``uname``
     - 11
     - 
   * - ``pkg-config``
     - 10
     - ``libcrypto`` and ``libelf``
   * - ``expr``
     - 6
     - 
   * - ``basename``
     - 5
     - 
   * - ``dirname``
     - 5
     - 
   * - ``touch``
     - 5
     - 
   * - ``make``
     - 4
     - allowed (ADR 0005)
   * - ``sha1sum``
     - 4
     - no options
   * - ``sort``
     - 4
     - 
   * - ``cut``
     - 3
     - 
   * - ``uniq``
     - 3
     - 
   * - ``ln``
     - 2
     - 
   * - ``ls``
     - 2
     - 
   * - ``m4``
     - 2
     - started by bison and flex
   * - ``mktemp``
     - 2
     - 
   * - ``readelf``
     - 2
     - 
   * - ``bison``
     - 1
     - allowed (ADR 0005)
   * - ``date``
     - 1
     - 
   * - ``dd``
     - 1
     - 
   * - ``depmod``
     - 1
     - kmod
   * - ``env``
     - 1
     - 
   * - ``flex``
     - 1
     - Kconfig lexer
   * - ``gzip``
     - 1
     - ``-n -f -9``
   * - ``openssl``
     - 1
     - ``list -key-managers`` probe
   * - ``perl``
     - 1
     - one generator script
   * - ``python3``
     - 1
     - ``-c "import lxml"`` probe
   * - ``tail``
     - 1
     - 
   * - ``whoami``
     - 1
     - no options

Libraries the kernel build took from the system through ``pkg-config``:
``libcrypto`` (OpenSSL) and ``libelf``; both come from the image.

Observations:

* **Nothing in this build needs bash.** All 1,093 script starts and
  7,394 ``sh -c`` recipe lines went through ``/bin/sh``, and the
  oksh pass built the identical kernel steps successfully. ADR 0005 states
  that the kernel needs ``#!/bin/bash`` scripts; this configuration and
  these targets did not start one.
* **m4 is needed with bison.** bison starts ``m4 --gnu -I /usr/share/bison
  ...``, so a bison in ``curve/kernel-build`` also needs GNU m4, which is
  GPL-3.0-or-later and not named in ADR 0005. flex starts ``m4 -P``.
* **flex** is needed once, for the Kconfig lexer (``flex -o OUT -L FILE.l``).
* **headers_install needs rsync** (see below).
* **Everything else is a POSIX tool used with POSIX options or one of the
  extensions in the per-tool tables**: ``sed -E`` (1,025 calls), ``sed -n``
  (1,587), ``xargs`` without options (312), ``wc -c`` (415),
  ``find -maxdepth`` and ``-printf``, ``cmp -s`` (18),
  ``diff -I`` (4), ``head -n`` (42), ``gzip -n -f -9`` (1), and the binutils
  options listed in the summary.

Findings that need a decision
=============================

These items follow from the traces and need an architecture decision or a
check in the phase they affect. None of them was resolved here.

.. list-table::
   :header-rows: 1
   :widths: 22 40 38

   * - Item
     - Evidence
     - Decision or check
   * - rsync in ``headers_install``
     - ``make headers_install`` ran ``rsync -mrl --include='*/' --include='*\.h' --exclude='*' usr/include DEST`` (through ``sh -c``) and stopped with "command not found" because ``rsync`` is not in ``curve/base:phase0``. ``rsync`` is GPL-3.0-or-later. The kernel UAPI headers are an input to the C library build, so the step cannot be skipped.
     - Add ``rsync`` to ``curve/kernel-build`` under a new ADR that supersedes ADR 0005, or choose another way to produce the headers (for example, install them once in the kernel container and ship the result as a tarball). The audit did not read the kernel source to find out whether an alternative method exists.
   * - GNU m4 and flex next to bison in the kernel container
     - bison starts ``m4 --gnu -I /usr/share/bison ...``; flex starts ``m4 -P``. ADR 0005 names make, bison, and bash only.
     - A new ADR superseding ADR 0005 would list GNU m4 (GPL-3.0-or-later) and flex, or decide that Kconfig's generated sources are produced once and kept. Neither tool is shipped.
   * - bash was not needed
     - No ``#!/bin/bash`` script ran in any of the three passes, and the oksh pass built the same kernel steps.
     - Keep bash in ``curve/kernel-build`` as ADR 0005 allows (no new ADR needed), or test more configurations (``allmodconfig``, ``make rust``, ``make install``) before dropping it. Only ``x86_64_defconfig``, ``bzImage``, ``modules``, ``modules_install``, and ``headers_install`` were exercised.
   * - oksh needs an external ``printf``
     - oksh has no built-in ``printf``. 10,907 external ``printf`` processes ran in the oksh pass.
     - Phase 3 must ship ``printf`` in ``curio``, and it should be small and fast; alternatively give oksh a built-in. This is a requirement for ``curio``, not an open question.
   * - bc
     - The kernel starts ``bc`` 1,053 times with expressions on stdin. The ``bc`` in the image is 7.0.3, an implementation other than GNU bc. ``docs/license-policy.rst`` lists ``bc`` as a possible exception "if a permissive one is not sufficient"; the build succeeded with this ``bc``.
     - Verify the license of this ``bc`` in ``audit/license-verification.rst`` and add it to ``audit/components.rst``. If it passes, the ``bc`` exception is not needed.
   * - Other programs the kernel build starts
     - ``perl`` (one generator script), ``python3 -c "import lxml"`` (a probe), ``openssl``, ``pkg-config`` (``libcrypto``, ``libelf``), ``depmod``, ``getconf``.
     - Confirm that ``perl`` and Python fall under ADR 0006, and that ``libelf`` (elfutils) and ``kmod`` (``depmod``) in the kernel container have an acceptable license or an exception; they are not part of ADR 0005.
   * - GNU-only grammar of the Kconfig tools
     - bison is called with ``--defines=`` (long option) and ``-t -l -o``.
     - No action while bison stays in the kernel container; if byacc ever replaces it, check these four options.


Gaps and follow-up passes
=========================

* **Archive and patch tools.** Nothing here started ``tar``, ``xz``, ``bzip2``,
  ``zcat``, ``patch``, ``readlink``, ``realpath``, ``stat``, or ``tee``. Phase 2
  needs a pass over packages that unpack, patch, or compress while building
  (for example the LFS chapter 8 recipes) before replacing them.
* **sed -i, xargs -0, find -exec, cp -a, install -D.** None appeared. Packages that
  use them will show up in later passes; the harness is built for that.
* **Awk programs.** ``awk -f`` and ``gawk -f`` scripts (autoconf's generated
  ``subs.awk`` and ``defines.awk``, in-tree kernel scripts) are not in the
  logs. The way to test them is to run the same builds with onetrue-awk or
  ``curio`` awk as ``awk`` and ``gawk``, and see what fails.
* **make.** Makefile syntax cannot be traced. Build libarchive, curl, musl, and the
  kernel (the kernel stays on GNU make) with bmake and samurai to find
  what GNU make features their Makefiles need.
* **Other kernel configurations and targets.** See the bash decision above.
* **Compiler and linker options.** ``gcc``, ``as``, ``ld``, ``ar``, ``objcopy``, and
  friends are recorded, but whether LLVM's tools accept each of them is
  Phase 5 work.
* **Stdin.** ``bc`` expressions and other piped input are not recorded.

Re-running the audit
====================

The harness is POSIX sh and needs only Podman and ``scripts/config.sh``.
For a package, write a recipe next to the existing ones in
``scripts/trace/recipes/`` (set ``tarball``, ``dir``, and ``phases``, and
define one function per phase), put the verified tarball in an otherwise
empty directory, and run:

.. code-block:: sh

   scripts/trace/trace-container.sh -n NAME -r scripts/trace/recipes/NAME.sh \
       -d TARBALL_DIR -o OUT_DIR
   scripts/trace/trace-container.sh -S OKSH_TARBALL_DIR ...   # oksh as /bin/sh
   scripts/trace/trace-container.sh -a ...                    # discovery pass
   scripts/trace/summarize.sh OUT_DIR/NAME.*.log | sort

Logs named ``*.default.log`` hold only the harness's own start-up commands and
should be left out of ``summarize.sh``. ``scripts/trace/trace-run.sh``
runs any command under ``$PATH``-mode wrappers without a container;
it cannot see absolute-path calls.
