.. SPDX-License-Identifier: 0BSD

======================================
ADR 0042: CMake in the core repository
======================================

:Status: Accepted
:Date: 2025-10-08

Context
=======

Building ``llvm-project`` in Phase 5 (ADR 0012) requires CMake, which is absent
from the LFS 12.4 bootstrap baseline. Source-tree licence verification of
``cmake-4.5.1.tar.gz`` (``audit/license-verification.rst``, section I) shows
that CMake itself, ``Source/kwsys``, ``Utilities/KWIML`` and
``Utilities/cmllpkgc`` are ``BSD-3-Clause``, and that its remaining bundled
helper libraries when system compression, archive, XML and HTTP libraries are
selected are ``MIT`` (``cmjsoncpp``, ``cmlibuv``, ``cmnghttp2``,
``cmrapidhash``), ``0BSD`` (``cmlibrhash``) and ``Apache-2.0`` (``cmcppdap``,
with a ``NOTICE`` file). The release tarball also carries six pre-generated GNU
Bison parser files in ``Source/LexerParser/`` whose ``.y`` sources are
``BSD-3-Clause`` and regenerate cleanly with ``byacc -B``.

Decision
========

1. ``cmake`` 4.5.1 is a build-tool package of the ``core`` repository.
2. It is configured without the Qt GUI and linked against Curve's system
   ``libcurl``, ``libarchive``, ``expat``, ``zlib``, ``bzip2``, ``xz``
   (``liblzma``), ``zstd`` and ``openssl`` libraries.
3. Before compilation, the six pre-generated GNU Bison parser files in
   ``Source/LexerParser/`` (``cmDependsJavaParser``, ``cmExprParser`` and
   ``cmFortranParser`` ``.cxx`` and ``*Tokens.h``) are deleted and regenerated
   from their ``BSD-3-Clause`` ``.y`` grammars with ``byacc -B``, so that no
   Bison skeleton code is compiled or shipped.
4. The package ships ``LICENSE.rst`` alongside the copyright and ``NOTICE``
   files of the bundled permissive helper libraries under
   ``/usr/share/licenses/cmake/`` (ADR 0039).

Consequences
============

* ``llvm-project`` and CMake-based packages build in ``core`` with ``cmake`` and
  ``samurai`` without introducing a copyleft build tool.
* Future CMake upgrades must repeat the ``Source/LexerParser/`` regeneration and
  verify that no new bundled library under ``Utilities/`` introduces a license
  outside ``docs/license-policy.rst``.
