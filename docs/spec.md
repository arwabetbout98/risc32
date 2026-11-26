# RISC-32 : spécification v1.0

Processeur RISC-V **RV32I** pipeliné à **5 étages**, version standard des manuels.
Objectif de la v1 : **un pipeline simple, correct et compréhensible**. Les optimisations viendront dans les versions suivantes (voir §11).

---

## 1. Les choix de la v1

| # | Question | Choix v1 | Pourquoi |
|---|---|---|---|
| 1 | Jeu d'instructions | **RV32I** (37 instructions) + `ECALL`/`EBREAK` pour arrêter | Le minimum de RISC-V |
| 2 | Étages de pipeline | **5** : IF, ID, EX, MEM, WB | Le modèle standard |
| 3 | Instructions par cycle | **1** (scalaire) | Simple |
| 4 | Ordre | **In-order** | Simple |
| 5 | Mémoire | **Harvard** : 2 mémoires séparées | Évite le conflit IF / MEM |
| 6 | Aléas | **Forwarding + stall + flush** | Le minimum pour être correct et rapide |
| 7 | Support | **Simulation** (pas de carte) | Pas de carte FPGA pour l'instant |
| 8 | Fréquence | Pas d'objectif en v1 | On la mesurera plus tard avec Yosys |
| 9 | Logiciel | Programmes en assembleur | Le C viendra plus tard |

Ce qui n'est **pas** dans la v1 : interruptions, CSR, cache, MMU, extension M, prédiction de branchement.

---

## 2. Vue d'ensemble

```
   IF            ID              EX                MEM            WB
┌────┐┌────┐ ║ ┌───────┐ ║ ┌─────┐ ┌─────┐  ║ ┌─────────┐  ║ ┌─────┐
│ PC ││IMEM│►║►│Decode │►║►│ Fwd │►│ ALU │─►║►│  DMEM   │─►║►│ MUX │──┐
└────┘└────┘ ║ │Regs   │ ║ │ MUX │ └─────┘  ║ │LoadExt  │  ║ └─────┘  │
  ▲          ║ │Control│ ║ └─────┘ ┌─────┐  ║ └─────────┘  ║          │
  │          ║ │ImmGen │ ║         │Comp │  ║              ║          │
  │          ║ └───────┘ ║         └─────┘  ║              ║          │
  │        IF/ID       ID/EX              EX/MEM         MEM/WB       │
  │                                                                   │
  └──── next_pc (PC+4 ou cible du saut)   écriture dans les registres ◄┘

  + Hazard unit (stall)   + Forwarding unit   + Flush (sauts)
```

Le schéma détaillé est celui de la page interactive. La v1 suit cette architecture.

---

## 3. Les instructions supportées

| Type | Instructions |
|---|---|
| Calcul registre-registre (R) | `add sub and or xor sll srl sra slt sltu` |
| Calcul avec constante (I) | `addi andi ori xori slli srli srai slti sltiu` |
| Load (I) | `lb lh lw lbu lhu` |
| Store (S) | `sb sh sw` |
| Branchement (B) | `beq bne blt bge bltu bgeu` |
| Saut (J / I) | `jal jalr` |
| Constante haute (U) | `lui auipc` |
| Système | `ecall ebreak` → **arrêt** du processeur (`halt = 1`) |
| | `fence` → ne fait rien (nop) |

Accès mémoire mal alignés (par exemple `lw` à une adresse non multiple de 4) : **non supportés** dans la v1, le programme ne doit pas en faire.

---

## 4. Les mémoires

| Mémoire | Taille | Lecture | Écriture | Adresse utilisée |
|---|---|---|---|---|
| **IMEM** (instructions) | 1024 × 32 bits = 4 Ko | **combinatoire** (immédiate) | aucune (lecture seule) | `PC[11:2]` |
| **DMEM** (données) | 1024 × 32 bits = 4 Ko | **combinatoire** (immédiate) | au front d'horloge | `adresse[11:2]` |

- Chaque mémoire commence à l'adresse 0. Elles sont séparées (Harvard).
- L'IMEM est remplie au démarrage depuis un fichier `program.hex` (`$readmemh`).
- **Stores** : la DMEM a 4 « byte enables » (un par octet) :
  - `sb` écrit 1 octet, choisi par `adresse[1:0]` ;
  - `sh` écrit 2 octets, choisis par `adresse[1]` ;
  - `sw` écrit les 4 octets.
- **Loads** : la DMEM rend toujours le mot entier. Le module **Load extend** extrait l'octet ou le demi-mot puis l'étend :
  - `lb`, `lh` : extension de **signe** ;
  - `lbu`, `lhu` : extension par des **zéros**.

---

## 5. Les 5 étages

### IF : Fetch
- L'IMEM lit l'instruction à l'adresse `PC`.
- `pc_plus4 = PC + 4`.
- Au front d'horloge, le PC prend `next_pc` (voir §8).

### ID : Decode
- Extraction des champs de l'instruction :

| Champ | Bits |
|---|---|
| `opcode` | `[6:0]` |
| `rd` | `[11:7]` |
| `funct3` | `[14:12]` |
| `rs1` | `[19:15]` |
| `rs2` | `[24:20]` |
| `funct7` | `[31:25]` |

- **Control** produit les signaux de contrôle (§7).
- **Regfile** lit `rs1` et `rs2`.
- **ImmGen** reconstruit l'immédiat selon le format :

| Format | Utilisé par | Immédiat (32 bits, signe étendu) |
|---|---|---|
| I | addi, loads, jalr | `{{20{i[31]}}, i[31:20]}` |
| S | stores | `{{20{i[31]}}, i[31:25], i[11:7]}` |
| B | branchements | `{{19{i[31]}}, i[31], i[7], i[30:25], i[11:8], 1'b0}` |
| U | lui, auipc | `{i[31:12], 12'b0}` |
| J | jal | `{{11{i[31]}}, i[31], i[19:12], i[20], i[30:21], 1'b0}` |

### EX : Execute
- **Muxes de forwarding** A et B : choisissent la bonne valeur de rs1 et rs2 (§9).
- **Mux opérande A** (`AluSrcA`) : `rs1`, `PC` ou `0`.
- **Mux opérande B** (`AluSrcB`) : `rs2` ou `imm`.
- **ALU** : calcule le résultat (§6). Pour les sauts, elle calcule l'**adresse cible**.
- **Compare** : teste la condition de branchement sur rs1 et rs2 (forwardés).

### MEM : Memory
- La DMEM est lue ou écrite à l'adresse `alu_result`.
- **Load extend** prépare la donnée lue.

### WB : Write Back
- Mux final (`WbSel`) : résultat ALU, donnée chargée, ou `PC + 4`.
- Écriture dans le registre `rd` si `RegWrite = 1`.

---

## 6. L'ALU

| `AluCtrl` | Opération | Résultat |
|---|---|---|
| `0000` | ADD | a + b |
| `0001` | SUB | a − b |
| `0010` | AND | a & b |
| `0011` | OR | a \| b |
| `0100` | XOR | a ^ b |
| `0101` | SLL | a << b[4:0] |
| `0110` | SRL | a >> b[4:0] (logique) |
| `0111` | SRA | a >>> b[4:0] (arithmétique) |
| `1000` | SLT | (a < b signé) ? 1 : 0 |
| `1001` | SLTU | (a < b non signé) ? 1 : 0 |

---

## 7. Les signaux de contrôle

### Liste (16 bits)

| Signal | Bits | Rôle | Étage où il sert |
|---|---|---|---|
| `RegWrite` | 1 | Écrire dans `rd` | WB |
| `AluSrcA` | 2 | Opérande A : `00` = rs1, `01` = PC, `10` = 0 | EX |
| `AluSrcB` | 1 | Opérande B : `0` = rs2, `1` = imm | EX |
| `AluCtrl` | 4 | Opération de l'ALU (§6) | EX |
| `MemRead` | 1 | Instruction load | MEM (et Hazard) |
| `MemWrite` | 1 | Instruction store | MEM |
| `WbSel` | 2 | Résultat écrit : `00` = ALU, `01` = mémoire, `10` = PC+4 | WB |
| `Branch` | 1 | Branchement conditionnel | EX |
| `Jal` | 1 | Instruction `jal` | EX |
| `Jalr` | 1 | Instruction `jalr` | EX |
| `Halt` | 1 | `ecall` / `ebreak` | WB |

### Valeurs par instruction

| Instruction | opcode | RegWrite | AluSrcA | AluSrcB | AluCtrl | MemRead | MemWrite | WbSel | Branch | Jal | Jalr |
|---|---|---|---|---|---|---|---|---|---|---|---|
| R (`add`…) | `0110011` | 1 | rs1 | rs2 | selon funct3/funct7 | 0 | 0 | ALU | 0 | 0 | 0 |
| I (`addi`…) | `0010011` | 1 | rs1 | imm | selon funct3 (+funct7 pour srai) | 0 | 0 | ALU | 0 | 0 | 0 |
| Load | `0000011` | 1 | rs1 | imm | ADD | **1** | 0 | **MEM** | 0 | 0 | 0 |
| Store | `0100011` | 0 | rs1 | imm | ADD | 0 | **1** | – | 0 | 0 | 0 |
| Branch | `1100011` | 0 | **PC** | imm | ADD | 0 | 0 | – | **1** | 0 | 0 |
| `jal` | `1101111` | 1 | **PC** | imm | ADD | 0 | 0 | **PC+4** | 0 | **1** | 0 |
| `jalr` | `1100111` | 1 | rs1 | imm | ADD | 0 | 0 | **PC+4** | 0 | 0 | **1** |
| `lui` | `0110111` | 1 | **0** | imm | ADD | 0 | 0 | ALU | 0 | 0 | 0 |
| `auipc` | `0010111` | 1 | **PC** | imm | ADD | 0 | 0 | ALU | 0 | 0 | 0 |
| `fence` | `0001111` | 0 | – | – | – | 0 | 0 | – | 0 | 0 | 0 |
| `ecall`/`ebreak` | `1110011` | 0 | – | – | – | 0 | 0 | – | 0 | 0 | 0 |

`–` = sans importance. `ecall`/`ebreak` mettent `Halt = 1`. Un opcode inconnu est traité comme un nop (tous les signaux à 0).

**Correspondance funct3 / funct7 → AluCtrl** (types R et I) :

| funct3 | `000` | `001` | `010` | `011` | `100` | `101` | `110` | `111` |
|---|---|---|---|---|---|---|---|---|
| Opération | ADD (SUB si R et funct7[5]=1) | SLL | SLT | SLTU | XOR | SRL (SRA si funct7[5]=1) | OR | AND |

Attention : pour `addi`, funct7[5] n'existe pas (c'est un bit de l'immédiat). On ne regarde funct7[5] pour SUB que sur les instructions de type R.

---

## 8. Calcul du prochain PC

Le saut est décidé dans l'étage **EX**. Le processeur suppose toujours que le saut **n'est pas pris** : il charge PC+4 en attendant.

```
taken  = ex_Jal  OU  ex_Jalr  OU  (ex_Branch ET ex_cmp)

target = ex_Jalr ? (ex_alu_result & ~1) : ex_alu_result

next_pc =   target      si taken
            PC          si stall    (le PC ne bouge pas)
            PC + 4      sinon
```

**Compare** (`ex_cmp`), selon `funct3` :

| funct3 | Instruction | Condition |
|---|---|---|
| `000` | beq | rs1 == rs2 |
| `001` | bne | rs1 != rs2 |
| `100` | blt | rs1 < rs2 (signé) |
| `101` | bge | rs1 >= rs2 (signé) |
| `110` | bltu | rs1 < rs2 (non signé) |
| `111` | bgeu | rs1 >= rs2 (non signé) |

---

## 9. Gestion des aléas

### 9.1 Forwarding (aléa de données, 0 cycle perdu)

L'unité de forwarding regarde si l'instruction en EX lit un registre que les instructions **juste devant** sont en train d'écrire.

```
// Opérande A (même règle pour B avec ex_rs2)
si   mem_RegWrite ET mem_rd != 0 ET mem_rd == ex_rs1   → ForwardA = 01  (depuis EX/MEM)
sinon si wb_RegWrite ET wb_rd != 0 ET wb_rd == ex_rs1  → ForwardA = 10  (depuis MEM/WB)
sinon                                                   → ForwardA = 00  (valeur lue en ID)
```

- **EX/MEM est prioritaire** : c'est le résultat le plus récent.
- `rd != 0` : le registre x0 vaut toujours 0, on ne forwarde jamais vers lui.
- Valeur envoyée depuis EX/MEM : `mem_pc_plus4` si l'instruction est un `jal`/`jalr` (`WbSel = PC+4`), sinon `mem_alu_result`.
- Valeur envoyée depuis MEM/WB : `wb_data` (la sortie du mux final).

**Banc de registres write-first** : si WB écrit un registre au cycle où ID le lit, ID reçoit directement la nouvelle valeur. Ça règle le cas des instructions à 3 places d'écart.

### 9.2 Stall (load-use, 1 cycle perdu)

```
stall = ex_MemRead ET ex_rd != 0 ET (ex_rd == id_rs1 OU ex_rd == id_rs2)
```

Quand `stall = 1` :
- le **PC** garde sa valeur ;
- **IF/ID** garde sa valeur ;
- **ID/EX** reçoit une **bulle** : tous les signaux de contrôle à 0.

### 9.3 Flush (saut pris, 2 cycles perdus)

Quand `taken = 1` (§8) :
- **IF/ID** ← nop (`instr = 0x00000013`, c'est-à-dire `addi x0, x0, 0`) ;
- **ID/EX** ← bulle (tous les signaux de contrôle à 0).

Stall et flush ne peuvent pas arriver en même temps : le stall demande un **load** en EX, le flush un **saut** en EX.

---

## 10. Les registres de pipeline

| Registre | Contenu | Total |
|---|---|---|
| **IF/ID** | pc (32), pc_plus4 (32), instr (32) | **96 bits** |
| **ID/EX** | contrôle (16) + pc, pc_plus4, rs1_data, rs2_data, imm (5 × 32) + rs1, rs2, rd (3 × 5) + funct3 (3) | **194 bits** |
| **EX/MEM** | RegWrite, MemRead, MemWrite, WbSel (2), Halt (6) + alu_result, rs2_data (donnée de store), pc_plus4 (3 × 32) + rd (5) + funct3 (3) | **110 bits** |
| **MEM/WB** | RegWrite, WbSel (2), Halt (4) + alu_result, load_data, pc_plus4 (3 × 32) + rd (5) | **105 bits** |

**Reset** : synchrone, actif à 1 (`rst`). Le PC passe à `0x00000000` et tous les registres de pipeline sont remis à zéro (nop).

---

## 11. Les modules (fichiers)

| Fichier | Module | Rôle | Réutilisable du mono-cycle ? |
|---|---|---|---|
| `rtl/alu.sv` | `alu` | Calculs (§6) | ✅ oui |
| `rtl/regfile.sv` | `regfile` | 32 registres, write-first | ⚠️ à modifier (write-first) |
| `rtl/imm_gen.sv` | `imm_gen` | Immédiats (§5) | ✅ oui |
| `rtl/control.sv` | `control` | Signaux de contrôle (§7) | ⚠️ à adapter |
| `rtl/branch_comp.sv` | `branch_comp` | Condition de branchement (§8) | ✅ souvent |
| `rtl/load_ext.sv` | `load_ext` | Extension des loads (§4) | ✅ souvent |
| `rtl/imem.sv` | `imem` | Mémoire d'instructions | ✅ oui |
| `rtl/dmem.sv` | `dmem` | Mémoire de données | ✅ oui |
| `rtl/forwarding_unit.sv` | `forwarding_unit` | §9.1 | 🆕 nouveau |
| `rtl/hazard_unit.sv` | `hazard_unit` | §9.2 | 🆕 nouveau |
| `rtl/cpu_top.sv` | `cpu_top` | Registres de pipeline, muxes, câblage | 🆕 nouveau |

**Ports de `cpu_top`** :

| Port | Direction | Taille | Rôle |
|---|---|---|---|
| `clk` | entrée | 1 | Horloge |
| `rst` | entrée | 1 | Reset synchrone |
| `halt` | sortie | 1 | Passe à 1 quand `ecall`/`ebreak` atteint WB : le testbench arrête la simulation |

**Règles de code** :
- `always_ff` pour les registres, `always_comb` pour la logique combinatoire.
- Noms des signaux préfixés par leur étage : `if_`, `id_`, `ex_`, `mem_`, `wb_`.
- Un module par fichier, et le fichier porte le nom du module.

---

## 12. Outils

| Outil | Rôle |
|---|---|
| **Icarus Verilog** (`iverilog -g2012`) | Simulation |
| **GTKWave** | Voir les signaux (chronogrammes) |
| **RARS** | Écrire et tester les programmes en assembleur, puis les exporter en `.hex` |
| **Git** | Versionner le projet |

---

## 13. Plan de vérification

1. **Tests unitaires** : un testbench par module (alu, regfile, imm_gen, control, branch_comp, load_ext).
2. **Tests du pipeline** : des programmes en assembleur. Le testbench vérifie **automatiquement** la valeur finale des registres et de la mémoire après `ecall`.
3. **Tests obligatoires des aléas** :

| Test | Ce qu'il vérifie |
|---|---|
| `add` suivi d'un `add` dépendant | Forwarding depuis EX/MEM |
| `add`, 1 instruction, puis `add` dépendant | Forwarding depuis MEM/WB |
| `add`, 2 instructions, puis `add` dépendant | Banc de registres write-first |
| `lw` suivi d'un `add` dépendant | Stall load-use |
| `lw` suivi d'un `sw` qui stocke la valeur chargée | Stall + forwarding sur la donnée de store |
| `beq` pris et non pris | Flush |
| `jal`, `jalr` (appel puis retour de fonction) | Flush + écriture de PC+4 |
| Écriture dans `x0` | x0 reste à 0 |
| Toutes les instructions RV32I | Chaque instruction donne le bon résultat |

---

## 14. Étapes de réalisation

| Étape | Contenu | Validation |
|---|---|---|
| 1 | Reprendre les modules du mono-cycle (alu, regfile, imm_gen, control, mémoires) | Tests unitaires OK |
| 2 | Pipeline **sans gestion des aléas** | Programmes avec des `nop` ajoutés à la main entre les instructions dépendantes |
| 3 | + **stall** et **flush** | Tests load-use et branchements OK |
| 4 | + **forwarding** | Tous les tests OK, sans `nop` |
| 5 | Tests complets des 37 instructions | 100 % des tests OK |

---

## 15. Améliorations prévues après la v1

| Version | Amélioration |
|---|---|
| v2 | Simulateur Verilator, tests automatiques sur GitHub (CI), riscv-tests officiels |
| v2 | Synthèse Yosys + nextpnr : mesure de la fréquence max et des ressources |
| v3 | Programmes en C (compilateur GCC RISC-V), sortie texte (UART) |
| v3 | Extension M (multiplication / division) |
| v4 | Prédiction de branchement, branchement résolu en ID |
| v4 | Mémoires synchrones (adaptées aux blocs mémoire des FPGA) |

---

*v1.0. Toute modification de cette spécification doit être notée ici, avec la date et la raison.*
