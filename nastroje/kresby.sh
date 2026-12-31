#!/bin/bash
# Překreslí všechny obrázky a složí je do jednoho listu. Potřebuje python3, cairosvg a Pillow.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p kresby && touch kresby/.gdignore && rm -f kresby/*.svg
for part in art art_pole art_zvirata art_efekty art_biomy art_stavba art_ptaci art_dino art_zver art_obrana art_stromy art_priroda art_bosove art_les art_savana art_kameny art_brod; do python3 "nastroje/$part.py"; done
python3 nastroje/listy.py
