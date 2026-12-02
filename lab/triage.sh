#!/usr/bin/env bash
# Lance les plugins Volatility 3 de premier niveau sur une image mémoire Windows
# et enregistre chaque sortie dans output/, pour que l'analyse soit reproductible.
# Ce script collecte, il n'interprète rien. L'analyse se fait ensuite à la main.
# Usage : bash triage.sh <NOM_DU_CAS> <IMAGE_MEMOIRE>
set -uo pipefail

NAME="${1:?Nom du cas manquant}"
IMG="${2:?Image mémoire manquante}"
OUT="$HOME/cases/$NAME/output"
mkdir -p "$OUT"

PLUGINS=(
  windows.info
  windows.pslist
  windows.pstree
  windows.psscan
  windows.cmdline
  windows.netscan
  windows.malfind
  windows.svcscan
)

for p in "${PLUGINS[@]}"; do
  echo "[$(date +%H:%M:%S)] $p"
  vol -q -f "$IMG" "$p" > "$OUT/$p.txt" 2> "$OUT/$p.err" \
    && echo "   $(wc -l < "$OUT/$p.txt") lignes" \
    || echo "   échec, voir $OUT/$p.err"
done

echo
echo "Sorties dans $OUT. Commence par windows.info, puis compare pslist et psscan,"
echo "puis lis pstree et cmdline à la recherche de parents incohérents."
