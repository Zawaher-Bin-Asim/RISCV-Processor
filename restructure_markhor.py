#!/usr/bin/env python3
"""
restructure_markhor.py -- turn the flat RISCV-Processor repo into the Markhor layout.

Run from the repository root, one stage at a time, and commit between stages:

  python3 restructure_markhor.py --stage a   # layout, one module per file, mkr_ names, headers -> packages
  python3 restructure_markhor.py --stage b   # remove absolute simulation paths ($readmemh / $writememh)
  python3 restructure_markhor.py --stage c   # port naming: clk_i, rst_ni, <name>_i / <name>_o   (needs pyslang)

Options:
  --prefix mkr    module/file prefix (default: mkr)
  --dry-run       print what would happen, change nothing

Stage a is logic-neutral: it renames, moves, splits files and replaces `include
of headers with package imports. Stage b is the only stage that changes
behaviour (simulation memory initialisation). Stage c renames ports only.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path.cwd()

# --------------------------------------------------------------------------
# Rename tables
# --------------------------------------------------------------------------
# old module name -> (new suffix, destination folder)
MODULES = {
    # core
    "pipline":        ("core",           "rtl/core"),      # sic: original typo
    "datapath":       ("datapath",       "rtl/core"),
    "controller":     ("control_unit",   "rtl/core"),
    "fetch":          ("if_stage",       "rtl/core"),
    "pc":             ("pc_reg",         "rtl/core"),
    "decode":         ("id_stage",       "rtl/core"),
    "reg_file":       ("regfile",        "rtl/core"),
    "imm_gen":        ("imm_gen",        "rtl/core"),
    "execute":        ("ex_stage",       "rtl/core"),
    "alu":            ("alu",            "rtl/core"),
    "branch_comp":    ("branch_comp",    "rtl/core"),
    "lsu_unit":       ("lsu",            "rtl/core"),
    "writeback":      ("wb_stage",       "rtl/core"),
    "hazard_unit":    ("hazard_unit",    "rtl/core"),
    "forwarding_mux": ("forwarding_mux", "rtl/core"),
    "csr_reg_file":   ("csr_regfile",    "rtl/core"),
    # four byte-identical 2:1 muxes collapse into one
    "pc_mux21":       ("mux2",           "rtl/core"),
    "csr_mux21":      ("mux2",           "rtl/core"),
    "reg_mux21":      ("mux2",           "rtl/core"),
    "mux":            ("mux2",           "rtl/core"),
    # memories
    "instr_mem":      ("instr_mem",      "rtl/mem"),
    "memory":         ("data_mem",       "rtl/mem"),
    # uart peripheral
    "uart":           ("uart_top",            "rtl/periph/uart"),
    "uart_registers": ("uart_regs",           "rtl/periph/uart"),
    "baud_rate":      ("uart_baud_gen",       "rtl/periph/uart"),
    "tx_controller":  ("uart_tx_ctrl",        "rtl/periph/uart"),
    "tx_datapath":    ("uart_tx_dp",          "rtl/periph/uart"),
    "piso":           ("uart_piso",           "rtl/periph/uart"),
    "tx_counter":     ("uart_tx_counter",     "rtl/periph/uart"),
    "tx_mux":         ("uart_tx_mux",         "rtl/periph/uart"),
    "rx_controller":  ("uart_rx_ctrl",        "rtl/periph/uart"),
    "rx_datapath":    ("uart_rx_dp",          "rtl/periph/uart"),
    "sipo":           ("uart_sipo",           "rtl/periph/uart"),
    "bit_counter":    ("uart_bit_counter",    "rtl/periph/uart"),
    "sample_counter": ("uart_sample_counter", "rtl/periph/uart"),
}

TB_MODULE = ("pip_tb", "tb_{p}_core")

# Types are renamed only where they are *declared as the type of a variable*:
# the repo has variables named exactly like their type (e.g. `pip_dp_fetch
# pip_dp_fetch;`), which stops compiling once the type comes from a package.
TYPES = {
    "pip_dp_fetch":   "{p}_pipe_fetch_t",
    "pip_dp_decode":  "{p}_pipe_decode_t",
    "pip_dp_execute": "{p}_pipe_execute_t",
    "pip_dp_memory":  "{p}_pipe_memory_t",
    "LSU_OUTPUTS":    "{p}_lsu_out_t",
    "UART_REGFILE":   "{p}_uart_regfile_t",
    "csr_registers":  "{p}_csr_addr_e",
    "uart_registers_e": "{p}_uart_reg_addr_e",
}

# stage c: spelling fixes applied while renaming ports
PORT_TYPOS = {"interuppt": "interrupt"}

FILE_MOVES = {
    "src/main.txt":   "sw/programs/uart_demo/imem.hex",
    "src/memory.mem": "sw/programs/uart_demo/dmem.hex",
}

DRY = False
LOG = []          # (kind, old, new) rows for docs/RENAME_MAP.md


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------
def say(msg):
    print(msg)


def has_git():
    return (ROOT / ".git").exists()


def write(path, text):
    path = ROOT / path
    if DRY:
        say(f"  write {path.relative_to(ROOT)}")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def move(src, dst):
    s, d = ROOT / src, ROOT / dst
    say(f"  move  {src} -> {dst}")
    LOG.append(("file", str(src), str(dst)))
    if DRY:
        return
    d.parent.mkdir(parents=True, exist_ok=True)
    if has_git():
        subprocess.run(["git", "mv", str(s), str(d)], check=True)
    else:
        s.rename(d)


_CM = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"', re.S)


def blank(text):
    """Same text with comments and string literals replaced by spaces
    (offsets and newlines preserved)."""
    return _CM.sub(lambda m: re.sub(r"[^\n]", " ", m.group(0)), text)


def split_modules(text):
    """-> (preamble, [ {name, lead, text} ... ])"""
    b = blank(text)
    starts = [(m.start(), m.group(1))
              for m in re.finditer(r"(?m)^[ \t]*module\s+(\w+)", b)]
    ends = [m.end() for m in re.finditer(r"\bendmodule\b", b)]
    if len(starts) != len(ends) or not starts:
        raise SystemExit("could not pair module/endmodule")
    preamble = text[:starts[0][0]]
    blocks, prev_end = [], None
    for (s, name), e in zip(starts, ends):
        lead = "" if prev_end is None else text[prev_end:s]
        blocks.append({"name": name, "lead": lead.strip("\n"), "text": text[s:e]})
        prev_end = e
    return preamble, blocks


def clean_preamble(pre):
    keep = [ln for ln in pre.splitlines()
            if not re.match(r"\s*`(include|timescale)\b", ln)]
    return "\n".join(keep).strip("\n")


# --------------------------------------------------------------------------
# stage a
# --------------------------------------------------------------------------
def build_packages(p):
    """Turn sc.svh / pip.svh / csr.svh into packages. Returns
    {pkgname: (src_header_or_None, text)} and {pkgname: identifier set}."""
    def body(path):
        t = (ROOT / path).read_text()
        t = re.sub(r"(?m)^\s*`(ifndef|define|endif|include)\b.*$", "", t)
        return t.strip("\n")

    def rename_types(t):
        for old, new in TYPES.items():
            t = re.sub(r"\}\s*" + old + r"\s*;", "} " + new.format(p=p) + ";", t)
        return t

    sc, pip, csr = body("src/sc.svh"), body("src/pip.svh"), body("src/csr.svh")

    m = re.search(r"typedef\s+enum\s+logic\s*\[31:0\]\s*\{.*?\}\s*uart_registers_e\s*;", sc, re.S)
    uart_enum = m.group(0)
    sc = sc.replace(uart_enum, "")
    m = re.search(r"typedef\s+struct\s+packed\s*\{.*?\}\s*UART_REGFILE\s*;", pip, re.S)
    uart_struct = m.group(0)
    pip = pip.replace(uart_struct, "")

    def pkg(name, doc, content, imports=()):
        imp = "".join(f"    import {i}::*;\n" for i in imports)
        content = rename_types(content).strip("\n")
        return f"// {doc}\npackage {name};\n{imp}\n{content}\n\nendpackage : {name}\n"

    pk = {
        f"{p}_pkg": ("src/sc.svh",
                     pkg(f"{p}_pkg", "Global parameters and enumerations (was src/sc.svh)", sc)),
        f"{p}_csr_pkg": ("src/csr.svh",
                         pkg(f"{p}_csr_pkg", "CSR addresses and CSR opcodes (was src/csr.svh)", csr)),
        f"{p}_pipe_pkg": ("src/pip.svh",
                          pkg(f"{p}_pipe_pkg", "Pipeline-register structs (was src/pip.svh)", pip,
                              imports=[f"{p}_pkg"])),
        f"{p}_uart_pkg": (None,
                          pkg(f"{p}_uart_pkg", "UART register map and register-file struct "
                                               "(split out of src/sc.svh and src/pip.svh)",
                              uart_enum + "\n\n" + uart_struct, imports=[f"{p}_pkg"])),
    }
    idents = {}
    for name, (_, text) in pk.items():
        b = blank(text)
        ids = set(re.findall(r"(\w+)\s*=", b))                    # parameters + enum members
        ids |= set(re.findall(r"\}\s*(\w+)\s*;", b))              # typedef names
        idents[name] = ids
    return pk, idents


def stage_a(p):
    say("stage a: layout, module split, renames, packages")
    src = ROOT / "src"
    if not src.is_dir():
        raise SystemExit("no src/ directory here - run from the repo root")

    pk, idents = build_packages(p)
    pkg_order = [f"{p}_pkg", f"{p}_csr_pkg", f"{p}_uart_pkg", f"{p}_pipe_pkg"]
    new_name = {old: f"{p}_{suf}" for old, (suf, _) in MODULES.items()}
    dest = {old: f"{folder}/{new_name[old]}.sv" for old, (_, folder) in MODULES.items()}

    # parse every source file first (before anything moves)
    parsed = {}
    for f in sorted(src.glob("*.sv")):
        pre, blocks = split_modules(f.read_text())
        parsed[f] = (pre, blocks)
    seen = {b["name"] for _, bl in parsed.values() for b in bl}
    unknown = sorted(seen - set(MODULES))
    if unknown:
        raise SystemExit(f"modules not in rename table: {unknown}")

    # the four muxes must really be identical, otherwise do not merge them
    mux_bodies = {}
    for _, bl in parsed.values():
        for b in bl:
            if MODULES[b["name"]][0] == "mux2":
                t = re.sub(r"\s+", "", blank(b["text"]))
                t = t.replace("module" + b["name"], "module@")
                mux_bodies[b["name"]] = t
    if len(set(mux_bodies.values())) != 1:
        raise SystemExit(f"mux modules differ, not merging: {sorted(mux_bodies)}")

    inst_re = re.compile(
        r"(?m)^([ \t]*)(" + "|".join(sorted(MODULES, key=len, reverse=True)) +
        r")(\s+(?:#\s*\([^;]*?\)\s*)?\w+\s*\()")
    type_re = {old: re.compile(r"(?m)^(\s*)" + old + r"(\s+\w+\s*;)") for old in TYPES}
    hdr_re = re.compile(r"(?m)^(\s*module\s+)(\w+)(\s*)\(")

    def transform(block_text, newname):
        t = inst_re.sub(lambda m: m.group(1) + new_name[m.group(2)] + m.group(3), block_text)
        for old, rx in type_re.items():
            t = rx.sub(lambda m, o=old: m.group(1) + TYPES[o].format(p=p) + m.group(2), t)
        used = set(re.findall(r"[A-Za-z_]\w*", blank(t)))
        imports = [k for k in pkg_order if idents[k] & used]
        imp = "".join(f"    import {k}::*;\n" for k in imports)
        t, n = hdr_re.subn(lambda m: f"{m.group(1)}{newname}\n{imp}(", t, count=1)
        if n != 1:
            raise SystemExit(f"module header not recognised for {newname}")
        return t

    # 1. files: git mv the primary module's file so history follows it
    written = set()
    for f, (pre, blocks) in parsed.items():
        primary = blocks[0]["name"]
        target = dest[primary]
        rel = f.relative_to(ROOT)
        if target not in written:
            move(rel, target)
        else:
            say(f"  note  {rel}: primary module merged into {target}")
        for i, b in enumerate(blocks):
            old = b["name"]
            tgt = dest[old]
            LOG.append(("module", old, new_name[old]))
            if tgt in written:
                continue
            head = []
            if i == 0:
                pc = clean_preamble(pre)
                if pc:
                    head.append(pc)
            elif MODULES[old][0] == "mux2":
                head.append("// 2:1 mux. Replaces the four identical copies pc_mux21, csr_mux21,\n"
                            "// reg_mux21 and mux that the flat repo had.")
            elif b["lead"].strip():
                head.append(b["lead"])
            head.append(transform(b["text"], new_name[old]))
            write(tgt, "\n\n".join(h for h in head if h.strip()) + "\n")
            written.add(tgt)

    # 2. packages (git mv the headers they came from)
    for name, (hdr, text) in pk.items():
        target = f"rtl/pkg/{name}.sv"
        if hdr:
            move(hdr, target)
        write(target, text)
        LOG.append(("package", hdr or "(new)", name))
    for old, new in TYPES.items():
        LOG.append(("type", old, new.format(p=p)))

    # 3. non-RTL files
    for old, new in FILE_MOVES.items():
        if (ROOT / old).exists():
            move(old, new)

    # 4. testbench
    tb = ROOT / "test/tb_pip.sv"
    if tb.exists():
        t = tb.read_text()
        old_tb, new_tb = TB_MODULE[0], TB_MODULE[1].format(p=p)
        t = re.sub(r"\bmodule\s+" + old_tb + r"\b", "module " + new_tb, t)
        t = inst_re.sub(lambda m: m.group(1) + new_name[m.group(2)] + m.group(3), t)
        move("test/tb_pip.sv", f"dv/tb/{new_tb}.sv")
        write(f"dv/tb/{new_tb}.sv", t)
        LOG.append(("module", old_tb, new_tb))

    # 5. scaffolding
    pkg_files = [f"rtl/pkg/{n}.sv" for n in pkg_order]
    rtl = sorted({d for d in written} - set(pkg_files))
    write("filelists/%s_core.f" % p,
          "# RTL file list, dependency order (packages first)\n" +
          "\n".join(pkg_files + rtl) + "\n")
    write(".gitignore", "obj_dir/\n*.vcd\n*.fst\n*.wdb\n*.jou\n*.log\nxsim.dir/\n.Xil/\n"
                        "*.pb\n__pycache__/\nbuild/\n")
    write("dv/README.md",
          "# Simulation\n\n"
          "Memories are initialised from plusargs (see stage b of the restructure):\n\n"
          "    +MKR_IMEM_INIT=sw/programs/uart_demo/imem.hex\n"
          "    +MKR_DMEM_INIT=sw/programs/uart_demo/dmem.hex\n\n"
          "Optional data-memory dump on every store: `+MKR_DMEM_DUMP=<file>`.\n")
    write(".github/workflows/check.yml",
          "name: check\n"
          "on: [push, pull_request]\n"
          "jobs:\n"
          "  elaborate:\n"
          "    runs-on: ubuntu-latest\n"
          "    steps:\n"
          "      - uses: actions/checkout@v4\n"
          "      - uses: actions/setup-python@v5\n"
          "        with:\n"
          "          python-version: '3.12'\n"
          "      - run: pip install pyslang\n"
          "      - name: Elaborate (simulation view)\n"
          f"        run: python util/svcheck.py --top {p}_core --filelist filelists/{p}_core.f\n"
          "      - name: Elaborate (synthesis view)\n"
          f"        run: python util/svcheck.py --top {p}_core -D SYNTHESIS --filelist filelists/{p}_core.f\n")
    for d in ("docs", "flow"):
        write(f"{d}/.gitkeep", "")
    chk = Path(__file__).with_name("svcheck.py")
    if chk.exists():
        write("util/svcheck.py", chk.read_text())
    else:
        say("  note  svcheck.py not found next to this script; util/ left empty")
    say("stage a done. Check: python3 util/svcheck.py --top %s_core --filelist filelists/%s_core.f" % (p, p))


# --------------------------------------------------------------------------
# stage b
# --------------------------------------------------------------------------
def stage_b(p):
    say("stage b: remove absolute simulation paths")
    for rel, arr, tag in ((f"rtl/mem/{p}_instr_mem.sv", "inst_mem", "IMEM"),
                          (f"rtl/mem/{p}_data_mem.sv", "memory", "DMEM")):
        f = ROOT / rel
        t = f.read_text()
        # parameter on the module header (after the package import line)
        t, n = re.subn(r"(module\s+\w+\s+(?:import\s+[^;]+;\s*)+)\(",
                       r'\1#(\n    parameter string INIT_FILE = ""\n) (', t, count=1)
        assert n == 1, rel
        rd = re.compile(r'\$readmemh\(\s*"[^"]*"\s*,\s*' + arr + r"\s*\)\s*;")
        assert rd.search(t), f"{rel}: no $readmemh found"
        t = rd.sub(lambda m: (
            f'if (INIT_FILE != "") $readmemh(INIT_FILE, {arr});\n'
            f"`ifndef SYNTHESIS\n"
            f"        // simulation override: +{p.upper()}_{tag}_INIT=<file>\n"
            f"        begin\n"
            f"            string f;\n"
            f'            if ($value$plusargs("{p.upper()}_{tag}_INIT=%s", f)) $readmemh(f, {arr});\n'
            f"        end\n"
            f"`endif"), t)
        wr = re.compile(r'\$writememh\(\s*"[^"]*"\s*,\s*' + arr + r"\s*\)\s*;")
        if wr.search(t):
            t = wr.sub(lambda m: (
                f"`ifndef SYNTHESIS\n"
                f"            // simulation-only dump: +{p.upper()}_{tag}_DUMP=<file>\n"
                f"            begin\n"
                f"                string f;\n"
                f'                if ($value$plusargs("{p.upper()}_{tag}_DUMP=%s", f)) $writememh(f, {arr});\n'
                f"            end\n"
                f"`endif"), t)
        if not DRY:
            f.write_text(t)
        say(f"  edited {rel}")
        LOG.append(("note", rel,
                    f"absolute `$readmemh` path replaced by `INIT_FILE` parameter (default empty) "
                    f"and `+{p.upper()}_{tag}_INIT=<file>` plusarg"
                    + (f"; `$writememh` on every store now only runs with `+{p.upper()}_{tag}_DUMP=<file>`"
                       if tag == "DMEM" else "")))
    say("stage b done.")


# --------------------------------------------------------------------------
# stage c
# --------------------------------------------------------------------------
def port_new_name(name, direction):
    base = PORT_TYPOS.get(name, name)
    if name == "clk":
        return "clk_i"
    if name == "reset":
        return "rst_ni"
    suf = {"In": "_i", "Out": "_o", "InOut": "_io"}[direction]
    return base + suf


def discover_ports(p):
    try:
        import pyslang
        from pyslang import ast
    except ImportError:
        raise SystemExit("stage c needs pyslang:  pip install pyslang")
    files = sorted(str(f) for f in (ROOT / "rtl").rglob("*.sv")) + \
        sorted(str(f) for f in (ROOT / "dv/tb").glob("*.sv"))
    d = pyslang.driver.Driver()
    d.addStandardArgs()
    d.parseCommandLine(" ".join(["slang", "--top", f"tb_{p}_core", "--timescale", "1ns/1ps",
                                 "-Wno-unused"] + files))
    d.processOptions()
    d.parseAllSources()
    comp = d.createCompilation()
    errs = [x for x in comp.getAllDiagnostics() if x.isError()]
    if errs:
        raise SystemExit("tree does not elaborate; run stages a/b first and fix errors")
    ports = {}

    def on(sym):
        if sym.kind == ast.SymbolKind.Instance and sym.definition.name not in ports:
            ports[sym.definition.name] = [
                (pt.name, str(pt.direction).split(".")[-1]) for pt in sym.body.portList
                if hasattr(pt, "direction")]
    comp.getRoot().visit(on)
    return ports


def stage_c(p):
    say("stage c: port naming")
    ports = discover_ports(p)
    maps = {m: {n: port_new_name(n, d) for n, d in pl} for m, pl in ports.items()}
    ident = re.compile(r"(?<![\w.$`'])([A-Za-z_]\w*)(?!\w)")
    conn = re.compile(r"(?<![\w\]\)])\.\s*(\w+)(\s*\()")
    inst = re.compile(r"(?m)^[ \t]*(" + p + r"_\w+)\s+(?:#\s*\([^;]*?\)\s*)?(\w+)\s*\(")

    files = sorted((ROOT / "rtl").rglob("*.sv")) + sorted((ROOT / "dv/tb").glob("*.sv"))
    for f in files:
        text = f.read_text()
        b = blank(text)
        mod = re.search(r"(?m)^\s*module\s+(\w+)", b)
        if not mod or mod.group(1) not in maps and not mod.group(1).startswith("tb_"):
            continue                        # packages
        mname = mod.group(1)
        own = maps.get(mname, {})
        edits = []
        # pass 1: references to this module's own ports (not after a dot)
        for m in ident.finditer(b):
            if m.group(1) in own:
                edits.append((m.start(1), m.end(1), own[m.group(1)]))
        # collision check
        toks = set(re.findall(r"[A-Za-z_]\w*", b))
        for o, n in own.items():
            if n in toks and n != o:
                raise SystemExit(f"{mname}: new port name {n} already used")
        # pass 2: named connections of child instances
        for m in inst.finditer(b):
            child = m.group(1)
            if child not in maps:
                continue
            i, depth = m.end() - 1, 0
            j = i
            while True:
                depth += (b[j] == "(") - (b[j] == ")")
                if depth == 0:
                    break
                j += 1
            for c in conn.finditer(b, i + 1, j):
                if c.group(1) in maps[child]:
                    edits.append((c.start(1), c.end(1), maps[child][c.group(1)]))
        for s, e, new in sorted(edits, reverse=True):
            text = text[:s] + new + text[e:]
        if edits and not DRY:
            f.write_text(text)
        say(f"  {f.relative_to(ROOT)}: {len(edits)} edits")
    for m, mp in sorted(maps.items()):
        for o, n in mp.items():
            if o != n:
                LOG.append(("port", f"{m}.{o}", n))
    say("stage c done.")


# --------------------------------------------------------------------------
# report
# --------------------------------------------------------------------------
def write_report(stage):
    rows = {k: [] for k in ("file", "module", "package", "type", "port", "note")}
    for kind, a, b in LOG:
        rows[kind].append((a, b))
    titles = {"file": "File moves", "module": "Module renames", "package": "Headers to packages",
              "type": "Type renames (declaration sites)", "port": "Port renames",
              "note": "Behaviour changes"}
    heading = {"a": "Stage a - layout, module names, packages",
               "b": "Stage b - simulation memory paths",
               "c": "Stage c - port names"}[stage]
    out = [f"## {heading}"]
    for k, title in titles.items():
        if not rows[k]:
            continue
        out.append(f"\n### {title}\n\n| old | new |\n|---|---|")
        out += [f"| `{a}` | {b if k == 'note' else '`' + b + '`'} |" for a, b in sorted(set(rows[k]))]
    path = ROOT / "docs" / "RENAME_MAP.md"
    if stage == "a" or not path.exists():
        text = "# Markhor rename map\n\nGenerated by restructure_markhor.py.\n\n"
    else:
        text = path.read_text().rstrip("\n") + "\n\n"
    if not DRY:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text + "\n".join(out) + "\n")
    say("  wrote docs/RENAME_MAP.md")


def main():
    global DRY
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", required=True, choices=["a", "b", "c"])
    ap.add_argument("--prefix", default="mkr")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    DRY = a.dry_run
    {"a": stage_a, "b": stage_b, "c": stage_c}[a.stage](a.prefix)
    write_report(a.stage)


if __name__ == "__main__":
    sys.exit(main())
