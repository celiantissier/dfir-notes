# DFIR Notes

Notes d'investigation numérique et de réponse à incident. Analyse mémoire, analyse disque, chronologies d'attaque.

## Contenu

| Dossier | Contenu |
|---|---|
| `cheatsheets/` | Aide-mémoire construits au fil des analyses (Volatility 3, artefacts Windows) |
| `lab/` | Scripts du poste d'analyse isolé (installation des outils, ouverture d'un cas avec traçabilité, triage mémoire) |
| `writeups/` | Comptes rendus d'investigation sur des labs CyberDefenders **retirés** |

## Règles de publication

* CyberDefenders autorise les write-ups uniquement pour les labs marqués « Retired ». Seuls ceux-là sont publiés ici, avec un lien vers le lab.
* Root Me interdit la publication de solutions. Les challenges Root Me ne sont donc jamais détaillés ici. Seules les techniques générales apprises peuvent rejoindre les aide-mémoire.

## Write-ups

| Lab | Domaine | Outils |
|---|---|---|
| [RedLine](writeups/cyberdefenders_redline.md) | Analyse mémoire Windows, infection Amadey | Volatility 3, strings, VirusTotal |

## Environnement

* Mac, Volatility 3 installé dans un environnement Python virtuel
* Analyses disque lourdes sur la VM Linux du dépôt cti-lab quand la mémoire du Mac ne suffit pas
