#!/usr/bin/env bash
# Prépare la VM Linux comme poste d'analyse forensique isolé.
# Les fichiers des labs (images mémoire, échantillons) ne passent jamais
# sur le poste de travail personnel, ils sont analysés ici.
# Usage : bash setup_forensic_vm.sh
set -euo pipefail

echo "1. Outils système (7-Zip pour les archives protégées, Sleuth Kit, YARA)"
sudo apt-get update -qq
sudo apt-get install -y -qq python3-venv python3-dev build-essential \
  p7zip-full unzip sleuthkit yara jq >/dev/null

echo "2. Volatility 3 dans un environnement Python dédié"
python3 -m venv "$HOME/venvs/vol3"
"$HOME/venvs/vol3/bin/pip" install -q --upgrade pip
"$HOME/venvs/vol3/bin/pip" install -q "volatility3[full]"

echo "3. Raccourcis dans ~/.bashrc"
if ! grep -q "venvs/vol3" "$HOME/.bashrc"; then
  {
    echo ""
    echo "# Poste forensique"
    echo "export PATH=\"\$HOME/venvs/vol3/bin:\$PATH\""
    echo "export DFIR_LAB=\"$(cd "$(dirname "$0")" && pwd)\""
  } >> "$HOME/.bashrc"
fi
mkdir -p "$HOME/cases"

echo
"$HOME/venvs/vol3/bin/vol" --help | head -1
echo "Poste prêt. Reconnecte-toi ou lance : source ~/.bashrc"
