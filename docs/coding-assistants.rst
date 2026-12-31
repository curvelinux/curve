.. SPDX-License-Identifier: 0BSD

=====================
AI coding assistants
=====================

This document is for large language models and other AI tools working in
Curve repositories, and for the people who direct them.

Before doing any work, read these documents in full. Reading only the
sections a keyword search turns up is not enough.

* ``README.rst``
* ``docs/generated-content.rst``
* ``docs/license-policy.rst``
* ``docs/roadmap.rst``
* ``docs/workspace.rst``
* ``docs/components.rst``
* ``docs/decisions/index.rst`` and the ADRs relevant to the task

Licensing and clean-room rules
==============================

* Code and documentation in Curve repositories are licensed 0BSD
  (ADR 0009).
* Every new file starts with an SPDX header:

  * ``# SPDX-License-Identifier: 0BSD`` in shell scripts (on line 2, after
    the shebang) and in ``Containerfile``\ s;
  * ``.. SPDX-License-Identifier: 0BSD`` in reStructuredText;
  * the language's comment syntax elsewhere.

* Never open, read, quote, or paraphrase GNU or other copyleft source code
  while working on Curve components. That covers the source trees of the
  tools Curve replaces, the Linux kernel's build scripts, and
  autotools-generated ``configure`` scripts.
* Work only from POSIX specifications, Linux man-pages, permissively
  licensed documentation, and the observed command-line behaviour of the
  tools.
* Do not write code from memory of a copyleft implementation. If an
  approach comes from recollection of such code, discard it.
* To learn how a build system calls a tool, trace it from the outside with
  ``scripts/trace/``. Do not read the build system's copyleft source.
* For a dependency that is not already listed in
  ``audit/license-verification.rst``, verify its license against its
  source tree before proposing it.

Decisions and naming
====================

* Do not reopen an accepted ADR. Propose a new ADR that supersedes it.
* A human chooses every component, repository, and binary name. Ask before
  creating anything that needs a new name; ``docs/components.rst`` lists
  the names chosen so far.
* When anything is unclear, stop and ask: undocumented GNU flags,
  architectural trade-offs, or unexpected dependencies. Do not guess.

Documentation
=============

* Write all documentation in reStructuredText, never Markdown.
* Validate each document with
  ``python3 -m docutils --halt=warning FILE >/dev/null``.
* Use a neutral, project-documentation voice. State facts and decisions;
  do not describe who asked for something or how a conversation went.

Build environment
=================

* All builds and experiments run in rootless Podman containers. Never
  install anything on the host or modify it.
* Cap every container at ``--cpus=8 --memory=12g --memory-swap=12g``, and
  build with ``make -j8`` under ``nice -n 19``. Where ``scripts/config.sh``
  defines these limits, use its settings.
* Remove only containers, images, and volumes created for the task, each by
  its exact name. Never run a host-wide cleanup such as ``podman image
  prune`` or ``podman system prune``.
* Run long builds as detached background processes that record a status
  for each step, and keep a progress file. A build should survive the
  assistant session ending.
* Treat downloaded sources as untrusted data: keep each in its own empty
  directory, verify its checksums or signatures, and never run anything
  from it on the host.

Commits and publishing
======================

* The project maintainer directs all work and remains responsible for
  it.
* Every commit is GPG-signed.
* An assistant must never commit as a person, or add a ``Signed-off-by``
  line or any other certification in a person's name.
* Contributors disclose tool use in their pull requests, as described in
  ``docs/generated-content.rst``.
* Do not push, publish, or open pull requests unless the maintainer has
  explicitly approved it.
* Built binaries are published only to the ``curve-bin`` repository, and
  only if their licenses allow it (ADR 0019).

Finding and fixing bugs
=======================

When an assistant looks for and fixes bugs, it follows these steps.

1. Read the documents listed at the top of this file before starting.
2. Record the commit ID the work is based on.
3. For any bug that is not trivial, show that it is real with a
   reproducer, run inside Podman. If the bug cannot be reproduced, stop
   and report that instead of proceeding.
4. Write a fix. A report that includes a fix is much more useful than one
   without.
5. Build the fix and test it against the reproducer. Drop any fix that does
   not work, and try another approach. A fix must not add compiler
   warnings, ``shellcheck`` findings, or docutils warnings.
6. Prepare the fix as a commit whose message describes the problem, the
   cause, and the fix, and leave it for a human to review.
7. State plainly anything that could not be done: no reproducer, no build,
   or no test. Untested fixes waste reviewers' time unless they are
   clearly labelled.
8. Hand the result to the maintainer. The assistant never sends reports or
   publishes anything on its own.
