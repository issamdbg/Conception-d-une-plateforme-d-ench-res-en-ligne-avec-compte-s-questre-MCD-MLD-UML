# Conception d'une plateforme d'enchères en ligne avec compte séquestre — MCD/MLD & UML

![EMSI](https://img.shields.io/badge/EMSI-3e%20année%20IIR-00875A)
![Module](https://img.shields.io/badge/Module-CSI-0A2540)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-14%2B%20(validé%20sur%2018)-336791?logo=postgresql&logoColor=white)
![Mermaid](https://img.shields.io/badge/Mermaid-11-FF3670?logo=mermaid&logoColor=white)
![PlantUML](https://img.shields.io/badge/PlantUML-1.2026.10-0284C7)

Projet de conception **CSI** (EMSI, 3e année IIR, 2026–2027) : modélisation complète d'une
**plateforme de vente aux enchères en ligne sécurisée par compte séquestre**.

- **Modélisation Merise** : MCD global (10 entités, 13 associations), MCD étendu
  (spécialisations T/XT, `DECISION_CLOTURE`, 6 contraintes), MLD relationnel 3NF
  (22 tables, PostgreSQL 14+).
- **Comportement** : CVO de l'enchère à 15 états et 20 transitions.
- **Modélisation UML** : cas d'utilisation, classes (17 classes, 7 énumérations),
  séquence (*Placer une offre*), activités bout en bout (6 couloirs).
- **Livrables** : rapport de conception (12 pages), présentation de soutenance
  (14 diapositives), exports PNG 300 DPI, sources Mermaid/PlantUML et script SQL exécutable.

## 👥 Équipe

| Rôle | Nom |
| :--- | :--- |
| Binôme | **Issam El Boudounti** & **Sami El Idrissi** |
| Encadrante | **Pr Imane HADDAR** |
| Module | CSI — EMSI, 3e année IIR, 2026–2027 |

## 📁 Contenu du dépôt

```text
.
├── Rapport_Conception.pdf              # Rapport de conception corrigé (12 pages)
├── Rapport_docx.docx                   # Version Word modifiable du rapport
├── Presentation_CONCEPTION.pptx        # Présentation de soutenance (14 diapositives)
├── Modeles_Sources_CSI_Encheres/       # Dossier source de référence (aligné rapport + PPTX)
│   ├── 01_Merise/                      # MCD Mermaid, guide Looping MCD, schéma SQL 3NF
│   ├── 02_CVO/                         # CVO PlantUML (15 états, 20 transitions)
│   ├── 03_UML/                         # Cas d'utilisation, classes, séquence, activités
│   ├── 04_Exports_PNG_300DPI/          # Figures 1 à 8 en PNG haute résolution
│   └── README.md                       # Correspondance sources ↔ figures ↔ diapositives
└── sources_diagrammes/                 # Sources complémentaires Mermaid + PlantUML
```

➡️ Voir [`Modeles_Sources_CSI_Encheres/README.md`](Modeles_Sources_CSI_Encheres/README.md)
pour la correspondance exacte **fichier source ↔ figure du rapport ↔ diapositive**.

## 🖼️ Aperçu des figures

| Architecture systémique (Figure 1) | MCD global (Figure 2) |
| :---: | :---: |
| ![Architecture](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/00_architecture_systemique.png) | ![MCD global](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/01_mcd_global.png) |
| **MCD étendu (Figure 3)** | **CVO de l'enchère (Figure 4)** |
| ![MCD étendu](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/02_mcd_etendu.png) | ![CVO](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/03_cvo_enchere.png) |
| **Cas d'utilisation (Figure 5)** | **Diagramme de classes (Figure 6)** |
| ![Use case](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/04_uml_use_case.png) | ![Classes](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/05_uml_classes.png) |
| **Séquence — Placer une offre (Figure 7)** | **Activités bout en bout (Figure 8)** |
| ![Séquence](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/06_uml_sequence_placer_offre.png) | ![Activités](Modeles_Sources_CSI_Encheres/04_Exports_PNG_300DPI/07_uml_activites_bout_en_bout.png) |

## 🗄️ Schéma relationnel 3NF

Le script [`01_Merise/schema_relationnel_3nf.sql`](Modeles_Sources_CSI_Encheres/01_Merise/schema_relationnel_3nf.sql)
cible **PostgreSQL 14+** (validé sur PostgreSQL 18) :

- 22 tables en 3NF, types `ENUM`, contraintes `CHECK`, index uniques partiels et triggers ;
- 15 états CVO et 22 règles de gestion (`RG01`–`RG22`) alignés sur le rapport ;
- note d'adaptation MySQL 8+ en en-tête du script.

```bash
# 1) Créer la base une seule fois (le script ne contient pas de CREATE DATABASE)
createdb -U postgres encheres_sequestre

# 2) Exécuter le schéma complet (transaction BEGIN … COMMIT incluse)
psql -U postgres -d encheres_sequestre -f Modeles_Sources_CSI_Encheres/01_Merise/schema_relationnel_3nf.sql
```

## ✅ Contrôles qualité

- **Mermaid 11** : syntaxe vérifiée (`mermaid.parse`) sur les MCD.
- **PlantUML** : compilation `-checkonly` et rendu PNG sans erreur sur les 5 `.puml`.
- **PostgreSQL 18** : script SQL exécuté de bout en bout sur une instance vierge
  (tests positifs et négatifs réussis sur `RG06`, `RG08`, `RG09`, `RG10`, `RG11`,
  `RG13`, `RG20`, inclusion `I`, partition `XT`, égalité `=` et `LITIGE`).
- **Cohérence** : noms d'attributs, clés (`PK`/`FK`/`UNIQUE`), 15 états CVO et
  22 règles de gestion alignés sur le rapport et les diapositives.

## 🛠️ Outils

[Mermaid](https://mermaid.js.org/) · [PlantUML](https://plantuml.com/) ·
[PostgreSQL](https://www.postgresql.org/) · [Looping MCD](https://www.looping-mcd.fr/)
