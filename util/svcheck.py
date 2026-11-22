#!/usr/bin/env python3
"""Elaborate a SystemVerilog file set with slang and dump facts about it.

usage: svcheck.py --top TOP [--incdir DIR] [--json OUT] FILE...

Prints diagnostics (errors and warnings) and writes a JSON summary:
  hierarchy : {instance path: definition name}
  ports     : {definition name: [[port, direction], ...]}
"""
import argparse
import json
import sys

import pyslang
from pyslang import ast


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--top", required=True)
    ap.add_argument("--incdir", action="append", default=[])
    ap.add_argument("--json")
    ap.add_argument("--single-unit", action="store_true")
    ap.add_argument("--define", "-D", action="append", default=[])
    ap.add_argument("--timescale", default="1ns/1ps")
    ap.add_argument("--filelist", action="append", default=[],
                    help="text file with one source path per line")
    ap.add_argument("files", nargs="*")
    a = ap.parse_args()
    for fl in a.filelist:
        for line in open(fl):
            line = line.strip()
            if line and not line.startswith(("#", "//")):
                a.files.append(line)
    if not a.files:
        ap.error("no source files given")

    d = pyslang.driver.Driver()
    d.addStandardArgs()
    cmd = ["slang", "--top", a.top, "-Wno-unused", "--error-limit", "200",
           "--timescale", a.timescale]
    if a.single_unit:
        cmd.append("--single-unit")
    for dfn in a.define:
        cmd += ["-D", dfn]
    for inc in a.incdir:
        cmd += ["-I", inc]
    cmd += a.files
    if not d.parseCommandLine(" ".join(cmd)):
        print("command line rejected")
        return 2
    if not d.processOptions():
        return 2
    d.parseAllSources()
    comp = d.createCompilation()
    d.reportCompilation(comp, False)  # prints diagnostics
    diags = comp.getAllDiagnostics()
    errors = [x for x in diags if x.isError()]
    hist = {}
    for x in diags:
        k = repr(x.code)
        hist[k] = hist.get(k, 0) + 1
    print(f"diagnostics: {len(diags)} total, {len(errors)} errors")

    hierarchy, ports = {}, {}

    def on_sym(sym):
        if sym.kind == ast.SymbolKind.Instance:
            hierarchy[sym.hierarchicalPath] = sym.definition.name
            name = sym.definition.name
            if name not in ports:
                ports[name] = [
                    [pt.name, str(pt.direction).split(".")[-1]]
                    for pt in sym.body.portList
                    if hasattr(pt, "direction")
                ]

    comp.getRoot().visit(on_sym)

    print(f"instances: {len(hierarchy)}, definitions: {len(ports)}")
    if a.json:
        with open(a.json, "w") as f:
            json.dump({"hierarchy": hierarchy, "ports": ports,
                       "errors": len(errors), "diags": len(diags), "hist": hist}, f,
                      indent=1, sort_keys=True)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
