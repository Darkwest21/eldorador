#!/bin/bash
# Sestaví APK, soubor aktualizace (.pck) a verze.json do složky $1.
# Potřebuje: GODOT (cesta ke Godotu 4.7.2), KLIC (release.keystore), HESLO (soubor s heslem).
# Volitelně URL = jiná adresa aktualizací (pro testy).
set -euo pipefail
SRC=$(cd "$(dirname "$0")/.." && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); W=$(mktemp -d)
cp -r "$SRC/." "$W"; rm -rf "$W/.godot" "$W/.git"; cd "$W"
[ -n "${URL:-}" ] && sed -i "s#^config/update_url=.*#config/update_url=\"$URL\"#" project.godot
NAME=$(sed -n 's/^const NAME := "\(.*\)"/\1/p' scripts/version.gd); BUILD=$(sed -n 's/^const BUILD := //p' scripts/version.gd)
sed -i "s#^config/build=.*#config/build=$BUILD#" project.godot
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KLIC GODOT_ANDROID_KEYSTORE_RELEASE_USER=vezar
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$(cat "$HESLO")
"$GODOT" --headless --import >import.log 2>&1
if grep -E 'SCRIPT ERROR|Parse Error' import.log; then exit 1; fi
"$GODOT" --headless --export-pack Android "$OUT/Vezar-$BUILD.pck" >pck.log 2>&1
"$GODOT" --headless --export-release Android raw.apk >apk.log 2>&1
python3 nastroje/fix_apk.py raw.apk fixed.apk
zipalign -f -p 4 fixed.apk aligned.apk
apksigner sign --ks "$KLIC" --ks-pass "file:$HESLO" --ks-key-alias vezar --v4-signing-enabled false --out "$OUT/Vezar-$NAME.apk" aligned.apk >/dev/null 2>&1
NEWS=${NEWS:-} python3 - "$OUT" "$BUILD" "$NAME" <<'P'
import hashlib,json,os,sys
out,build,name=sys.argv[1:]; f=f"Vezar-{build}.pck"
json.dump({"build":int(build),"name":name,"file":f,"news":os.environ["NEWS"],
  "sha256":hashlib.sha256(open(f"{out}/{f}","rb").read()).hexdigest()},open(f"{out}/verze.json","w"),ensure_ascii=False,indent=1)
P
rm -rf "$W"; ls -l "$OUT"
