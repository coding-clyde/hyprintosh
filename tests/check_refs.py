#!/usr/bin/env python3
"""Comprobación estática: cada `Servicio.miembro` usado en el QML existe en el singleton.
No sustituye a ejecutar la shell, pero atrapa nombres mal escritos entre servicios."""
import re, os, sys
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "shell")
singles = {}
for f in os.listdir(os.path.join(root, "services")):
    if not f.endswith(".qml"): continue
    src = open(os.path.join(root, "services", f), encoding="utf8").read()
    if "pragma Singleton" not in src: continue
    name = f[:-4]
    m = set(re.findall(r"(?:property|alias)\s+(?:\w+(?:<[^>]*>)?\s+)?(\w+)\s*[:\n]", src))
    m |= set(re.findall(r"property\s+(?:\w+\s+)+?(\w+)\s*:", src))
    m |= set(re.findall(r"\bproperty\s+\w+\s+(\w+)", src))
    m |= set(re.findall(r"\bfunction\s+(\w+)\s*\(", src))
    m |= set(re.findall(r"\bsignal\s+(\w+)", src))
    m |= set(re.findall(r"^\s*(?:readonly\s+)?property\s+alias\s+(\w+)", src, re.M))
    singles[name] = m
# miembros añadidos por Qt/QML a cualquier objeto
common = {"objectName", "destroyed", "objectNameChanged", "toString", "length"}
bad = []
for dp, _, fs in os.walk(root):
    for f in fs:
        if not f.endswith(".qml"): continue
        p = os.path.join(dp, f)
        src = open(p, encoding="utf8").read()
        src = re.sub(r"//.*", "", src)
        for n, mem in singles.items():
            if f[:-4] == n: continue
            for u in set(re.findall(r"(?<![\w.\"'])" + n + r"\.(\w+)", src)):
                if u not in mem and u not in common:
                    bad.append((os.path.relpath(p, root), n, u))
for b in sorted(bad): print("FALTA %s: %s.%s" % b)
print("%d referencias a miembros inexistentes" % len(bad))
sys.exit(1 if bad else 0)
