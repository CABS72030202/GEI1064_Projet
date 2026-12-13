# GEI1064 – Projet de session : égaliseur adaptatif FIR–LMS sur FPGA

Équipe : Yohan Lefebvre, Sébastien Cabana, Simon Pellerin, Zachary Bessette — UQTR, automne 2026.

Ce dépôt contient les sources du projet de session de GEI1064 (Conception en VLSI) : quatre architectures d'un égaliseur FIR–LMS à cinq coefficients (A0 FIR fixe, A1 LMS conventionnel, A2 relaxed look-ahead avec D1 = 5 et D2 = 3, A3 relaxed look-ahead avec D1 = 5 et D2 = 3 avec cut-set retiming), validées contre MATLAB et synthétisées avec Vivado sur xc7k160tfbg676-3 à 10 ns, ainsi que l'étude de précision finie du chapitre 11 (P0, P1, P2).

## Outils
Vitis Model Composer 2022.2, Vivado 2022.2, Vitis HLS 2022.2 (reproductions), MATLAB R2022a (version imposée R2021a/b non disponible), Python 3, Quarto (rapport).

## Organisation
| Dossier | Contenu |
|---|---|
| `matlab/common` | paramètres, jeu de données (`gen_dataset.m`), quantification (`qfix.m`), métriques, export des CSV |
| `matlab/A0`, `A1`, `A2`, `A3` | références MATLAB et comparaison A2–A3 |
| `matlab/ch11` | étude du chapitre 11 (`chapter11_analysis.m`, `rla_fx.m`) |
| `matlab/comparison` | `cp_migration.m` : composition du chemin critique de A0 à A3 à partir des rapports de timing |
| `matlab/validation` | `compute_project_metrics.m` : recalcul des métriques à partir des CSV |
| `model_composer` | modèles Model Composer `.slx` (A0 à A3 et variantes de précision) |
| `synthesis` | scripts Vivado (`run_synth.tcl`, `run_synth_grade.tcl`), collecte (`collect_results.py`) et rapports `.rpt` |
| `labs_reproduction` | sources et rapports des reproductions des labs A (HLS) et B3 (VHDL) sur la cible du projet |
| `data/csv` | CSV de résultats |
| `figures` | graphiques produits par les scripts MATLAB (`export_results.m`, `A3_compare.m`, `ch11_statistics.m`, `cp_migration.m`) et captures des modèles Model Composer (`models/`) |
| `economics` | classeur NRE et script de génération |
| `rapport` | source Quarto du rapport (les graphes de flot de données sont dessinés en TikZ dans le `.qmd`) |

## Reproduire les résultats
1. `matlab/common/gen_dataset.m` (jeu de données, graine 1, SNR 30 dB).
2. Références : `matlab/A0/A0_FIR_reference.m`, `A1/A1_LMS_reference.m`, `A2/A2_RLA_reference.m`.
3. Modèles : charger les entrées, simuler les modèles de `model_composer/`, puis `matlab/common/export_results.m` et `matlab/A3/A3_compare.m`.
4. Synthèse : `synthesis/run_synth.tcl`, puis `python synthesis/collect_results.py`.
5. Chapitre 11 : `matlab/ch11/chapter11_analysis.m`.
   Figure du chemin critique (après les synthèses) : `matlab/comparison/cp_migration.m`.
6. Vérification rapide : `matlab/validation/compute_project_metrics.m`.

## Licence
MIT (voir `LICENSE`). Les documents de l'enseignant, les bibliothèques AMD/Xilinx et les fichiers générés par leurs outils ne sont pas couverts.
