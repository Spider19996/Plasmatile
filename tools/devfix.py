#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Hot reload: C++ modules may only be imported from ONE path (otherwise 'protected module').
Redirects every `import ".../native"` in the dev copy to the unchanged ui/applets/<name>/native."""
import os, re, sys
ui, dev = sys.argv[1], sys.argv[2]            # ui folder, dev copy (ui/dev-<stamp>)
pat = re.compile(r'import\s+"([^"]*native)"')
for root, _, files in os.walk(dev):
    for f in files:
        if not f.endswith(".qml"): continue
        p = os.path.join(root, f); s = open(p, encoding="utf-8").read()
        def fix(m):
            tgt = os.path.normpath(os.path.join(root, m.group(1)))     # dev-x/applets/<n>/native
            real = os.path.join(ui, os.path.relpath(tgt, dev))
            return 'import "%s"' % os.path.relpath(real, root)
        n = pat.sub(fix, s)
        if n != s: open(p, "w", encoding="utf-8").write(n)
