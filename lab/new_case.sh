#!/usr/bin/env bash
# Ouvre un dossier d'investigation propre pour un lab.
# Calcule les empreintes SHA-256 de l'archive et de chaque fichier extrait,
# horodatées, comme le ferait une chaîne de traçabilité de la preuve.
# Usage : bash new_case.sh <NOM_DU_CAS> <ARCHIVE_DU_LAB> [MOT_DE_PASSE]
set -euo pipefail

NAME="${1:?Nom du cas manquant}"
ARCHIVE="${2:?Archive du lab manquante}"
PASS="${3:-}"
if [ -z "$PASS" ]; then
  read -r -s -p "Mot de passe de l archive (indiqué sur la page du lab) " PASS
  echo
fi
CASE="$HOME/cases/$NAME"

if [ -e "$CASE" ]; then
  echo "Le cas $CASE existe déjà."
  exit 1
fi
mkdir -p "$CASE"/{evidence,output,exports}
mv "$ARCHIVE" "$CASE/evidence/"
ARCH="$CASE/evidence/$(basename "$ARCHIVE")"

LOG="$CASE/chain_of_custody.md"
{
  echo "# Traçabilité, $NAME"
  echo
  echo "| Horodatage (UTC) | Action | Fichier | SHA-256 |"
  echo "|---|---|---|---|"
  echo "| $(date -u +%FT%TZ) | Réception de l'archive | $(basename "$ARCH") | $(sha256sum "$ARCH" | cut -d' ' -f1) |"
} > "$LOG"

echo "Extraction en cours"
if ! (cd "$CASE/evidence" && 7z x -y -p"$PASS" "$(basename "$ARCH")" >/dev/null); then
  echo "Échec de l extraction, vérifie le mot de passe. Le cas reste dans $CASE."
  exit 1
fi

find "$CASE/evidence" -type f ! -name "$(basename "$ARCH")" | sort | while read -r f; do
  echo "| $(date -u +%FT%TZ) | Extraction | ${f#$CASE/evidence/} | $(sha256sum "$f" | cut -d' ' -f1) |" >> "$LOG"
done

# Les preuves passent en lecture seule pour éviter toute modification accidentelle
chmod -R a-w "$CASE/evidence"

echo
cat "$LOG"
echo
echo "Cas prêt dans $CASE"
