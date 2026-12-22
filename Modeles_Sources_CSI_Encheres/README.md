# Modèles Sources — Projet CSI (Enchères en ligne & Compte Séquestre)

Dossier source modifiable et vérifié, aligné à 100 % sur le **rapport corrigé** (12 pages) et la **présentation de soutenance** (14 diapositives).

- **Binôme** : Issam El Boudounti & Sami El Idrissi
- **Encadrante** : Pr Imane HADDAR — Module CSI (EMSI, 3e année IIR, 2026–2027)
- **Charte visuelle des exports PNG** : fond `#FFFFFF`, titres `#0A2540`, accent vert EMSI `#00875A`, accent cyan `#0284C7`.

## Correspondance exacte fichiers sources ↔ figures du rapport ↔ diapositives

| Dossier / Fichier source | Nature | Figure du rapport corrigé | Diapositive (PPTX) |
| :--- | :--- | :--- | :--- |
| `04_Exports_PNG_300DPI/00_architecture_systemique.png` | PNG 300 DPI (3 sous-systèmes Merise) | **Figure 1** (p. 3) | **Slide 5** |
| `01_Merise/mcd_global.mmd` | Mermaid `erDiagram` (10 entités, 13 assoc.) | **Figure 2** (p. 6) | **Slide 6** |
| `01_Merise/mcd_etendu.mmd` | Mermaid (T, XT, `DECISION_CLOTURE`, 6 contraintes) | **Figure 3** (p. 7) | **Slide 7** |
| `01_Merise/guide_looping_mcd.txt` | Guide complet pour recréation `.loo` (Looping MCD) | Figures 2 & 3 (p. 6–7) | Slides 6 & 7 |
| `01_Merise/schema_relationnel_3nf.sql` | DDL PostgreSQL 14+ (22 tables 3NF, ENUM, CHECK, triggers) | Chapitre 5.2–5.3 (p. 8) | **Slide 8** |
| `02_CVO/cvo_enchere.puml` | PlantUML `stateDiagram` (15 états, 20 transitions) | **Figure 4** (p. 9) | **Slide 10** |
| `03_UML/01_use_case.puml` | PlantUML Use Case (`include`, `extend [offre < 2 min]`) | **Figure 5** (p. 10) | **Slide 11** |
| `03_UML/02_classes.puml` | PlantUML Class (17 classes : 1 abstraite + 16 concrètes, 7 enums) | **Figure 6** (p. 10) | **Slide 12** |
| `03_UML/03_sequence_placer_offre.puml` | PlantUML Sequence (`alt/else`, `opt`, broadcast WS) | **Figure 7** (p. 11) | **Slide 13** |
| `03_UML/04_activites_bout_en_bout.puml` | PlantUML Activity (6 couloirs, nœuds finaux explicites) | **Figure 8** (p. 11) | **Slide 13** |

## Exports PNG haute résolution (`04_Exports_PNG_300DPI/`)

- `00_architecture_systemique.png` — Figure 1 (`3300 × 930 px`)
- `01_mcd_global.png` — Figure 2 (`3840 × 2220 px`)
- `02_mcd_etendu.png` — Figure 3 (`4080 × 2460 px`)
- `03_cvo_enchere.png` — Figure 4 (`3840 × 1860 px`)
- `04_uml_use_case.png` — Figure 5 (`3660 × 1860 px`)
- `05_uml_classes.png` — Figure 6 (`4440 × 2730 px`)
- `06_uml_sequence_placer_offre.png` — Figure 7 (`3960 × 2370 px`)
- `07_uml_activites_bout_en_bout.png` — Figure 8 (`4080 × 2310 px`)

## Contrôles qualité effectués

- **Mermaid 11** (`mermaid.parse`) : syntaxe vérifiée `OK` sur `mcd_global.mmd` et `mcd_etendu.mmd`.
- **PlantUML** (`plantuml.jar` v1.2026.10, `-checkonly` et rendu PNG) : compilation vérifiée sans erreur (`rc = 0`) sur les 5 fichiers `.puml`.
- **PostgreSQL 18** : script `schema_relationnel_3nf.sql` exécuté de bout en bout sur une instance vierge (`22` tables, `15` états CVO, `OFFRE` sans `#idEnchere`) avec tests positifs et négatifs réussis sur `RG06`, `RG08`, `RG09`, `RG10`, `RG11`, `RG13`, `RG20`, inclusion `I`, partition `XT`, égalité `=` et `LITIGE`.
- **Note MySQL 8+** : voir l'en-tête de `01_Merise/schema_relationnel_3nf.sql` pour l'adaptation rapide (`BIGINT AUTO_INCREMENT`, `ENUM` inline, trigger à la place de l'index unique partiel).
- **Cohérence** : noms d'attributs, clés (`PK`/`FK`/`UNIQUE`), 15 états CVO et 22 règles de gestion (`RG01`–`RG22`) alignés sur le rapport et les diapositives.
