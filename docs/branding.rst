.. SPDX-License-Identifier: 0BSD

========
Branding
========

Logo
====

``assets/curve-logo.svg``
    The Curve Linux logo: two arcs in coral (``#EA8383``).

``assets/curve-fetch-logo.txt``
    The text logo for system information tools such as ``fastfetch``,
    13 lines of plain ASCII. The file carries no comment lines, so that
    tools can print it as is; its license notice is in
    ``assets/curve-fetch-logo.txt.license``.

Both files are covered by the project license (0BSD, see ``COPYING``).

Using the text logo
===================

``fastfetch`` reads a logo from a file::

   fastfetch --logo-type file --logo docs/assets/curve-fetch-logo.txt

Colour it with the logo colour on a terminal that supports 24-bit colour::

   fastfetch --logo-type file --logo docs/assets/curve-fetch-logo.txt \
       --logo-color-1 '38;2;234;131;131'

Where the installed system keeps the file is decided with the packaging
work in Phase 4.
