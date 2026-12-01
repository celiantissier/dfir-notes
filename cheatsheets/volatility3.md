# Volatility 3, aide-mémoire

À compléter au fil des labs, avec ce qui a réellement servi.

## Installation sur Mac

```bash
python3 -m venv ~/venvs/vol3 && source ~/venvs/vol3/bin/activate
pip install volatility3
vol -h
```

## Ordre d'analyse d'une image Windows

```bash
vol -f mem.raw windows.info          # version de l'OS, heure de capture
vol -f mem.raw windows.pslist        # processus actifs
vol -f mem.raw windows.pstree        # arborescence parent et enfant
vol -f mem.raw windows.psscan        # processus cachés ou terminés
vol -f mem.raw windows.cmdline       # lignes de commande
vol -f mem.raw windows.netscan       # connexions réseau
vol -f mem.raw windows.malfind       # zones mémoire injectées
vol -f mem.raw windows.dlllist --pid <PID>
vol -f mem.raw windows.filescan      # fichiers ouverts
vol -f mem.raw windows.dumpfiles --pid <PID>
vol -f mem.raw windows.registry.hivelist
vol -f mem.raw timeliner             # chronologie globale
```

## Réflexes

* Un parent incohérent est un signal fort, par exemple Word qui lance PowerShell.
* Comparer pslist et psscan pour repérer un processus caché.
* Noter l'heure de capture dès le début, toute la chronologie en dépend.
