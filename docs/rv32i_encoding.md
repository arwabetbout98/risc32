# Encodage des instructions RV32I

Ce document décrit comment les 32 bits d'une instruction RISC-V RV32I sont organisés,
et donne l'opcode, le funct3 et le funct7 de chacune des 37 instructions.

---

## 1. Les champs

| Champ | Bits | Taille | Rôle |
|---|---|---|---|
| `opcode` | 6 à 0 | 7 bits | la **famille** d'instructions |
| `rd` | 11 à 7 | 5 bits | le registre **destination** (écrit) |
| `funct3` | 14 à 12 | 3 bits | **quelle instruction** dans la famille |
| `rs1` | 19 à 15 | 5 bits | le 1er registre **source** (lu) |
| `rs2` | 24 à 20 | 5 bits | le 2e registre **source** (lu) |
| `funct7` | 31 à 25 | 7 bits | précise encore l'opération (format R et décalages) |
| `imm` | variable | variable | une **constante** écrite dans l'instruction |

Les registres sont codés sur 5 bits : 2⁵ = 32 registres (x0 à x31).

**À retenir** : `opcode`, `rd`, `funct3`, `rs1` et `rs2` sont **toujours au même endroit**
quand ils existent. Seule la constante `imm` change de place selon le format.

---

## 2. Les 6 formats

```
bits :      31        25 24    20 19    15 14  12 11     7 6        0
           ┌───────────┬────────┬────────┬──────┬────────┬──────────┐
 R         │  funct7   │  rs2   │  rs1   │funct3│   rd   │  opcode  │
           ├───────────┴────────┼────────┼──────┼────────┼──────────┤
 I         │     imm[11:0]      │  rs1   │funct3│   rd   │  opcode  │
           ├───────────┬────────┼────────┼──────┼────────┼──────────┤
 S         │ imm[11:5] │  rs2   │  rs1   │funct3│imm[4:0]│  opcode  │
           ├───────────┼────────┼────────┼──────┼────────┼──────────┤
 B         │imm[12|10:5│  rs2   │  rs1   │funct3│imm[4:1|│  opcode  │
           │           │        │        │      │    11] │          │
           ├───────────┴────────┴────────┴──────┼────────┼──────────┤
 U         │            imm[31:12]              │   rd   │  opcode  │
           ├────────────────────────────────────┼────────┼──────────┤
 J         │     imm[20|10:1|11|19:12]          │   rd   │  opcode  │
           └────────────────────────────────────┴────────┴──────────┘
```

### Format R : calcul entre registres
| 31 … 25 | 24 … 20 | 19 … 15 | 14 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|---|---|---|
| funct7 | rs2 | rs1 | funct3 | rd | opcode |

### Format I : calcul avec constante, loads, jalr
| 31 … 20 | 19 … 15 | 14 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|---|---|
| imm[11:0] | rs1 | funct3 | rd | opcode |

Cas des décalages (`slli`, `srli`, `srai`) : la constante est le nombre de positions (5 bits),
et les 7 bits du haut jouent le rôle d'un funct7.

| 31 … 25 | 24 … 20 | 19 … 15 | 14 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|---|---|---|
| funct7 | shamt | rs1 | funct3 | rd | opcode |

### Format S : stores
| 31 … 25 | 24 … 20 | 19 … 15 | 14 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|---|---|---|
| imm[11:5] | rs2 | rs1 | funct3 | imm[4:0] | opcode |

Pas de `rd` : un store n'écrit aucun registre.

### Format B : branchements
| 31 | 30 … 25 | 24 … 20 | 19 … 15 | 14 … 12 | 11 … 8 | 7 | 6 … 0 |
|---|---|---|---|---|---|---|---|
| imm[12] | imm[10:5] | rs2 | rs1 | funct3 | imm[4:1] | imm[11] | opcode |

Le bit 0 de la constante n'est pas stocké : il vaut toujours 0.

### Format U : lui, auipc
| 31 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|
| imm[31:12] | rd | opcode |

### Format J : jal
| 31 | 30 … 21 | 20 | 19 … 12 | 11 … 7 | 6 … 0 |
|---|---|---|---|---|---|
| imm[20] | imm[10:1] | imm[11] | imm[19:12] | rd | opcode |

### Quel champ dans quel format
| Champ | Bits | R | I | S | B | U | J |
|---|---|---|---|---|---|---|---|
| opcode | 6–0 | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| rd | 11–7 | ✅ | ✅ | ❌ | ❌ | ✅ | ✅ |
| funct3 | 14–12 | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| rs1 | 19–15 | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| rs2 | 24–20 | ✅ | ❌ | ✅ | ✅ | ❌ | ❌ |
| funct7 | 31–25 | ✅ | décalages | ❌ | ❌ | ❌ | ❌ |

---

## 3. opcode, funct3, funct7 : la différence

| | opcode | funct3 | funct7 |
|---|---|---|---|
| Bits | 6 à 0 | 14 à 12 | 31 à 25 |
| Dit… | la **famille** | **quelle instruction** dans la famille | précise quand funct3 ne suffit pas |

Les 37 instructions sont regroupées en **9 familles**, avec un opcode par famille.
funct3 n'a que 3 bits (8 valeurs) : il ne suffit pas pour la famille R qui a 10 instructions.
funct7 départage alors `add`/`sub` et `srl`/`sra`.

En RV32I, funct7 vaut seulement `0000000` ou `0100000` : **seul le bit 30 change**.

```
                     opcode     funct3    funct7
add  x3, x1, x2  →  0110011     000      0000000
sub  x3, x1, x2  →  0110011     000      0100000
and  x3, x1, x2  →  0110011     111      0000000
```

---

## 4. Les 37 instructions

### Famille R : calcul entre registres — opcode `0110011`
| Instruction | funct3 | funct7 | Opération |
|---|---|---|---|
| `add` | `000` | `0000000` | rd = rs1 + rs2 |
| `sub` | `000` | `0100000` | rd = rs1 − rs2 |
| `sll` | `001` | `0000000` | rd = rs1 << rs2[4:0] |
| `slt` | `010` | `0000000` | rd = (rs1 < rs2) signé |
| `sltu` | `011` | `0000000` | rd = (rs1 < rs2) non signé |
| `xor` | `100` | `0000000` | rd = rs1 ^ rs2 |
| `srl` | `101` | `0000000` | rd = rs1 >> rs2[4:0] (logique) |
| `sra` | `101` | `0100000` | rd = rs1 >>> rs2[4:0] (arithmétique) |
| `or` | `110` | `0000000` | rd = rs1 \| rs2 |
| `and` | `111` | `0000000` | rd = rs1 & rs2 |

### Famille I : calcul avec constante — opcode `0010011`
| Instruction | funct3 | funct7 | Opération |
|---|---|---|---|
| `addi` | `000` | – | rd = rs1 + imm |
| `slli` | `001` | `0000000` | rd = rs1 << shamt |
| `slti` | `010` | – | rd = (rs1 < imm) signé |
| `sltiu` | `011` | – | rd = (rs1 < imm) non signé |
| `xori` | `100` | – | rd = rs1 ^ imm |
| `srli` | `101` | `0000000` | rd = rs1 >> shamt (logique) |
| `srai` | `101` | `0100000` | rd = rs1 >>> shamt (arithmétique) |
| `ori` | `110` | – | rd = rs1 \| imm |
| `andi` | `111` | – | rd = rs1 & imm |

### Famille load — opcode `0000011` (format I)
| Instruction | funct3 | Opération |
|---|---|---|
| `lb` | `000` | lire 1 octet, extension de signe |
| `lh` | `001` | lire 2 octets, extension de signe |
| `lw` | `010` | lire 4 octets |
| `lbu` | `100` | lire 1 octet, extension par des zéros |
| `lhu` | `101` | lire 2 octets, extension par des zéros |

### Famille store — opcode `0100011` (format S)
| Instruction | funct3 | Opération |
|---|---|---|
| `sb` | `000` | écrire 1 octet |
| `sh` | `001` | écrire 2 octets |
| `sw` | `010` | écrire 4 octets |

### Famille branchement — opcode `1100011` (format B)
| Instruction | funct3 | Saute si |
|---|---|---|
| `beq` | `000` | rs1 == rs2 |
| `bne` | `001` | rs1 != rs2 |
| `blt` | `100` | rs1 < rs2 (signé) |
| `bge` | `101` | rs1 >= rs2 (signé) |
| `bltu` | `110` | rs1 < rs2 (non signé) |
| `bgeu` | `111` | rs1 >= rs2 (non signé) |

### Les 4 autres familles (une instruction chacune)
| Instruction | Format | opcode | funct3 | Opération |
|---|---|---|---|---|
| `jal` | J | `1101111` | – | rd = pc + 4 ; pc = pc + imm |
| `jalr` | I | `1100111` | `000` | rd = pc + 4 ; pc = (rs1 + imm) & ~1 |
| `lui` | U | `0110111` | – | rd = imm << 12 |
| `auipc` | U | `0010111` | – | rd = pc + (imm << 12) |

**Total** : 10 + 9 + 5 + 3 + 6 + 4 = **37 instructions**.

### Instructions système (en plus des 37)
| Instruction | opcode | Dans RISC-32 v1 |
|---|---|---|
| `fence` | `0001111` | ne fait rien (nop) |
| `ecall`, `ebreak` | `1110011` | arrête le processeur (`halt = 1`) |

---

## 5. Exemples décodés

### `00500093` → `addi x1, x0, 5` (format I)
```
000000000101 | 00000 | 000 | 00001 | 0010011
   imm = 5     rs1=x0  addi   rd=x1   type I
```

### `00300113` → `addi x2, x0, 3` (format I)
```
000000000011 | 00000 | 000 | 00010 | 0010011
   imm = 3     rs1=x0  addi   rd=x2   type I
```

### `002081B3` → `add x3, x1, x2` (format R)
```
0000000 | 00010 | 00001 | 000 | 00011 | 0110011
  add    rs2=x2  rs1=x1   add   rd=x3   type R
```

### `00000073` → `ecall`
```
000000000000 | 00000 | 000 | 00000 | 1110011
                                      système
```

### `00000013` → `nop` (= `addi x0, x0, 0`)
```
000000000000 | 00000 | 000 | 00000 | 0010011
   imm = 0     rs1=x0  addi   rd=x0   type I
```
L'instruction `0x00000000` n'est **pas** valide en RISC-V : le nop officiel est `0x00000013`.

---

## 6. Ce que fait le décodeur

Extraire les champs ne demande que des fils :

```systemverilog
assign opcode = instr[6:0];
assign rd     = instr[11:7];
assign funct3 = instr[14:12];
assign rs1    = instr[19:15];
assign rs2    = instr[24:20];
assign funct7 = instr[31:25];
```

Ensuite :
1. l'**unité de contrôle** regarde `opcode` (la famille), puis `funct3`, puis `instr[30]` (add/sub, srl/sra) ;
2. **ImmGen** reconstruit la constante selon le format.
