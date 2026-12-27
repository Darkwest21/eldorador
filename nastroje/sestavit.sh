#!/bin/bash
# Sestaví APK, soubor aktualizace (.pck) a verze.json do složky $1.
# Potřebuje: GODOT (cesta ke Godotu 4.7.2), KLIC (release.keystore), HESLO (soubor s heslem).
# Volitelně URL = jiná adresa aktualizací (pro testy).
set -euo pipefail
SRC=$(cd "$(dirname "$0")/.." && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); W=$(mktemp -d)
cp -r "$SRC/." "$W"; rm -rf "$W/.godot" "$W/.git"; cd "$W"
[ -n "${URL:-}" ] && sed -i "s#^config/update_url=.*#config/update_url=\"$URL\"#" project.godot
BUILD=$(sed -n 's/^const BUILD := \([0-9]*\)$/\1/p' scripts/version.gd); NAME=${BUILD:?Ve scripts/version.gd chybí celé číslo BUILD} # jedno číslo všude
sed -i "s#^version/code=.*#version/code=$BUILD#; s#^version/name=.*#version/name=\"$BUILD\"#" export_presets.cfg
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
# APK_MIN = nejstarší instalace, která ještě stačí (zvýšit, když se změní ikona nebo oprávnění).
APK_MIN=${APK_MIN:-23} NEWS=${NEWS:-} python3 - "$OUT" "$BUILD" "$NAME" <<'P'
import hashlib,json,os,sys
out,build,name=sys.argv[1:]; f=f"Vezar-{build}.pck"
json.dump({"build":int(build),"name":name,"file":f,"news":os.environ["NEWS"],
  "size":os.path.getsize(f"{out}/{f}"),"apk_size":os.path.getsize(f"{out}/Vezar-{name}.apk"),
  "sha256":hashlib.sha256(open(f"{out}/{f}","rb").read()).hexdigest(),
  "apk_min":int(os.environ["APK_MIN"]),"apk_url":f"https://github.com/Darkwest21/eldorador/raw/apk/Vezar-{name}.apk",
  "apk_sha256":hashlib.sha256(open(f"{out}/Vezar-{name}.apk","rb").read()).hexdigest()},open(f"{out}/verze.json","w"),ensure_ascii=False,indent=1)
P
rm -rf "$W"; ls -l "$OUT"
