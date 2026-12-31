.. SPDX-License-Identifier: 0BSD

=====================================
Guidelines for tool-generated content
=====================================

Contributors are responsible for every part of a submission. Review
the changes and leave out anything you cannot explain or defend.

When to disclose tool use
=========================

Disclose any substantial work a tool contributed, even if you revised it
afterwards. This includes code, scripts, container definitions, prose,
commit messages, pull request descriptions, audit results and compatibility
tables. It also includes a bug a tool found, even if you wrote the fix.
When in doubt, disclose it.

Routine formatting, spelling and wording fixes, identifier completion,
boilerplate, mechanical renames and automatic lint fixes are exempt.
Mention them when they would help reviewers understand the diff.

What to include in the pull request
===================================

* Name the tools or models used.
* Include the prompt for a short request or summarize a longer session.
* Identify the files, sections or findings the tools produced.
* Describe the checks you ran and the tools you used to run them.

Review and licensing
====================

Generated contributions follow the same
`license and clean-room rules <license-policy.rst>`_ as other work.
A model can reproduce code from its training data. Reviewers reject
implementations that closely mirror a copyleft original, regardless of
how the code was produced. The `coding assistant instructions
<coding-assistants.rst>`_ cover permitted references, SPDX headers
and build requirements.

Reviewers may request an explanation, a reproducer or additional tests.
They may prioritize other submissions, apply closer scrutiny as the
amount of generated material increases, or decline a contribution.
