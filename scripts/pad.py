import sys

NOP = "00000013"

# ---------- lire un .mem : renvoie la liste des instructions (hexa) ----------
def read_mem(path):
    instrs = []
    with open(path) as f:
        for line in f:
            code = line.split("//")[0].strip()   # enlever le commentaire et les espaces
            if code != "":
                instrs.append(code)
    return instrs

# ---------- compter les stalls load-use (meme regle que Hazard_unit.sv) ----------
def count_stalls(instrs):
    stalls = 0
    for i in range(len(instrs) - 1):
        a = int(instrs[i], 16)        # l'instruction
        b = int(instrs[i + 1], 16)    # l'instruction suivante
        if (a & 0x7F) == 0x03:        # opcode 0000011 = load
            rd  = (a >> 7)  & 0x1F    # bits 11-7
            rs1 = (b >> 15) & 0x1F    # bits 19-15
            rs2 = (b >> 20) & 0x1F    # bits 24-20
            if rd != 0 and (rd == rs1 or rd == rs2):
                stalls += 1
    return stalls

# ---------- lire un .exp : renvoie les lignes a recopier + les cycles ----------
def read_exp(path):
    checks, cycles = [], None
    with open(path) as f:
        for line in f:
            line = line.strip()
            if line.startswith("cycles"):
                cycles = int(line.split()[1])            # "cycles 11" -> 11
            elif line != "" and not line.startswith("#"):
                checks.append(line)                      # "x3 0000002A", "mem 8 ..."
    return checks, cycles

# ---------- pour chaque test donne dans la commande ----------
for name in sys.argv[1:]:
    instrs = read_mem(name + ".mem")
    checks, cycles0 = read_exp(name + ".exp")
    stalls = count_stalls(instrs)
    n = len(instrs)

    for p in [1, 2, 3]:
        # 1. le .mem avec p nop apres chaque instruction (sauf la derniere)
        with open(f"{name}_p{p}.mem", "w") as f:
            for i, code in enumerate(instrs):
                f.write(code + "\n")
                if i < n - 1:
                    for _ in range(p):
                        f.write(NOP + "   // nop (padding)\n")

        # 2. le .exp : memes registres/memoire, cycles recalcules
        cycles = cycles0 + p * (n - 1) - stalls
        with open(f"{name}_p{p}.exp", "w") as f:
            f.write(f"# {name} avec {p} nop de padding\n")
            for line in checks:
                f.write(line + "\n")
            f.write(f"cycles {cycles}\n")

        print(f"{name}_p{p} : {n + p * (n - 1)} instructions, {cycles} cycles")
