#!/usr/bin/env python3
# SPDX-License-Identifier: 0BSD
#
# Build the CA bundle of Curve's base image (ADR 0040 is the package policy;
# the exception for this data is in docs/license-policy.rst).  Input: the
# Mozilla NSS root list certdata.txt (MPL-2.0; data only).  Output: a PEM
# bundle of the roots that are trusted for server authentication.
#
#   make-ca-bundle.py CERTDATA SHA256 OUT
#
# CERTDATA must have the SHA-256 given as SHA256; the script refuses any other
# digest.  The output starts with a header that gives the source, its digest
# and the MPL-2.0 notice, so that the data stays with its licence.
import base64
import hashlib
import re
import sys


def parse_objects(lines):
    """Yield one dict per object block; lines is a single iterator."""
    obj = {}
    for raw in lines:
        line = raw.rstrip("\n")
        if line.startswith("#") or line.strip() == "":
            if obj:
                yield obj
                obj = {}
            continue
        if line.startswith("CKA_VALUE MULTILINE_OCTAL"):
            data = []
            for vline in lines:
                if vline.startswith("END"):
                    break
                data.append(vline)
            obj["CKA_VALUE"] = b"".join(
                bytes(int(m, 8) for m in re.findall(r"\\([0-7]{3})", v))
                for v in data)
            continue
        m = re.match(r"^(CKA_[A-Z_0-9]+) +(.*)$", line)
        if m:
            obj[m.group(1)] = m.group(2)
    if obj:
        yield obj


def main():
    if len(sys.argv) != 4:
        sys.exit("usage: make-ca-bundle.py CERTDATA SHA256 OUT")
    path, want, out = sys.argv[1], sys.argv[2], sys.argv[3]
    raw = open(path, "rb").read()
    got = hashlib.sha256(raw).hexdigest()
    if got != want:
        sys.exit("certdata.txt digest %s, expected %s" % (got, want))
    text = raw.decode("utf-8")
    objs = list(parse_objects(iter(text.split("\n"))))

    trusted = set()
    for o in objs:
        if (o.get("CKA_CLASS") == "CK_OBJECT_CLASS CKO_NSS_TRUST" and
                o.get("CKA_TRUST_SERVER_AUTH") ==
                "CK_TRUST CKT_NSS_TRUSTED_DELEGATOR"):
            trusted.add(o.get("CKA_LABEL"))
    certs = []
    for o in objs:
        if o.get("CKA_CLASS") != "CK_OBJECT_CLASS CKO_CERTIFICATE":
            continue
        label = o.get("CKA_LABEL")
        if label in trusted and "CKA_VALUE" in o:
            certs.append((label, o["CKA_VALUE"]))
    if len(certs) < 100:
        sys.exit("only %d trusted roots found" % len(certs))

    with open(out, "w") as f:
        f.write("# CA bundle of Curve Linux, derived from the Mozilla NSS root list.\n")
        f.write("# Source: certdata.txt, SHA-256 %s\n" % want)
        f.write("# Licence of the list: MPL-2.0 (data only; see docs/license-policy.rst).\n")
        f.write("# Roots: %d, trusted for server authentication.\n" % len(certs))
        for label, der in certs:
            name = label[len("UTF8 "):].strip('"') if label.startswith("UTF8 ") else label
            f.write("\n%s\n" % name)
            b64 = base64.b64encode(der).decode("ascii")
            f.write("-----BEGIN CERTIFICATE-----\n")
            for i in range(0, len(b64), 64):
                f.write(b64[i:i + 64] + "\n")
            f.write("-----END CERTIFICATE-----\n")
    print("roots %d" % len(certs))
    print("bundle sha256 %s" % hashlib.sha256(open(out, "rb").read()).hexdigest())


if __name__ == "__main__":
    main()
