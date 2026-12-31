.. SPDX-License-Identifier: 0BSD

======================================
ADR 0032: Package and database signing
======================================

:Status: Accepted
:Date: 2025-09-21

Context
=======

pacman signs packages and repository databases with OpenPGP through GnuPG,
which is GPL-3.0-or-later and cannot be in ``core``. A repository that is
fetched over a network needs integrity checks, and ``repoc`` should have
them in its design from the start so that the format does not change when
keys are introduced. The Phase 4 research found that libcrypto, which
libarchive already links, can make and check Ed25519 signatures.

Decision
========

1. ``repoc`` uses detached Ed25519 signatures, made and checked with
   libcrypto. A signature is a file next to the file it covers, with the
   ``.sig`` suffix, as in pacman repositories (``foo.pkg.tar.zst.sig``).
   Packages and repository databases are both signed.
2. The signature format, the verification flow in the client and the
   signature fields of the repository database are designed in Phase 4 and
   implemented in ``repoc``.
3. Key infrastructure is not built in Phase 4: key generation, key
   distribution and the keyring package are left until the first public
   ``core`` release. The signing tool is ``repoc-key`` and the keyring
   package is ``curve-keyring``. This decision leaves the key file
   format unspecified.
4. Until keys exist, the client relies on the SHA-256 checksum recorded for
   each package in the repository database, which is fetched over HTTPS.

Consequences
============

* No GPL code is needed for trust. libcrypto is already in the image.
* Adding keys later does not change the package or database layout.
* Until the first public ``core`` release, integrity depends on the
  transport and on the database checksums only. Documentation says so.
* The key file format must be settled before key generation.
