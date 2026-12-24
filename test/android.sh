#!/bin/bash
# Aktualizace z 0.3 na novou verzi uvnitř hry, menu, nastavení a lišta u vybrané jednotky.
OUT=$1; mkdir -p "$OUT"; P=cz.vezar.hra; R="$OUT/vysledek.txt"
log() { echo "$*" | tee -a "$R"; }
log "Android $(adb shell getprop ro.build.version.release)"
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
start() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep "$1"; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
tap() { python3 -c "
W,H,x,y=2400,1080,$1,$2
k=min(W/1280,H/720); print(int((W-1280*k)/2+x*k), int((H-720*k)/2+y*k))" | xargs adb shell input tap; sleep "${3:-2}"; }

# Zkušební APK 0.3 bere aktualizace ze zkušební větve.
log "instalace: $(adb install -r apk/Vezar-0.3-test.apk 2>&1 | tail -1)"
adb logcat -c; start 40
tap 1232 36 10; shot 1-nabidka
OLD=$(adb shell pidof $P)
tap 640 580 30; shot 2-po-aktualizaci
log "restart: pid $OLD -> $(adb shell pidof $P)"
shot 3-menu
tap 640 372 4; shot 4-nastaveni
tap 866 72 3
tap 640 292 3; shot 5-hra
tap 348 684; tap 480 360; tap 480 360 3
tap 480 360 3; shot 6-jen-vylepseni
tap 1100 500 3; shot 7-zase-stavby
tap 1232 36 3; tap 790 344 4; shot 8-menu-pokracovat
tap 640 372 5; shot 9-nova-hra
adb shell am force-stop $P; sleep 2; start 25; shot 10-dalsi-spusteni
log "Stažené soubory: [$(adb shell ls /sdcard/Download | tr '\n' ' ')]"
adb logcat -d | grep -iE ' godot |AndroidRuntime' | tail -250 > "$OUT/log.txt"
log "chyby skriptů: $(grep -cE 'SCRIPT ERROR|Parse Error|FATAL EXCEPTION' "$OUT/log.txt")"
exit 0
