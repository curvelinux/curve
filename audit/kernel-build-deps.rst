.. SPDX-License-Identifier: 0BSD

=====================================
Kernel build: copyleft tool inventory
=====================================

:Status: Phase 0 research result
:Subject: Linux 7.3.6, ``x86_64_defconfig``, then ``bzImage`` and ``modules``
:Image: ``localhost/curve/base:phase0`` (GCC 15.2.0, GNU m4 1.4.20, GNU bison
        3.8.2, flex 2.6.4, elfutils libelf 0.193, GNU binutils 2.45)
:Method: Black-box tracing and experiments in rootless Podman containers.
         No GNU m4, bison, or elfutils source, and no Linux kernel Makefile,
         script, or tool source, was opened, read, searched, or quoted.

Purpose
=======

ADR 0005 allows GNU make, bison, and bash in the kernel build container.
Tracing the kernel build (``audit/gnu-flags.rst``) showed two more copyleft
programs in the build: GNU m4, which bison and flex call, and libelf from
elfutils, which the kernel's ``objtool`` links. This document records which
of these the build needs, which permissively licensed replacements work, and
what each replacement lacks. It also lists the decisions that follow.

Summary
=======

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Question
     - Result
   * - How often does the kernel build call m4?
     - Twice, both during ``make x86_64_defconfig``: ``m4 -P`` from flex and
       ``m4 --gnu -I ...`` from bison. The ``bzImage``, ``modules``,
       ``modules_install``, and ``headers_install`` steps never call it.
   * - Does OpenBSD m4 replace GNU m4 for flex?
     - Yes, unmodified. The generated kconfig and ``genksyms`` lexers are
       byte-identical to those made with GNU m4.
   * - Does OpenBSD m4 replace GNU m4 for bison?
     - Not as is, and not with a wrapper alone. It needs three source
       fixes (about 70 changed lines of C) plus a wrapper that maps
       ``--gnu`` to ``-g`` and defines ``__gnu__``. With both, the kernel
       build succeeds and ``vmlinux`` and ``bzImage`` are byte-identical to
       the GNU build.
   * - Can byacc replace bison for the kernel?
     - Yes for both grammars the build uses (the kconfig parser, and the
       ``genksyms`` parser when ``CONFIG_MODVERSIONS`` is on), through a
       small ``bison`` front end that maps four options and adds one
       declaration to one generated header. With byacc, bison and its m4
       dependency leave the kernel build.
   * - Which libelf functions does the kernel need?
     - 25, all imported by ``objtool``; no other host tool in the build
       links libelf. ``objtool`` reads and rewrites relocatable objects.
   * - Is ELFIO usable as libelf?
     - Not directly: it is a header-only C++17 library with a different API
       and no extended section index support. A libelf-compatible C shim
       on top of it is feasible but is new code (estimate in
       `ELFIO assessment`_), and it would add C++ as an implementation
       language (ADR 0002).
   * - Is there a permissive libelf already?
     - Yes: elftoolchain's libelf (BSD-2-Clause, 10.5 thousand lines of C
       and m4). With a three-line change, ``objtool`` built against it
       produced a byte-identical ``vmlinux`` and ``bzImage``.
   * - What does objtool need besides libelf?
     - ``libopcodes`` from GNU binutils (GPL) is linked when its headers
       exist, for an optional disassembler. Without those headers the
       build does not use it.

Method
======

Every build ran in a throw-away rootless Podman container created from
``localhost/curve/base:phase0`` with the limits from ``scripts/config.sh``
(8 CPUs, 12 GiB of memory and swap, ``nice -n 19``, ``make -j8``). Container
names start with ``curve-m4elf-``. Sources were downloaded to separate
directories and were built and run only inside containers.

* The kernel tarball is the one verified for ``audit/gnu-flags.rst``.
* ``KBUILD_BUILD_TIMESTAMP``, ``KBUILD_BUILD_USER``, and
  ``KBUILD_BUILD_HOST`` were fixed so that two builds can be compared by
  hash.
* Where GNU m4 was removed, ``/usr/bin/m4`` was deleted in the container,
  and a search of the whole filesystem found no remaining file named ``m4``
  or ``gnum4``. The same check was made for ``bison``, ``yacc``, elfutils
  libelf, and the binutils development files in the combined runs.
* GNU m4 1.4.20 was used as a black-box oracle: small m4 programs written
  for this research were run through it and through OpenBSD m4, and the
  outputs were compared. Bison's own skeleton files were passed to m4 by
  bison but were not read.
* The libelf imports come from the symbol table of the compiled ``objtool``
  (``readelf --dyn-syms``) and from a run-time interposer (a small shared
  object, written for this research against the elftoolchain headers, that
  counts calls). Library behaviour was taken from the elftoolchain manual
  pages and from observed results.

Copyleft tools in the kernel build
==================================

.. list-table::
   :header-rows: 1
   :widths: 14 20 66

   * - Tool
     - License
     - Use in the build
   * - GNU make, bash
     - GPL-3.0-or-later
     - Covered by ADR 0005.
   * - GNU bison
     - GPL-3.0-or-later WITH Bison-exception-2.2
     - One call in ``make x86_64_defconfig`` (``scripts/kconfig/parser.y``).
       With ``CONFIG_MODVERSIONS=y`` a second call builds ``genksyms``
       (``scripts/genksyms/parse.y``). Covered by ADR 0005.
   * - GNU m4
     - GPL-3.0-or-later
     - Called by bison (``m4 --gnu -I /usr/share/bison
       /usr/share/bison/m4sugar/m4sugar.m4 -
       /usr/share/bison/skeletons/bison.m4
       /usr/share/bison/skeletons/c-skel.m4``) and by flex (``m4 -P``). Not
       covered by an ADR.
   * - elfutils libelf
     - LGPL-3.0-or-later or GPL-2.0-or-later
     - Linked into ``tools/objtool/objtool`` (``-lelf``). Not covered by an
       ADR.
   * - GNU binutils ``libopcodes``
     - GPL-3.0-or-later
     - Linked into ``objtool`` when ``bfd.h`` and ``dis-asm.h`` are
       installed (``-lopcodes``). Not covered by an ADR.

The trace logs in ``audit/gnu-flags.rst`` show these m4 calls and no others:

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Step
     - Caller
     - Command line
   * - ``make x86_64_defconfig``
     - flex, ``-oscripts/kconfig/lexer.lex.c -L``
     - ``m4 -P``
   * - ``make x86_64_defconfig``
     - bison, ``-o ... --defines=... -t -l scripts/kconfig/parser.y``
     - ``m4 --gnu -I /usr/share/bison m4sugar.m4 - bison.m4 c-skel.m4``
   * - ``make -j8 bzImage modules``
     - none
     - none
   * - ``make modules_install``, ``make headers_install``
     - none
     - none

The same two calls appear in every pass (bash, oksh, discovery) and no other
program calls m4.

OpenBSD m4 as the m4
====================

Source and license evidence
---------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Item
     - Value
   * - Project
     - Portable OpenBSD m4, https://github.com/ibara/m4
   * - Version
     - ``om4-6.7``, commit ``db1c369dac8768fbbe26000614e27a42b08c8f56``.
       The ``om4-6.7`` tag is the head of the repository; no commit follows
       it. The tag is lightweight and unsigned, and the repository
       publishes no checksums, so the commit hash is the identity.
   * - Build requirements
     - A C compiler, ``yacc``, ``lex``, and ``make``. Its own ``configure``
       is a public-domain shell script. Bootstrap cycle: building it needs
       a yacc and a lex, and flex needs m4 (see ``audit/gnu-flags.rst``).
   * - Licenses by file
     - ISC (8 files): ``expr.c``, ``ohash.c``, ``ohash.h``, ``parser.y``,
       ``reallocarray.c``, ``strlcpy.c``, ``strtonum.c``, ``tokenizer.l``.
       BSD-3-Clause (8 files): ``eval.c``, ``extern.h``, ``look.c``,
       ``main.c``, ``mdef.h``, ``misc.c``, ``pathnames.h``, ``stdd.h``.
       BSD-2-Clause (2 files): ``gnum4.c``, ``trace.c``. Every source file
       carries a license header.
   * - Result
     - Permitted licenses only; consistent with the existing entry in
       ``audit/license-verification.rst``.
   * - Build notes
     - With GCC 15 the generated parser fails to compile because
       ``parser.y`` calls ``exit`` without including ``<stdlib.h>``
       (bison omits the include that byacc emits). Building with
       ``CFLAGS="-include stdlib.h"`` works. The ``Makefile`` runs the
       ``yacc`` rule twice in parallel, so ``make -j`` is unsafe.
   * - Maintenance
     - Inactive. A second portable port, https://github.com/chimera-linux/bsdm4
       (FreeBSD m4, commit ``d097ef9f4e5dcb1744721605834acd99608d4775``),
       was also found. It carries the BSD-2-Clause license of the FreeBSD
       project. It did not build with glibc and GCC 15 because it expects
       FreeBSD ``<sys/cdefs.h>`` macros (``__printf0like``); it was not
       pursued.

Stage-by-stage result
---------------------

Each row adds one change to the previous row. "Bison alone" means running
bison on the kconfig grammar with the replacement m4; "kernel" means
``make x86_64_defconfig`` inside the container with GNU m4 removed.

.. list-table::
   :header-rows: 1
   :widths: 6 34 60

   * - Step
     - Change
     - Result
   * - 1
     - ``m4`` is OpenBSD m4 as built, no wrapper
     - Fails. The ``m4 --gnu`` call prints ``invalid option -- '-'`` and the
       usage line. ``m4 -P`` from flex works.
   * - 2
     - Wrapper maps ``--gnu`` to ``-g``
     - Fails. m4sugar prints ``M4sugar requires GNU M4. Install it before
       installing M4sugar or set the M4 environment variable to its
       absolute file name.``
   * - 3
     - Wrapper also passes ``-D__gnu__``
     - Fails. Bison prints ``b4_symbol_if: field is_token of 0 is not a
       Boolean: is_token0`` and exits with status 0 without writing
       ``parser.tab.h``, so the build later stops at ``#include
       "parser.tab.h"``. Cause: GNU m4 reads ``$10`` as the tenth argument;
       OpenBSD m4 reads it as ``$1`` followed by ``0``.
   * - 4
     - Source: multi-digit ``$NN`` in macro bodies when ``-g`` is set
     - Fails with ``Format with too many format specifiers`` from a
       ``format`` call in the ``yacc.c`` skeleton.
   * - 5
     - Source: ``format`` accepts ``%d %i %u %x %X %o %e %f %g``, flags,
       and ``l``; missing arguments read as empty or zero
     - Bison finishes but its output contains stray bytes. AddressSanitizer
       reports a heap use-after-free in ``expand_macro``: ``popdef`` and
       ``undefine`` free the definition of a macro that is still being
       expanded.
   * - 6
     - Source: ``macro_popdef`` and ``macro_undefine`` release definitions
       through ``free_definition``, as ``macro_define`` already does
     - Works. The generated ``parser.tab.c`` and ``parser.tab.h`` differ
       from the GNU m4 output only in the layout of the license comment;
       with comments removed, the token streams of ``parser.tab.c`` are
       identical. The kernel build completes and ``vmlinux`` and
       ``bzImage`` are byte-identical to the build with GNU m4.

Steps 4 to 6 are changes to OpenBSD m4: about 70 changed lines of C in
``eval.c`` (15), ``gnum4.c`` (51 added, 46 removed; the ``format`` rewrite),
and ``look.c`` (2). The patched source is not part of the repository.

Behaviour that differs from GNU m4 1.4.20
-----------------------------------------

The oracle comparison used about 200 small programs. Differences found, in
``-g`` mode, grouped by effect on the kernel build:

.. list-table::
   :header-rows: 1
   :widths: 34 66 12

   * - Behaviour
     - GNU m4 1.4.20 versus OpenBSD m4
     - Needed
   * - Macro defined: ``__gnu__``
     - Defined by GNU m4; undefined in OpenBSD m4, ``-g`` included.
       ``__m4__`` and ``__program__`` are also undefined.
     - bison
   * - ``$NN`` in a macro body
     - ``$10`` is argument 10 in GNU m4, ``$1`` then ``0`` in OpenBSD m4.
     - bison
   * - ``format``
     - GNU m4 supports the C conversions, flags, and widths and treats
       missing arguments as empty or zero. OpenBSD m4 supports ``%s`` and
       ``%c`` only and fails on missing arguments.
     - bison
   * - ``popdef`` or ``undefine`` of a running macro
     - GNU m4 expands it safely; OpenBSD m4 reads freed memory.
     - bison
   * - Builtins named without arguments
     - GNU m4 leaves the word ``shift`` unexpanded when no ``(`` follows;
       OpenBSD m4 expands it to nothing. This changed a comment in a file
       elftoolchain generates with m4.
     - not kernel
   * - ``patsubst`` with an empty regular expression
     - GNU m4 inserts at every position including the end (``-a-b-c-``);
       OpenBSD m4 stops before the end (``-a-b-c``).
     - not kernel
   * - ``eval``
     - GNU m4 accepts ``0b101`` binary literals; OpenBSD m4 rejects them.
       Both reject the comma operator, with different messages and
       different values after the error.
     - not kernel
   * - ``sysval`` after ``syscmd`` and ``esyscmd``
     - GNU m4 returns the exit status; OpenBSD m4 returns the raw wait
       status (768 for exit 3, 0 for a command that exited 5 after
       ``esyscmd``).
     - not kernel
   * - ``changeword``, ``debugmode``, ``debugfile``
     - Present in GNU m4, absent in OpenBSD m4.
     - not kernel
   * - ``ifelse`` with five arguments
     - ``ifelse(a,b,c,d,e)`` returns ``d`` in GNU m4 (with a warning about
       excess arguments) and an empty string in OpenBSD m4.
     - not kernel
   * - Diagnostics
     - Different texts for unclosed quotes, missing files, non-numeric
       ``incr``, and undefined macros in ``dumpdef`` (GNU m4 reports it,
       OpenBSD m4 is silent); GNU m4 also warns on too few arguments to
       ``ifelse`` and ``ifdef``.
     - not kernel

Wrapper requirements
--------------------

A thin wrapper is necessary for bison and is not sufficient on its own.

* It must translate ``--gnu`` to ``-g`` and add ``-D__gnu__``. The calls
  observed in the trace use only ``--gnu``, ``-I DIR``, ``-P``, and ``-``
  (standard input as a file); OpenBSD m4 accepts all of these once ``--gnu``
  is translated.
* It cannot supply multi-digit ``$NN``, the full ``format``, or the
  use-after-free fix, because those are properties of the m4 engine.
  Pre-processing the skeleton files would require reading and editing
  bison's data files and is not an option.
* Any other consumer that passes GNU long options (``--prefix-builtins``,
  ``--define=``, ``--include=``) would need those mapped too; the kernel
  build does not use them.

flex alone
----------

When only flex needs m4, OpenBSD m4 as built needs no wrapper and no patch.
Run on ``scripts/kconfig/lexer.l`` and ``scripts/genksyms/lex.l`` with the
same options the build uses, flex with OpenBSD m4 as ``m4`` produced files
byte-identical to those made with GNU m4.

byacc as the yacc
=================

byacc 20260126 (public domain; signature of the invisible-island tarball
verified against the key of its maintainer) was built in the container.
GNU bison and the ``yacc`` wrapper were removed, so that no bison executable
remained, and a ``bison`` front end was placed first in ``PATH``. It
translates the options in the trace:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Bison option in the trace
     - byacc option
   * - ``-o FILE``
     - ``-o FILE``
   * - ``--defines=FILE``
     - ``-H FILE``
   * - ``-t``
     - ``-t``
   * - ``-l``
     - ``-l``

Results:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Grammar
     - Result
   * - ``scripts/kconfig/parser.y``
     - Builds; ``make x86_64_defconfig`` succeeds with no bison and with
       OpenBSD m4 as the only m4.
   * - ``scripts/genksyms/parse.y`` (``CONFIG_MODVERSIONS=y``)
     - The first attempt failed to compile the lexer: ``'yylval'
       undeclared``. The lexer takes ``yylval`` from the grammar's defines
       file; byacc omits the declaration for a grammar without ``%union``
       (the kconfig header has it, the ``genksyms`` header does not). The
       front end now appends ``extern YYSTYPE yylval;`` to the header when
       it lacks ``yylval``. After that, ``make -j8 bzImage modules`` with
       ``CONFIG_MODVERSIONS=y`` succeeded.

``scripts/kconfig/parser.y`` and ``scripts/genksyms/parse.y`` are the only
two bison calls in the tested configurations. A configuration that enables
other grammars (for example in ``tools/``) was not tested.

libelf in the kernel build
==========================

Imports of ``objtool``
----------------------

``readelf --dyn-syms`` on the ``objtool`` built in the baseline run lists 25
undefined symbols from libelf (``ELFUTILS_1.0`` and ``ELFUTILS_1.5``
versions). The trace logs show that ``objtool`` is the only program in the
build that links libelf, and a search of the finished tree for executables
with a ``NEEDED`` entry for libelf found only ``tools/objtool/objtool``.
Host tools that other configurations build (for example when BTF is
enabled) were not examined.

.. list-table::
   :header-rows: 1
   :widths: 24 76

   * - Group
     - Imported symbols
   * - Library setup and teardown (4)
     - ``elf_version``, ``elf_begin``, ``elf_end``, ``elf_errmsg``
   * - File header (6)
     - ``elf64_getehdr``, ``gelf_getehdr``, ``gelf_newehdr``,
       ``gelf_update_ehdr``, ``elf_getshdrnum``, ``elf_getshdrstrndx``
   * - Sections (7)
     - ``elf_getscn``, ``elf_nextscn``, ``elf_ndxscn``, ``elf_newscn``,
       ``gelf_getshdr``, ``gelf_update_shdr``, ``elf_strptr``
   * - Section data and entries (6)
     - ``elf_getdata``, ``elf_newdata``, ``gelf_getsym``,
       ``gelf_getsymshndx``, ``gelf_update_symshndx``, ``gelf_getrela``
   * - Writing (2)
     - ``elf_flagelf``, ``elf_update``

What is absent matters as much: no program header functions
(``elf_getphdr``), no archive functions (``elf_next``, ``elf_getarhdr``),
no ``elf_rawdata``, no ``elf_xlatetom`` or ``elf_xlatetof``, no
``gelf_update_rela``, and no ``elf_kind``. The build output shows
``objtool`` rewriting individual relocatable objects. It creates sections
with ``elf_newscn`` and fills them with ``elf_newdata``; since no function
that converts entries between file and memory form is imported, it handles
section data as raw bytes in the host byte order.

Run-time profile
----------------

An interposer library, loaded with ``LD_PRELOAD`` during one full
``make -j8 bzImage modules``, counted libelf calls in each ``objtool``
process and wrote the table at exit. The build with the interposer produced
the same ``vmlinux`` and ``bzImage`` hashes as the build without it. It
recorded 29 ``objtool`` processes; 13 of them rewrote their file.

.. list-table::
   :header-rows: 1
   :widths: 30 14 56

   * - Function
     - Calls
     - Observation
   * - ``elf_version``, ``elf_begin``, ``elf_end``,
       ``elf_getshdrnum``, ``elf_getshdrstrndx``, ``gelf_getehdr``,
       ``elf_nextscn``
     - 29 each
     - One pass per process. ``elf_begin`` always uses the read/write
       command (value 2 in the library's numbering).
   * - ``elf_getscn``
     - 203,694
     - Sections are fetched by index.
   * - ``elf_ndxscn``, ``gelf_getshdr``
     - 40,565 each
     - Walks the section list.
   * - ``elf_strptr``
     - 271,362
     - Symbol and section names.
   * - ``elf_getdata``
     - 214,608
     - 137,954 first-block calls and 76,654 continuation calls; 27 returned
       no data. Calls returned 174,304 ``Elf_Sym``
       blocks, 13,474 ``Elf_Rela`` blocks, 26,799 raw-byte blocks, and 31
       blocks of other types.
   * - ``gelf_getsymshndx``
     - 230,910
     - The symbol reader; ``gelf_getsym`` and ``gelf_getrela`` are linked
       but were not called in this build.
   * - ``gelf_update_symshndx``
     - 97,608
     - Called with a ``NULL`` extended-index buffer (see
       `elftoolchain libelf`_).
   * - ``elf_newscn``
     - 113
     - New sections created by 13 writing processes.
   * - ``elf_newdata``
     - 65,497
     - Appended data blocks for the new sections.
   * - ``gelf_update_shdr``
     - 251
     - Section headers of new sections.
   * - ``elf_flagelf``, ``elf_update``
     - 13 each
     - ``elf_flagelf`` sets the dirty flag (command 5, flag 1) and
       ``elf_update`` writes (command 3), once per rewritten file.
   * - ``gelf_newehdr``, ``gelf_update_ehdr``, ``elf64_getehdr``,
       ``gelf_getrela``, ``gelf_getsym``, ``elf_errmsg``
     - 0
     - Imported but not reached in ``x86_64_defconfig``; kept in the
       list because other paths or configurations can reach them.

All inputs were x86-64 ELF files produced by this build, so the build never
exercised other classes or byte orders.

``libopcodes``
--------------

``objtool`` also links ``libopcodes`` from GNU binutils (``disassembler``,
``init_disassemble_info``, ``disassemble_init_for_target``,
``buffer_read_memory``). The build probes for it with a test program that
includes ``bfd.h`` and ``dis-asm.h`` and links ``-lopcodes``, then falls back
to ``-lopcodes -lbfd``, ``-lopcodes -lbfd -liberty``, and ``-lopcodes -lbfd
-liberty -lz``. In a container without
binutils headers the probe fails and the feature is left out. In the
combined run below (``bfd.h``, ``dis-asm.h``, and the ``libopcodes.so`` and
``libbfd.so`` development links removed), ``objtool`` was built without it
and linked only libelf and libc.

ELFIO assessment
----------------

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Item
     - Finding
   * - Source
     - https://github.com/serge1/ELFIO, commit
       ``660e90514a2e80fba1c55f2cee07bbeda3d1c601`` (``elfio_version.hpp``
       reads 3.14; the latest release tag is ``Release_3.12``).
   * - License
     - MIT. ``LICENSE.txt`` is the MIT text, and every header in
       ``elfio/`` carries the same permission notice, except
       ``elfio_version.hpp`` (two lines, no notice). The sample ELF files
       under ``tests/elf_examples`` are test data only. No GPL or LGPL text
       occurs in the code, tests, or examples; the word "GNU" occurs only
       in ELF constant names and one test comment.
   * - Form
     - Header-only C++17 (``CMAKE_CXX_STANDARD 17``; the headers use
       ``if`` with an initializer), 8.4 thousand lines, on ``<iostream>``
       streams and the C++ standard library. It also ships
       ``examples/c_wrapper``, a C binding for ELFIO's own object model,
       which is not the libelf API.
   * - Missing for objtool
     - No accessor for ``SHT_SYMTAB_SHNDX`` (only the constant exists).
       ``load_sections`` takes the section count from ``e_shnum`` only, so
       files with 65,280 or more sections (``e_shnum`` zero, count in
       section 0) and extended ``e_shstrndx`` are not handled. ``save``
       lays the file out again; it does not preserve section offsets.

An experiment with a relocatable object compiled with
``-ffunction-sections -g`` (28 sections): ELFIO loaded it, saved it,
added a section, and saved again. Symbols and relocations were identical
in ``readelf`` output; section file offsets changed; ``ld -r`` accepted the
result. So ELFIO can read and rewrite the kind of file ``objtool`` handles.

ELFIO cannot be linked in place of libelf. Making it provide the 25
functions needs a shim that implements the libelf object model:

.. list-table::
   :header-rows: 1
   :widths: 30 14 56

   * - Part of the shim
     - Size
     - Notes
   * - ``libelf.h`` and ``gelf.h`` written from the gABI and the
       elftoolchain manual pages
     - 250 to 350 lines
     - Types (``Elf``, ``Elf_Scn``, ``Elf_Data``, ``GElf_*``), enumerations,
       and prototypes. Structure layouts must match what ``objtool`` was
       compiled against.
   * - Handle objects and error state
     - 200 to 300 lines
     - ``Elf``, ``Elf_Scn``, and ``Elf_Data`` records with stable addresses,
       ``elf_errmsg``.
   * - Open, read, header and section access
     - 400 to 600 lines
     - Map ELFIO sections to ``Elf_Scn`` and to ``Elf_Data`` lists;
       ``sh_name`` offsets need a maintained ``.shstrtab``.
   * - Symbols, relocations, extended indices
     - 150 to 250 lines
     - Field copies for ``gelf_getsym`` and ``gelf_getrela``; the extended
       section index table that ELFIO lacks.
   * - Writing: ``elf_newscn``, ``elf_newdata``, ``elf_flagelf``,
       ``elf_update``
     - 400 to 700 lines
     - Hardest part: ``elf_newdata`` hands over caller-owned buffers that
       must be merged into one section buffer with the right alignment,
       ``elf_update`` must recompute ``sh_offset`` and ``sh_size``, rewrite
       the open descriptor in place, and keep earlier ``Elf_Scn`` pointers
       valid.
   * - Tests
     - 500 to 1,000 lines
     - Compare against a reference ``objtool`` run, as the byte comparison
       of ``vmlinux`` below does.

That is roughly 1.5 to 2.5 thousand new lines of C++17 plus tests, for a
library that exists already in permissive form (next section). It would
also need a C++17 compiler and standard library at the kernel-build step,
and C++ is not among the implementation languages in ADR 0002 (C99 and
Rust). A shim in C99 or Rust over another ELF reader would avoid both, but
would not be based on ELFIO.

elftoolchain libelf
-------------------

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Item
     - Finding
   * - Source
     - https://github.com/elftoolchain/elftoolchain (mirror of the
       SourceForge Subversion repository), commit
       ``f7e9afc6f9ad0d84ea73b4659c5d6d13275d2306``, the head of the
       mirror. The README names SourceForge as the primary site. FreeBSD
       carries libelf from this project.
   * - License
     - ``LICENSE``: BSD-2-Clause ("unless otherwise specified"). All 66
       C, header, and m4 files in ``libelf/`` carry the BSD-2-Clause
       notice. ``common/_elftc.h``, which ``libelf`` includes, also embeds
       a BSD-3-Clause notice (Regents of the University of California).
       No GPL or LGPL text occurs in ``libelf/`` or ``common/``.
   * - Size
     - 10.5 thousand lines in ``libelf/`` (C, headers, and m4 templates).
       The built shared object is 106,352 bytes; elfutils's
       ``libelf-0.193.so`` is 128,992 bytes. It exports 89 functions, a
       superset of the 25 needed.
   * - Build
     - Built here without its BSD ``make`` files: m4 generates
       ``sys/elfdefinitions.h``, ``libelf_convert.c``, ``libelf_fsize.c``,
       and ``libelf_msize.c``; 60 C files are compiled with ``-fPIC``; the
       result is linked with the supplied ``Version.map``. The m4 step is a
       second consumer of m4 (see below).
   * - Test
     - See `Combined result`_.

``objtool`` compiled and linked against elftoolchain's ``libelf.h``,
``gelf.h``, and library with no change to ``objtool`` or the kernel. The
only incompatibility found was ``gelf_update_symshndx``: elftoolchain
returns ``ELF_E_ARGUMENT`` when the extended-index data pointer is ``NULL``
(its manual page documents this), while elfutils accepts it and updates only
the symbol. ``objtool`` passes ``NULL`` for files without a
``SHT_SYMTAB_SHNDX`` section, so the first build failed on the first
objects that needed rewriting (for example
``net/netfilter/nf_log_syslog.o``) with ``gelf_update_symshndx failed:
Invalid argument``. Returning
success after updating the symbol when the pointer is ``NULL`` (three
changed lines in ``gelf_symshndx.c``) fixes it.

Other differences were ABI-level only: elftoolchain's ``Elf_Data``
structure and ``Elf_Cmd`` values differ from elfutils's, so objects built
against one header cannot use the other library. Nothing in the kernel tree
depends on this when the headers and library are installed together.

m4 as a build-time need of elftoolchain
---------------------------------------

Building elftoolchain's libelf runs m4 four times. OpenBSD m4 as built
(no ``-g``, no patch) produced byte-identical C sources for
``libelf_convert.c``, ``libelf_fsize.c``, and ``libelf_msize.c``. For
``sys/elfdefinitions.h`` it differed in one comment: ``Bloom filter shift
count`` became ``Bloom filter  count``, because OpenBSD m4 expands the word
``shift`` without arguments. The generated sources can also be produced once
and kept.

Combined result
===============

Every row is a full ``make -j8 bzImage modules`` after
``make x86_64_defconfig``. The first group uses that configuration as is;
the second group adds ``CONFIG_MODVERSIONS=y``, which builds ``genksyms``
and so exercises the yacc replacement a second time. A replacement passes
when ``vmlinux`` and ``arch/x86/boot/bzImage`` have the same SHA-256 as the
build with GNU m4, bison, and elfutils.

.. list-table::
   :header-rows: 1
   :widths: 10 50 20 20

   * - Config
     - Tools in the container
     - Build
     - ``vmlinux`` and ``bzImage`` against GNU build
   * - default
     - GNU m4, bison, elfutils libelf, binutils ``libopcodes`` (baseline)
     - succeeds
     - reference (``b953124b...``, ``8121a0ff...``)
   * - default
     - GNU m4 removed; patched OpenBSD m4 with the wrapper (see `Stage-by-stage
       result`_); bison and elfutils kept
     - succeeds
     - identical
   * - default
     - elfutils libelf removed; elftoolchain libelf with the
       ``gelf_update_symshndx`` change; ``libopcodes`` kept
     - succeeds
     - identical
   * - ``MODVERSIONS``
     - GNU m4, bison, elfutils libelf, ``libopcodes`` (baseline)
     - succeeds
     - reference (``13b5337c...``, ``a62d4ad4...``)
   * - ``MODVERSIONS``
     - GNU m4 and bison removed; byacc through the ``bison`` front end;
       unpatched OpenBSD m4 as ``m4`` for flex; elfutils kept
     - succeeds
     - identical
   * - ``MODVERSIONS``
     - GNU m4, bison, elfutils libelf, and the ``libopcodes`` development
       files removed; byacc, unpatched OpenBSD m4, and elftoolchain libelf
       with the one change
     - succeeds
     - identical

In the last configuration the copyleft programs left in the build are GNU
make and bash (ADR 0005) and the GNU compiler and binutils of the base
image, which this document does not cover. ``ldd`` on that ``objtool`` lists
only ``libelf.so.1`` (elftoolchain) and ``libc.so.6``. A listing of the
container after the removals found no ``m4``, ``bison``, ``yacc``, or
elfutils libelf; only the binutils runtime libraries ``libbfd-2.45.so`` and
``libopcodes-2.45.so`` remain, for the binutils programs. The kernel builds
that ran under ``nice -n 19`` with ``make -j8`` took between four and six
minutes each on the test host.

Options needing a decision
==========================

None of these is decided here.

.. list-table::
   :header-rows: 1
   :widths: 18 40 42

   * - Decision
     - Options
     - Facts that bear on it
   * - bison and the m4 it calls
     - **A.** Keep GNU bison and GNU m4 in the kernel container and amend
       ADR 0005 to name GNU m4.
       **B.** Replace bison with byacc (public domain) in the kernel
       container, using a front end that maps four options and adds one
       declaration to one generated header; GNU bison, and the m4
       requirement that comes with it, leave the kernel build.
       **C.** Keep bison, replace GNU m4 with patched OpenBSD m4 plus a
       wrapper.
     - A needs no work. B was tested on both grammars with identical
       kernel output; it needs the front end (about 25 lines of shell)
       and a new check whenever a kernel release adds a grammar or a
       bison-only option. C needs about 70 changed lines of C in a port
       with no recent upstream activity, and only m4 leaves the build
       (bison stays); B removes the need for C.
   * - m4 for flex
     - **A.** Keep GNU m4 for flex only.
       **B.** Adopt OpenBSD m4 (``om4-6.7``) as Curve's m4, unpatched.
     - B was tested: the kconfig and ``genksyms`` lexers are byte-identical
       and the kernel output is identical. Building it needs a yacc and a lex (byacc
       and flex's pre-generated scanner break the cycle), the
       ``-include stdlib.h`` build fix, and a serial ``make``. A human
       chooses the component name (``docs/components.rst``).
   * - libelf for ``objtool``
     - **A.** Add elfutils libelf to the license exceptions for the kernel
       container only.
       **B.** Adopt elftoolchain libelf (BSD-2-Clause) with a three-line
       change.
       **C.** Write a libelf-compatible shim on ELFIO (MIT).
       **D.** Avoid ``objtool`` through kernel configuration (not
       evaluated here).
     - A needs no work and adds an LGPL-3.0-or-later or GPL-2.0-or-later
       library to the build. B was tested end to end with identical kernel
       output; it adds a component whose upstream is quiet, a carried
       change, and an m4 step (or pre-generated sources) when building
       it. C is 1.5 to 2.5 thousand new lines of C++17 plus tests,
       untested, needs ADR 0002 changed, and duplicates B.
   * - ``libopcodes``
     - Record a rule that the kernel container installs no ``bfd.h`` or
       ``dis-asm.h``.
     - Without them ``objtool`` was built and linked with no GNU binutils
       library, and the kernel output was identical.
   * - Scope of the evidence
     - Decide whether other configurations (for example BTF, an
       architecture other than x86-64, or a full module configuration) must
       be re-traced before an option is adopted.
     - Only Linux 7.3.6 with ``x86_64_defconfig``, with and without
       ``CONFIG_MODVERSIONS``, was built. Each kernel release can add a
       grammar, an m4 feature, or a libelf call.

Reproduction
============

The experiments used shell scripts and three small source patches that were
kept outside the repository, in a scratch directory. Each build was run as a
detached container with a status file; every run recorded exit status and
the SHA-256 of ``vmlinux`` and ``arch/x86/boot/bzImage``. The comparison
that matters is the hash: a replacement tool passes when both hashes equal
those of the build with GNU m4, bison, and elfutils. The scripts are not
part of the repository because they carry no decision; this document records
the facts they produced.
