# Poste d'analyse forensique

Les fichiers des labs (images mémoire, échantillons malveillants) ne sont jamais ouverts sur mon poste personnel. Ils sont analysés sur une VM Linux dédiée, celle qui héberge aussi le labo CTI, et n'en sortent pas.

| Script | Rôle |
|---|---|
| `setup_forensic_vm.sh` | Installe Volatility 3, The Sleuth Kit, YARA et 7-Zip sur la VM |
| `new_case.sh` | Crée un dossier d'investigation, extrait l'archive, calcule et horodate les empreintes SHA-256 de chaque pièce, puis passe les preuves en lecture seule |
| `triage.sh` | Lance les plugins Volatility de premier niveau et enregistre chaque sortie, pour une analyse reproductible |

## Déroulé d'un lab

```bash
bash setup_forensic_vm.sh                      # une seule fois
bash new_case.sh NomDuLab ~/archive_du_lab.zip
bash triage.sh NomDuLab ~/cases/NomDuLab/evidence/<image>
```

Chaque cas suit la même structure.

```
~/cases/NomDuLab/
├── evidence/              preuves en lecture seule
├── output/                sorties brutes des outils
├── exports/               fichiers extraits pendant l'analyse
└── chain_of_custody.md    empreintes et horodatages
```

Le triage collecte sans interpréter. L'analyse, les hypothèses et la chronologie sont rédigées ensuite dans le write-up.
