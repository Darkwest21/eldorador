#!/bin/bash
# Nainstaluje a spustí každé APK v emulátoru, výsledky uloží do $1.
OUT=$1; mkdir -p "$OUT"; P=cz.vezar.hra
{
  echo "Android $(adb shell getprop ro.build.version.release), API $(adb shell getprop ro.build.version.sdk)"
  echo "ABI: $(adb shell getprop ro.product.cpu.abilist)"
  echo "Stránka paměti: $(adb shell getconf PAGE_SIZE)"
} | tee "$OUT/vysledek.txt"
adb shell settings put secure immersive_mode_confirmations confirmed
for APK in apk/*.apk; do
  N=$(basename "$APK" .apk)
  adb uninstall $P >/dev/null 2>&1
  adb logcat -c
  echo "== $N instalace: $(adb install "$APK" 2>&1 | tail -3 | tr '\n' ' ')" | tee -a "$OUT/vysledek.txt"
  if adb shell pm path $P | grep -q package; then
    adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER $P | tail -1 > act.txt
    adb shell am start -W -n "$(tr -d '\r' < act.txt)" 2>&1 | tee -a "$OUT/vysledek.txt"
    sleep 45
    adb exec-out screencap -p > "$OUT/$N-start.png"
    read -r W H < <(adb shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+' | tr 'x' ' ')
    [ "$W" -lt "$H" ] && { T=$W; W=$H; H=$T; }
    # Přepočet z herních souřadnic 1280x720 (obraz je na displeji vystředěný).
    tap() { python3 -c "
W,H,x,y=$W,$H,$1,$2
k=min(W/1280,H/720); print(int((W-1280*k)/2+x*k), int((H-720*k)/2+y*k))" | xargs adb shell input tap; sleep 3; }
    tap 116 684; tap 288 360; tap 580 684; tap 160 232; tap 594 36
    sleep 4
    adb exec-out screencap -p > "$OUT/$N-hra.png"
    echo "běží: pid=$(adb shell pidof $P)" | tee -a "$OUT/vysledek.txt"
    adb shell dumpsys package $P | grep -iE 'primaryCpuAbi|versionName|targetSdk' | tee -a "$OUT/vysledek.txt"
  fi
  adb logcat -d | grep -iE 'godot|PackageManager|PackageInstaller|AndroidRuntime|DEBUG  |vezar|InstallPackage' | tail -300 > "$OUT/$N-log.txt"
done
exit 0
