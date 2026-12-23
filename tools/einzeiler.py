#!/usr/bin/env python3
"""Sucht zwei GDScript-Fallen, die keinen Fehler melden, aber still das Falsche tun. Aufruf: python3 tools/einzeiler.py
1. `if a: if b: x` mit einem elif/else in der nächsten Zeile: das else gehört dann zum INNEREN if.
2. Anweisungen hinter return/continue/break in derselben Zeile: sie laufen nie."""
import glob, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
n = 0
def ohne_text(t):
    return re.sub(r'#.*', '', re.sub(r'"(?:\\.|[^"\\])*"', '""', t))
for f in sorted(glob.glob("scripts/*.gd")):
    z = open(f, encoding="utf-8").read().split("\n")
    for i, a in enumerate(z):
        t = ohne_text(a); e = len(a) - len(a.lstrip("\t"))
        if i + 1 < len(z):
            b = z[i + 1]
            if len(b) - len(b.lstrip("\t")) == e and re.match(r"\t*(elif\b|else\b)", b):
                k = re.match(r"\t*(if|elif) .*?[^:]: (.*)$", t)
                if k and re.search(r"(^|; )if ", k.group(2)) and not re.search(r"(^|; )for ", k.group(2).split("if ")[0]):
                    n += 1; print("%s:%d: elif/else der nächsten Zeile gehört zum inneren if\n    %s" % (f, i + 1, a.strip()[:160]))
        flach = t; alt = None
        while alt != flach: alt = flach; flach = re.sub(r"\([^()]*\)|\[[^\[\]]*\]|\{[^{}]*\}", "", flach) # Klammern (auch Lambdas darin) weg
        k = re.search(r"\b(return|continue|break)\b[^;]*;\s*\w", flach)
        if k and flach.count(")") <= flach.count("("): n += 1; print("%s:%d: Anweisung hinter %s läuft nie\n    %s" % (f, i + 1, k.group(1), a.strip()[:160]))
print("EINZEILER Funde:", n); sys.exit(1 if n else 0)
