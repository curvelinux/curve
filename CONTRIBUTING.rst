.. SPDX-License-Identifier: 0BSD

=====================
Contributing to Curve
=====================

Start with the `roadmap <docs/roadmap.rst>`_ to find the phase that
owns the change. Its verification report lists the package versions,
tests and known differences for that build.

Choosing where to work
======================

* For a bootstrap change, edit the generator or deviations in
  ``scripts/lfs/``. Regenerating the book scripts overwrites direct edits
  under ``scripts/lfs/book/``.
* For a tool replacement, check the `component audit <audit/components.rst>`_
  and the `options used by package builds <audit/gnu-flags.rst>`_.
  The `component list <docs/components.rst>`_ identifies the upstream
  projects and Curve forks.
* For an installer change, see the `live image scripts
  <docs/workspace.rst#live-images>`_. Both images use the ISO writer in
  ``scripts/phase7/iso/``.

Check the `decision log <docs/decisions/index.rst>`_ before changing
project policy. Propose a superseding record for a change to an accepted
decision. Agree on new component, repository and binary names with the
maintainers before introducing them.

Preparing a change
==================

Curve's original work uses `0BSD <COPYING>`_. Include an SPDX header,
keep upstream notices intact and follow the
`license and clean-room rules <docs/license-policy.rst>`_. For a new
dependency, verify the notices in its source tree and record the results
in the `license audit <audit/license-verification.rst>`_.

Run builds and experiments in `rootless Podman <docs/workspace.rst>`_.
For a replacement tool, compare the same package builds against the
baseline, with the replacement first in ``PATH`` and after removing the
original. For a boot change, report which firmware modes you tested.

Write documentation in reStructuredText. Check each edited document
from the repository root, for example::

    python3 -m docutils --halt=warning README.rst >/dev/null

Review
======

GPG-sign commits. In the pull request, explain the problem, the change
and how to reproduce the result. Include the commands you ran, any
differences from the baseline and any checks you skipped.

Disclose substantial tool assistance under the
`generated content guidelines <docs/generated-content.rst>`_.
Coding assistants must also follow the
`repository instructions <docs/coding-assistants.rst>`_.
