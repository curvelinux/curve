.. SPDX-License-Identifier: 0BSD

======================================
ADR 0001: Distribution repository name
======================================

:Status: Accepted
:Date: 2025-09-02

Context
=======

The distribution needs a single repository for its container definitions,
build scripts, audits, and documentation, separate from the repositories of
the individual components it builds.

Decision
========

The distribution repository is named ``curve``. Component repositories
are separate and are listed in ``docs/components.rst``.

Consequences
============

Every component name is recorded in ``docs/components.rst`` before its
repository is created.
