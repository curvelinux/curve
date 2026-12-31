.. SPDX-License-Identifier: 0BSD

==============================
Phase 1 verification
==============================

:Result: ``localhost/curve/base:phase1`` (image ID ``bb1675d767d4``)
:Rollback image: ``localhost/curve/base:phase1-shadow`` (image ID
   ``d2218817b485``)
:Parent: ``localhost/curve/base:phase0`` (image ID ``839f3199cb69``)
:Build files: ``containers/Containerfile.phase1``, ``scripts/phase1/``

Summary
=======

* All four Phase 1 replacements build from source, install into
  ``/opt/curve/bin`` and sit first in ``$PATH``.
* All six stress-test packages build in both passes. Every test suite that
  was run passes in both passes, with the same results as a Phase 0 (GNU
  only) baseline for flex, xz and libffi.
* The call logs show that ``makeinfo``, ``install-info``, ``msgfmt``,
  ``msgmerge`` and ``xgettext`` of the Phase 1 tools ran in the packages
  that use them, and that no removed GNU program was called in either pass.
* The removal image has no GNU texinfo, gettext tools, groff or man-db. No
  executable in it has an unresolved library, and the packages build from
  source in it with the same installed file lists as in the shadow image.
* ``msgc``'s ``msgfmt`` writes catalogs byte-identical to GNU ``msgfmt``
  for every test file it compiles (2947 of 2950; see `Catalog comparison`_).
  The catalogs of flex and xz are identical to the GNU baseline, and with
  ``-c`` both tools accept and reject the same files. The problems found
  on the way are recorded under `Problems found`_; all are fixed.
* ``curio`` answers to its own name and to ``which``.
* ``texforge`` is the stage 1 stand-in: the Info output of ``makeinfo`` is a
  stub, so the manuals built in these tests are stubs.

Sources and versions
====================

The local repositories were packed with ``git archive`` at their current
``HEAD`` (``scripts/phase1/make-context.sh``). The archives hold tracked
files only, with no ``.git`` directory.

.. list-table::
   :header-rows: 1
   :widths: 14 22 28 36

   * - Component
     - Version
     - Source
     - Commit or checksum
   * - texforge
     - 0.1.0, reports ``texi2any ... 7.2``
     - local repository ``texforge``, branch ``main``
     - ``d869123b159764a60e40907efb59c977f2014fc9``
   * - msgc
     - 0.1.0, reports ``0.26``
     - local repository ``msgc``, branch ``main``
     - ``cf69a993943daa89dbe5bf26cb5532c5f75ad8ab``
   * - curio
     - toybox 0.8.15 base (``which --version`` prints ``curio 0.8.15``)
     - local repository ``curio``, branch ``main``
     - ``84b48d5e8c6dbc79dac0150feb7986886c39b72d``
   * - mandoc
     - 1.14.6, the latest release on the project site
     - ``mandoc-1.14.6.tar.gz`` from the upstream snapshots directory
     - SHA-256
       ``8bf0d570f01e70a6e124884088870cbed7537f36328d512909eb10cd53179d9c``

The mandoc checksum equals the value in the ``mandoc-1.14.6.sha256`` file
published beside the tarball. It also equals the checksum of the tarball
downloaded earlier for the license verification (``audit/license-verification.rst``).
Upstream publishes no signature for the release, so the check is a
checksum against a file on the same server, plus the match with that
earlier independent download. ``make-context.sh`` and ``build-tools.sh``
both repeat the check.

The stress-test sources were checked as follows.

.. list-table::
   :header-rows: 1
   :widths: 18 52 30

   * - Package
     - Source
     - Check
   * - flex 2.6.4
     - ``flex-2.6.4.tar.gz`` in volume ``curve-sources``
     - md5 against the LFS 12.4 ``md5sums``, in every run
   * - xz 5.8.1
     - ``xz-5.8.1.tar.xz`` in volume ``curve-sources``
     - same
   * - libffi 3.5.2
     - ``libffi-3.5.2.tar.gz`` in volume ``curve-sources``
     - same
   * - libarchive 3.8.11
     - ``libarchive-3.8.11.tar.xz`` (previously verified)
     - SHA-256 ``a3dc0872b1b39da34dc18ef1b944f0f11ffd37425d70ae04be679279f1cf43d2``
   * - curl 8.23.0
     - ``curl-8.23.0.tar.xz`` (previously verified)
     - SHA-256 ``8dadd7d2536a314f982ad05a651b713f426bf7d02cc2c76cffb9796f2218e6c5``
   * - musl 1.2.6
     - ``musl-1.2.6.tar.gz`` (previously verified)
     - SHA-256 ``d585fd3b613c66151fc3249e8ed44f77020cb5e6c1e635a616d3f9f82460512a``

Method
======

Images
------

``containers/Containerfile.phase1`` has three stages.

``build``
    Compiles texforge, msgc, mandoc and curio in a throwaway stage from
    ``phase0`` (``scripts/phase1/build-tools.sh``) and runs the test suite of
    texforge, msgc and mandoc. Only ``/stage`` leaves the stage. The tools
    are built with ``-ffile-prefix-map``.
``shadow``
    Copies ``/stage`` into ``phase0``, puts ``/opt/curve/bin`` first in
    ``PATH`` and indexes the man pages with ``makewhatis``. The result is
    ``phase1-shadow``. The GNU tools are still installed under it.
``removal``
    Removes the GNU components (``scripts/phase1/remove-gnu.sh``). The
    result is ``phase1``.

The image builds run without network access under the limits of
``scripts/config.sh``.

Test passes
-----------

``scripts/phase1/run-pass.sh`` runs each package in its own container
(``curve-phase1-<pass>-<package>``) from the image under test, again with the
limits of ``scripts/config.sh``. The sources are mounted read-only, and
nothing from them runs on the host.

* Each package is built in phases (``prepare``, ``configure``, ``build``,
  ``check``, ``install`` into a ``DESTDIR``). The ``check`` phase never stops
  a run.
* ``scripts/trace/mkwrappers.sh`` writes PATH wrappers for the tools in
  ``scripts/phase1/tools.list``: the Phase 1 tools, the GNU tools they
  replace, and the GNU tools that have no replacement. A wrapper logs the
  call (tool, directory, arguments) and runs the first match on the image's
  ``PATH``. The resolved target of every wrapper is recorded.
* libarchive, curl and musl use the recipes in ``scripts/trace/recipes/``.
* A baseline run of flex, xz and libffi in ``phase0`` (GNU only, same
  recipes) gives the reference results.

Forcing the documentation and translation steps
-----------------------------------------------

The ``prepare`` phase of flex, xz and libffi touches every ``.texi`` file, so
that ``makeinfo`` must run. For flex and xz it also touches the ``.po`` files.
Touching ``.po`` files was not enough: both tarballs ship compiled ``.gmo``
catalogs, and the package Makefiles build catalogs only on request, so a
first run completed without calling ``msgfmt`` for the catalogs. The recipes
now delete the shipped ``.gmo`` files and run ``make -C po update-gmo`` after
``make``. Each catalog is then built by
``msgmerge --for-msgfmt`` followed by ``msgfmt -c --statistics --verbose``.

flex is built with ``--enable-nls``. The bundled ``src/gettext.h`` is
replaced by ``/opt/curve/share/msgc/gettext.h`` in the build tree (SHA-256
``6c889307b65f4816459c16990ce8eb18bf49dd509a9b26ae72ec105e8799cbae``), and
flex compiles and passes its test suite against it. xz is built with
``--enable-nls --disable-scripts``.

Results per package and pass
============================

The baseline column is the Phase 0 image with GNU tools only.

.. list-table::
   :header-rows: 1
   :widths: 14 12 10 22 42

   * - Package
     - Pass
     - Build
     - Test suite
     - Phase 1 tools run (calls)
   * - flex 2.6.4
     - baseline
     - pass
     - 114 of 114
     - GNU: ``msgfmt`` 27, ``msgmerge`` 1, ``xgettext`` 3, ``makeinfo`` 2,
       ``install-info`` 2
   * - flex 2.6.4
     - shadow
     - pass
     - 114 of 114
     - ``msgfmt`` 27, ``msgmerge`` 1, ``xgettext`` 3, ``makeinfo`` 2,
       ``install-info`` 2
   * - flex 2.6.4
     - removal
     - pass
     - 114 of 114
     - same as shadow
   * - xz 5.8.1
     - baseline
     - pass
     - 18 of 18
     - GNU: ``msgfmt`` 28, ``msgmerge`` 27, ``xgettext`` 3
   * - xz 5.8.1
     - shadow
     - pass
     - 18 of 18
     - ``msgfmt`` 28, ``msgmerge`` 27, ``xgettext`` 3
   * - xz 5.8.1
     - removal
     - pass
     - 18 of 18
     - same as shadow
   * - libffi 3.5.2
     - baseline
     - pass
     - 2460 expected passes, no failures
     - GNU: ``makeinfo`` 2, ``install-info`` 2
   * - libffi 3.5.2
     - shadow
     - pass
     - 2460 expected passes, no failures
     - ``makeinfo`` 2, ``install-info`` 2
   * - libffi 3.5.2
     - removal
     - pass
     - 2460 expected passes, no failures
     - same as shadow
   * - libarchive 3.8.11
     - shadow
     - pass
     - 5 of 5 test programs
     - none used (``pkg-config``, which is ``pkgconf``: 19 calls)
   * - libarchive 3.8.11
     - removal
     - pass
     - 5 of 5 test programs
     - same as shadow
   * - curl 8.23.0
     - shadow
     - pass
     - not run (the suite starts servers and runs for a long time)
     - none used (``pkg-config`` 8 calls)
   * - curl 8.23.0
     - removal
     - pass
     - not run
     - same as shadow
   * - musl 1.2.6
     - shadow
     - pass
     - no test suite
     - none used
   * - musl 1.2.6
     - removal
     - pass
     - no test suite
     - none used

The installed file lists (``find DESTDIR -type f -o -type l``) are identical
in the shadow and removal passes for all six packages: flex 38 files, xz
153, libffi 13, libarchive 56, curl 550, musl 235. The lists for flex, xz and
libffi equal the baseline lists, with one exception: the baseline flex also
installs ``flex.info-1`` and ``flex.info-2`` because GNU ``makeinfo`` splits
the real manual. The Info output of texforge is a single stub file.

Proof that the Phase 1 tools ran
================================

* In both passes, the wrapper for each of ``makeinfo``, ``texi2any``,
  ``install-info``, ``msgfmt``, ``msgmerge``, ``xgettext``, ``msginit``,
  ``msgcat``, ``msgunfmt``, ``man``, ``mandoc``, ``soelim`` and ``which``
  resolves to ``/opt/curve/bin/<tool>``. While GNU copies of ``makeinfo``,
  ``install-info``, ``msgfmt``, ``msgmerge``, ``xgettext`` and ``man`` were
  still installed in ``/usr/bin`` (shadow pass), none of them was reached.
* The logs of the two passes show no call to any GNU-only program in the
  wrapper list (``info``, ``texindex``, ``texi2dvi``, ``gettext``,
  ``ngettext``, ``groff``, ``nroff``, ``tbl`` and the rest). The only tools
  called are the ones in the table above, plus ``file`` (1 call per
  package) and ``pkg-config``.
* The call counts of the shadow and removal passes equal those of the GNU
  baseline for every tool, so the Phase 1 tools were called exactly where the
  GNU tools were.
* ``makeinfo --version`` prints ``texi2any (texforge 0.1.0,
  texinfo-compatible) 7.2``. ``msgfmt --version`` prints ``msgfmt (msgc,
  gettext-compatible) 0.26``.
* The artifacts differ in the way the tools are known to differ. The
  ``doc/flex.info`` of the shadow and removal builds is a 657-byte stub, and
  the baseline file is 10454 bytes plus two split parts of 323302 and 26964
  bytes. The ``doc/libffi.info`` is 690 bytes against 40391 bytes. The
  catalogs differ from the baseline in the way described under
  `Catalog comparison`_.
* The ``install-info`` calls of flex and libffi wrote the stub manuals into
  the ``DESTDIR`` Info directory; the ``dir`` file is checked below.

Catalog comparison
==================

``scripts/phase1/mo-compare.sh`` compiles every ``.po`` file of 28 LFS
source packages (25 of them contain ``.po`` files; 2950 files in all) with GNU ``msgfmt`` and with ``msgc``'s
``msgfmt`` in the shadow image and compares the bytes.

.. list-table::
   :header-rows: 1
   :widths: 42 14 44

   * - Variant
     - Files
     - Result
   * - ``msgfmt -o OUT FILE.po``, both tools
     - 2950
     - 2947 byte-identical, 0 different, 3 without output
   * - the same with ``-c --statistics``
     - 2950
     - 2946 byte-identical, 0 different, 4 without output. GNU rejects 17
       files and ``msgc`` the same 17; the exit status agrees for every
       file.
   * - GNU on the original file, ``msgc`` on a copy without the
       ``POT-Creation-Date`` header line
     - 2950
     - 2947 byte-identical, 0 different, 3 without output

Every catalog that both tools write is byte-identical, including the 158
catalogs that use ``<PRI...>`` macros and the Big5 catalog of texinfo. The
messages on standard error are identical without ``-c``. With ``-c`` they
differ for 61 files; in each of them the file and line locations and the
error counts are the same, and only the wording, which is ``msgc``'s own,
differs.

The catalogs of flex (23) and xz (25) built through the full ``msgmerge``
and ``msgfmt`` pipeline are byte-identical to the GNU baseline catalogs, in
both passes.

The first run of this verification, with ``msgc`` at ``5e11e53``, found
1730 of 2950 files byte-identical (2788 without the ``POT-Creation-Date``
line). The fixes for B1, B2 and B3 account for the change. The second run,
with ``msgc`` at ``2324812``, had the same catalogs as now but disagreed
with GNU on the exit status of 46 files (B4 to B7).

mandoc and man
==============

``scripts/phase1/check-image.sh`` renders all pages of ``/usr/share/man/man*``
with ``mandoc -T utf8 -W warning`` in each image.

.. list-table::
   :header-rows: 1
   :widths: 46 14 14

   * - mandoc exit status
     - Shadow
     - Removal
   * - pages checked
     - 13386
     - 13274
   * - 0 or 1 (clean, style)
     - 9136
     - 9125
   * - 2 (warnings)
     - 1725
     - 1689
   * - 3 (errors, output still produced)
     - 1911
     - 1903
   * - 4 (unsupported request, output still produced)
     - 614
     - 557
   * - 5 or more (fatal)
     - 0
     - 0
   * - empty output
     - 0
     - 0

Every page renders. The statuses 3 and 4 come from constructs that mandoc
does not support or that are groff extensions: ``.mso`` and similar requests
(``skipping insecure request``), unknown macros such as ``.PU``,
``ignoring macro in table`` and ``.do``, and ``.so`` of pages without a
suffix. The 112 pages fewer in the removal image are the pages of the removed
packages.

``man`` is ``/opt/curve/bin/man`` in both images (a link to ``mandoc``).
In both images these work: ``man ls``, ``man 3 printf``, ``man 2 open``,
``man 5 passwd``, ``man 8 ldconfig``, ``man 1 flex``, ``man aclocal`` (a page
that is a ``.so`` pointer), ``man cal`` (a page that uses ``.mso``),
``man 1 mandoc``, ``man 1 msgfmt``, ``man 1 makeinfo``,
``man 1 install-info``, ``man -w ls``, ``man -w 3 printf``,
``man -k '^printf'``, ``apropos -s 1 flex`` and ``whatis ls``.
``man nonexistent-page`` exits with status 5 and prints
``No entry for nonexistent-page in the manual``.

In the shadow image the ``msgfmt(1)`` page shown is the GNU one, because
``/usr/share/man`` comes before ``/opt/curve/share/man`` in the default
manual path. In the removal image the page of ``msgc`` is shown. Four man
pages of ``msgc`` (``msgfmt.1``, ``msgmerge.1``, ``msgunfmt.1``,
``xgettext.1``) produce mandoc warnings of status 2 (``unusual Xr order``,
``skipping paragraph macro: Pp before Bl``). The pages render.

The ``makewhatis`` index is built in the image for ``/usr/share/man`` and
``/opt/curve/share/man``.

install-info and the Info directory
===================================

For each image the check copies all 63 manuals of ``/usr/share/info`` to a
temporary directory and registers every one with texforge's
``install-info``.

* All 63 registrations succeed. The resulting ``dir`` file has a menu
  header and no malformed entry. In the shadow image it has 2700 entries;
  the entries (name and target) are identical to those of the ``dir`` file the
  GNU ``install-info`` wrote in Phase 0. Wrapping and padding of the
  descriptions differ.
* ``install-info --delete flex.info dir`` removes one entry, registering it
  again restores it, and registering it twice adds no duplicate.
* In the shadow image the GNU ``info`` program reads the new ``dir`` file and
  lists its menu.
* In the removal image ``/usr/share/info/dir`` was rebuilt with texforge's
  ``install-info`` and has 2661 entries. They match a fresh build exactly.
  The 39 entries fewer than in the shadow image are the manuals of the removed
  packages.

which
=====

``/opt/curve/bin/curio`` is the binary built by ``make defconfig`` and
``make``. ``/opt/curve/bin/which`` is a symbolic link to it. In both images
``which sh`` prints ``/usr/bin/sh``, ``which -a sh ls`` prints both, a missing
name prints nothing and exits with status 1, and ``which`` without an
argument exits with status 1. ``which makeinfo msgfmt man`` prints the
``/opt/curve/bin`` paths. ``curio which sh`` prints ``/usr/bin/sh``, and
``which --version`` prints ``curio 0.8.15``. The
``make tests`` suite of ``curio`` runs 57 passing tests and then fails on
``chattr immutable``, which stops the suite. The suite has no ``which``
test.

debugedit
=========

``debugedit`` is not in ``phase0`` or in either Phase 1 image: ``command -v
debugedit`` finds nothing, no file named ``debugedit*`` exists on the root
filesystem, and no executable or file under ``/usr/bin``, ``/usr/sbin``,
``/usr/libexec`` or ``/etc`` mentions it. ``file`` 5.46 and ``pkgconf`` 2.5.1
are unchanged.

GNU components removed
======================

``scripts/phase1/gen-manifests.sh`` builds each package from its LFS tarball
into a ``DESTDIR`` with the book's options and records the installed paths in
``scripts/phase1/manifests/``. ``remove-gnu.sh`` deletes those paths, then
the directories they leave empty, rebuilds ``/usr/share/info/dir`` and
re-indexes the man pages.

.. list-table::
   :header-rows: 1
   :widths: 14 14 72

   * - Package
     - Files removed
     - Programs removed
   * - texinfo 7.2
     - 593
     - ``info``, ``infokey``, ``install-info``, ``makeinfo``, ``texi2any``,
       ``texindex``, ``texi2dvi``, ``texi2pdf``, ``pdftexi2dvi``,
       ``pod2texi``; ``/usr/lib/texi2any``, ``/usr/share/texi2any``,
       ``/usr/share/texinfo``, ``/usr/share/texmf``, the manuals and man
       pages. ``install-info``, ``makeinfo`` and ``texi2any`` are then
       provided by texforge
   * - gettext 0.26
     - 2482
     - ``autopoint``, ``envsubst``, ``gettext``, ``gettext.sh``,
       ``gettextize``, ``msgattrib``, ``msgcat``, ``msgcmp``, ``msgcomm``,
       ``msgconv``, ``msgen``, ``msgexec``, ``msgfilter``, ``msgfmt``,
       ``msggrep``, ``msginit``, ``msgmerge``, ``msgunfmt``, ``msguniq``,
       ``ngettext``, ``printf_gettext``, ``printf_ngettext``,
       ``recode-sr-latin``, ``xgettext``; ``/usr/libexec/gettext``,
       ``/usr/share/gettext*``, ``/usr/share/aclocal/nls.m4``, the
       translations of gettext itself, the documentation and man pages
   * - groff 1.23.0
     - 597
     - ``addftinfo``, ``afmtodit``, ``chem``, ``eqn``, ``eqn2graph``,
       ``gdiffmk``, ``glilypond``, ``gperl``, ``gpinyin``, ``grap2graph``,
       ``grn``, ``grodvi``, ``groff``, ``grog``, ``grolbp``, ``grolj4``,
       ``gropdf``, ``grops``, ``grotty``, ``hpftodit``, ``indxbib``,
       ``lkbib``, ``lookbib``, ``mmroff``, ``neqn``, ``nroff``, ``pdfmom``,
       ``pdfroff``, ``pfbtops``, ``pic``, ``pic2graph``, ``post-grohtml``,
       ``pre-grohtml``, ``preconv``, ``refer``, ``soelim``, ``tbl``,
       ``tfmtodit``, ``troff``, and the macro and font trees
   * - man-db 2.13.1
     - 105
     - ``accessdb``, ``apropos``, ``catman``, ``lexgrog``, ``man``,
       ``man-recode``, ``mandb``, ``manpath``, ``whatis``,
       ``/usr/libexec/man-db`` (``globbing``, ``manconv``, ``zsoelim``),
       ``/usr/lib/man-db``, ``/etc/man_db.conf``

The GNU ``apropos``, ``man``, ``soelim`` and ``whatis`` names are served by
mandoc after the removal. The root filesystem shrinks from 1,541,920 KiB
(shadow) to 1,467,992 KiB.

Kept on purpose
---------------

* gettext's libraries and headers: ``libasprintf``, ``libgettextlib``,
  ``libgettextpo``, ``libgettextsrc``, ``libtextstyle``,
  ``preloadable_libintl.so``, ``/usr/include/autosprintf.h``,
  ``gettext-po.h`` and ``textstyle.h``. glibc's ``libintl`` is untouched.
* ``/usr/share/info/dir`` (rebuilt) and the manuals of other packages.

Verification of the removal
---------------------------

``scripts/phase1/check-removal.sh`` runs in the removal image.

* ``command -v`` finds every removed name nowhere. The Phase 1 replacements
  (``makeinfo``, ``texi2any``, ``install-info``, ``msgfmt``, ``msgmerge``,
  ``xgettext``, ``msginit``, ``msgcat``, ``msgunfmt``, ``soelim``, ``man``,
  ``apropos``, ``whatis``) resolve to ``/opt/curve/bin``. No name resolves
  anywhere else.
* No file named after a removed program exists outside ``/opt/curve``, and no
  groff, gettext, texinfo or man-db directory is left.
* The only dangling symbolic link is ``/var/lock``, which already dangles in
  ``phase0`` (its target ``/run/lock`` is created at run time).
* The dynamic libraries of every executable in ``/usr/bin``, ``/usr/sbin``
  and ``/opt/curve/bin`` resolve.
* Text files that still name a removed program (51 files) are optional
  paths of other software. None of them runs in a build of the six packages.

  * ``automake`` and its ``am`` fragments name ``texi2dvi`` and ``texi2pdf``
    (only for ``make dvi`` and ``make pdf``). It also names ``makeinfo`` and
    ``install-info``, which Phase 1 provides.
  * ``autoreconf`` names ``autopoint`` and ``gettextize``. They run only for
    projects that use the gettext autoconf macros.
  * ``pod2man``, ``pod2text`` and the Perl modules ``Pod::Man``,
    ``Pod::Perldoc`` name ``groff`` and ``nroff`` as optional formatters.
    ``pod2man``, ``pod2text``, ``automake --version``, ``autoreconf
    --version`` and ``intltool-update --version`` run in the removal image.
  * Python's ``gettext``, ``argparse``, ``optparse`` and ``jinja2`` use the
    word ``ngettext`` for a Python function.
  * ``intltool-update`` and ``intltool-extract`` name ``msgmerge``,
    ``xgettext`` and ``msgfmt``, which Phase 1 provides. ``msgmerge`` and
    ``xgettext`` are stand-ins.
* ``libtextstyle`` is needed by ``bison``. ``libgettextlib``,
  ``libgettextsrc``, ``libasprintf`` and ``libgettextpo`` are not linked by
  any other file in the image; ``libgettextsrc`` needs ``libgettextlib`` and
  ``libtextstyle``.

Images
======

.. list-table::
   :header-rows: 1
   :widths: 38 20 20 22

   * - Tag
     - Image ID
     - Image size
     - Root filesystem (``du -sx /``)
   * - ``localhost/curve/base:phase0``
     - ``839f3199cb69``
     - 7,718,712,121 bytes
     - 1,538,592 KiB
   * - ``localhost/curve/base:phase1-shadow``
     - ``bfc36dd40172``
     - 7,722,045,354 bytes
     - 1,541,920 KiB
   * - ``localhost/curve/base:phase1``
     - ``a31457c9043f``
     - 7,723,654,194 bytes
     - 1,467,992 KiB

The image sizes are cumulative layer sizes. The removal stage deletes files in
a new layer, so the removed files still count towards the size of
``phase1`` (the same effect as in ``audit/phase0-build.rst``). Flattening the
image would reclaim the space.

Problems found
==============

Each problem lists the tool, the reproducer, the expected result and the
actual result. The first run of this verification found B1 to B5 and C1.
B1, B2, B3 and C1 are fixed (``msgc`` commit ``4ac5d0e``, ``curio`` commit
``3327e481``). The second run found B6 and B7. B4 to B7 are fixed in
``msgc`` commit ``bfcaa79``, and the third run confirms it. The entries
record what was found.
``scripts/phase1/bug-repros.sh`` runs the reproducers in the shadow image,
where both ``msgfmt`` programs are present.

msgc
----

B1. ``msgfmt`` keeps the ``POT-Creation-Date`` header line (fixed)
    Reproducer: compile a catalog whose header has a ``POT-Creation-Date``
    line (``msgfmt -o x.mo x.po``). Expected: the catalog's header does not
    contain the line (GNU ``msgfmt`` leaves it out). Actual: the line is kept,
    and the file differs from the GNU file from byte 45 on. Effect: 1058 of
    2950 test catalogs differ in bytes only for this reason; a further 158
    differ because of B2. Translations are
    unaffected. The line also makes catalogs depend on the template date.

B2. ``msgfmt`` does not expand ``<PRI...>`` macros (fixed)
    Reproducer: a ``c-format`` entry with ``msgid "n=%<PRIu32>"`` and
    ``msgid "m=%<PRIuMAX>"``. Expected (GNU): the catalog also holds
    ``n=%u``, ``m=%lu`` and ``m=%llu``. Actual: only the literal ``%<PRI...>``
    ids are written. Effect: a program that calls ``gettext("n=%u")`` does
    not find its translation at run time. 158 of the test catalogs use these
    macros (xz, tar, findutils, diffutils, binutils, util-linux among them).
    This is a known gap in ``msgc/docs/design.rst``. Builds are unaffected, but
    the translations of those messages are lost.

B3. ``msgfmt`` reads the second byte 0x5C of a Big5 character as a backslash (fixed)
    Reproducer: a catalog with ``charset=BIG5`` and ``msgstr "\245\134"``
    (the character whose second byte is 0x5C), or the obsolete entries of
    ``texinfo-7.2/po/zh_TW.po``. Expected: exit status 0. Actual: exit
    status 1 with ``end-of-line within string`` (``invalid control sequence``
    for ``zh_TW.po``). The same applies to other double-byte charsets whose
    trail bytes include 0x5C.

B4. ``msgfmt -c`` is stricter than GNU for plural entries (fixed)
    Reproducer: a header without ``Plural-Forms`` and a plural entry that is
    fuzzy or has empty ``msgstr[n]``, then ``msgfmt -c``. Expected: exit
    status 0 with warnings (GNU). Actual: exit status 1 with ``the catalog has
    plural forms... but the header has no "plural=EXPRESSION" attribute``.
    This matches a documented approximation (``msgc/docs/design.rst``). With
    ``-c``, GNU accepts and ``msgc`` rejects 28 of the test catalogs for
    this reason (for example ``bash-5.3/po/af.po`` and
    ``coreutils-9.7/po/gl.po``). The flex and xz builds are unaffected.

B5. ``msgfmt -c`` does not check non-``c-format`` format types (fixed)
    Reproducer: ``#, gcc-internal-format`` with ``msgid "limit %u at %C"``
    and ``msgstr "at %2$C (max %1$u)"``. Expected (GNU): exit status 1.
    Actual: exit status 0. This is the documented gap that only ``c-format``
    is checked. With ``-c``, GNU rejects and ``msgc`` accepts 11 of the test
    catalogs (10 from GCC, 1 from gawk).

B6. ``msgfmt`` rejects non-ASCII text in a catalog without a header (fixed)
    Reproducer: ``gettext-0.26/gettext-tools/tests/testdata/xg-po-4.po``, a
    catalog with no header entry and one untranslated entry whose ``msgid``
    holds non-ASCII bytes. Expected (GNU): exit status 0, no messages to
    write. Actual: exit status 1 with ``non-ASCII text but the header entry
    has no charset``. The file is test input for ``xgettext``, not a
    shipped catalog.

B7. ``msgfmt -c`` compares the conversion letters of ``<PRI...>`` macros (fixed)
    Reproducer: ``#, c-format`` with ``msgid "from %<PRIu64>"`` and
    ``msgstr "od %<PRIx64>"`` (``binutils-2.45/bfd/po/sr.po``). Expected
    (GNU): accepted, because both take the same argument type, as ``%u``
    and ``%x`` do. Actual: ``format specifications differ for argument 1``
    and exit status 1. With ``-c``, GNU accepts and ``msgc`` rejects 6
    binutils catalogs for this reason. Without ``-c`` the catalogs are
    byte-identical.

curio
-----

C1. The binary answers only to the names of its applets (fixed)
    Reproducer: ``curio which sh`` after installing the binary as
    ``/opt/curve/bin/curio``. Expected: ``/usr/bin/sh``. Actual in the first
    run: ``toybox: Unknown command curio (see "toybox --help")``, exit
    status 127, because the multicall name was still ``toybox``. In the
    second run ``curio which sh`` prints ``/usr/bin/sh`` and
    ``which --version`` prints ``curio 0.8.15``.

``make tests`` has no ``which`` test and stops at the first failure,
``chattr immutable``, which needs a file attribute that the rootless
container cannot set (not related to ``which``).

texforge
--------

T1. ``makeinfo`` writes stub manuals
    This is the documented stage 1 scope, not a defect. Reproducer: build
    flex or libffi with the ``.texi`` files touched. Expected from a
    converter: a full Info manual that is split when large. Actual: a 657-byte
    (flex) and a 690-byte (libffi) stub. No build failed because of it, but no
    Phase 1 image holds a readable manual for software built with
    texforge. ``install-info`` has no problem.

mandoc
------

No defect was found. mandoc 1.14.6 does not support some groff extensions
(see `mandoc and man`_); the pages still render.

Build notes
-----------

* The tarballs of flex and xz ship compiled catalogs, so a build with
  touched ``.po`` files did not call ``msgfmt`` until the ``.gmo`` files were
  deleted and ``make -C po update-gmo`` ran (see `Forcing the documentation
  and translation steps`_). The first, incomplete runs were discarded.
* The ``libffi`` recipe uses ``--with-gcc-arch=x86-64`` instead of the book's
  ``native`` so that the result does not depend on the build CPU.

Decisions needed
================

* **GNU programs without a replacement.** The removal image no longer has
  ``envsubst``, ``msgattrib``, ``msgcmp``,
  ``msgcomm``, ``msgconv``, ``msgen``, ``msgexec``, ``msgfilter``,
  ``msggrep``, ``msguniq``, ``recode-sr-latin``, ``gettextize``,
  ``autopoint``, the Info reader ``info`` and ``infokey``, ``texindex``,
  ``texi2dvi`` and ``texi2pdf``, ``nroff`` and the rest of groff, and
  man-db's ``manpath``, ``mandb``, ``lexgrog`` and ``catman``. Whether any of
  them needs a stand-in is not decided. Nothing in the stress builds called
  them.
* **Remaining gettext libraries.** The tools are gone but
  ``libgettextlib``, ``libgettextsrc``, ``libasprintf`` and
  ``libgettextpo`` (GPL and LGPL libraries) stay. Only ``libtextstyle`` is
  used (by ``bison``). The license policy would be met by removing the
  others in a later phase; this needs a decision.
* **Real Texinfo output.** A converter that produces real Info files is not
  part of stage 1. The docs of packages built in Phase 1 are stubs.
* **Aclocal macro.** ``/usr/share/aclocal/nls.m4`` was removed with gettext.
  Projects that run ``autoreconf`` with gettext macros need it.

Rebuild with the mandoc patch
=============================

The images were rebuilt after the local mandoc patch (ADR 0028,
``scripts/phase3/patches/mandoc/``) was added to the Phase 1 build. The
earlier images are kept as ``phase1-prev`` (``a31457c9043f``) and
``phase1-shadow-prev`` (``bfc36dd40172``).

* The new images are ``phase1`` ``bb1675d767d4`` and ``phase1-shadow``
  ``d2218817b485``. The mandoc patch applies, and ``make regress`` of mandoc,
  ``make check`` of texforge and msgc exit 0.
* Against the earlier images only ``/opt/curve/bin/curio`` (the build packs
  the curio HEAD, now ``26437f89``), ``/opt/curve/bin/mandoc`` and the
  ``/etc/hosts`` and ``/etc/hostname`` files that the container runtime
  writes differ.
* Because the curio input changed, the catalog comparison was repeated: 2947
  of 2950 catalogs are identical in the plain and the no-POT-header variant,
  2946 with ``-c``, and no catalog differs, as in `Catalog comparison`_.
* ``man -w NAME`` prints the page that ``man NAME`` shows; ``man -a -w``
  still lists every match.

Reproducing the result
======================

From the repository root, with ``localhost/curve/base:phase0`` and the
volume ``curve-sources`` present:

.. code-block:: sh

   scripts/phase1/make-context.sh CTX MANDOC_DIR
   scripts/phase1/build-images.sh CTX MANDOC_DIR shadow
   scripts/phase1/run-pass.sh shadow localhost/curve/base:phase1-shadow OUT STRESS_SRC
   scripts/phase1/run-mo-compare.sh OUT/shadow
   scripts/phase1/build-images.sh CTX MANDOC_DIR removal
   scripts/phase1/run-pass.sh removal localhost/curve/base:phase1 OUT STRESS_SRC
   scripts/phase1/run-pass.sh baseline localhost/curve/base:phase0 OUT STRESS_SRC flex xz libffi

``MANDOC_DIR`` holds ``mandoc-1.14.6.tar.gz`` and ``mandoc-1.14.6.sha256``,
and ``STRESS_SRC`` holds the verified libarchive, curl and musl tarballs.
``scripts/phase1/gen-manifests.sh`` regenerates the removal manifests, and
``scripts/phase1/curio-tests.sh`` and ``scripts/phase1/bug-repros.sh`` run the
curio test suite and the reproducers above.
