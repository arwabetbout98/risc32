# run_regression.py : lance tous les tests du dossier tests/ avec tb_cpu
import subprocess
import sys
import shutil
from pathlib import Path

# ---------- les chemins, relatifs au depot (marche sur n'importe quelle machine) ----------
ROOT    = Path(__file__).resolve().parent.parent   # le dossier du depot (parent de scripts/)
SRC     = ROOT / "rtl"
TB      = ROOT / "tb" / "tb_cpu.sv"
TESTS   = ROOT / "tests"
SIM_DIR = ROOT / "build" / "sim"                   # fichiers de travail de xsim (non versionnes)

# ---------- les fichiers du CPU (les memes que dans la commande xvlog) ----------
RTL = ["ALU", "CPU_TOP", "DMEM", "EX_MEM_REG", "EX_stage", "Hazard_unit",
       "ID_EX_REG", "ID_Stage", "IF_ID_REG", "IF_stage", "IMEM", "MEM_Stage",
       "MEM_WB_REG", "Mux_3", "Regfile", "Taken_unit", "WB_Stage", "ader",
       "comparateur", "controle", "decode", "forwarding_unit", "load", "mux2",
       "pc_reg"]

# ---------- lancer une commande dans sim_cli et recuperer ce qu'elle affiche ----------
def run(cmd):
    return subprocess.run(cmd, cwd=SIM_DIR, capture_output=True, text=True)

# ---------- 0. verifier que les outils Vivado sont accessibles ----------
if shutil.which("xsim") is None:
    print("xsim introuvable : lance d'abord le script d'environnement de Vivado, par exemple")
    print("  source <dossier_vivado>/2024.1/settings64.sh")
    sys.exit(1)
SIM_DIR.mkdir(parents=True, exist_ok=True)
shutil.copy(SRC / "program.mem", SIM_DIR)          # programme par defaut de l'IMEM (evite un warning)

# ---------- 1. compiler (xvlog) et construire (xelab), une seule fois ----------
print("Compilation du CPU et de tb_cpu ...")
files = [str(SRC / f"{m}.sv") for m in RTL] + [str(TB)]
r = run(["xvlog", "-sv"] + files)
if r.returncode != 0:
    print(r.stdout)
    print("ERREUR pendant xvlog")
    sys.exit(1)
r = run(["xelab", "tb_cpu", "-s", "tb_cpu_snap"])
if r.returncode != 0:
    print(r.stdout)
    print("ERREUR pendant xelab")
    sys.exit(1)

# ---------- 2. trouver tous les tests (un .mem qui a son .exp) ----------
tests = sorted(p.stem for p in TESTS.glob("*.mem") if (TESTS / (p.stem + ".exp")).exists())
print(f"{len(tests)} tests trouves\n")

# ---------- 3. lancer chaque test ----------
passed = 0
failed = []
for name in tests:
    r = run(["xsim", "tb_cpu_snap", "-R",
             "-testplusarg", f"TEST={name}",
             "-testplusarg", f"TEST_DIR={TESTS}/"])
    lines   = r.stdout.splitlines()
    result  = [l for l in lines if l.startswith("RESULT")]
    details = [l.strip() for l in lines if "FAIL" in l and not l.startswith("RESULT")]

    if result and result[0].startswith("RESULT PASS"):
        cyc = result[0].split()[3]
        print(f"PASS  {name:<20} {cyc:>4} cycles")
        passed += 1
    else:
        print(f"FAIL  {name:<20} {result[0] if result else '(pas de ligne RESULT)'}")
        for d in details:
            print("        " + d)
        failed.append(name)

# ---------- 4. le resume ----------
print("=" * 45)
print(f"{passed} / {len(tests)} tests passes")
if failed:
    print("Echecs : " + ", ".join(failed))
    sys.exit(1)
print("REGRESSION OK")
