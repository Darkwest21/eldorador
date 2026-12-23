#!/bin/bash
# Celá cesta hráče: přeinstalace přes starou verzi, dosah, nastavení, aktualizace uvnitř hry.
OUT=$1; mkdir -p "$OUT"; P=cz.vezar.hra; R="$OUT/vysledek.txt"
log() { echo "$*" | tee -a "$R"; }
log "Android $(adb shell getprop ro.build.version.release), stránka $(adb shell getconf PAGE_SIZE)"
adb shell settings put secure immersive_mode_confirmations confirmed
start() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep "$1"; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
tap() { python3 -c "
W,H,x,y=2400,1080,$1,$2
k=min(W/1280,H/720); print(int((W-1280*k)/2+x*k), int((H-720*k)/2+y*k))" | xargs adb shell input tap; sleep "${3:-2}"; }
inst() { log "$1: $(adb install -r "apk/$1.apk" 2>&1 | tail -2 | tr '\n' ' ')"; }

inst Vezar-0.2; inst Vezar-0.3
adb shell dumpsys package $P | grep versionName | tee -a "$R"
start 40
tap 348 684; tap 480 360; shot 1-dosah
tap 480 360; shot 2-postaveno
tap 1232 36 12; shot 3-nastaveni
tap 820 648 12; shot 4-nejnovejsi

# Zkušební APK je stejné, jen bere aktualizace ze zkušební větve.
inst Vezar-0.3-test
adb shell pm clear $P >/dev/null
adb logcat -c; start 40
tap 1232 36 10; shot 5-nabidka
OLD=$(adb shell pidof $P)
tap 640 580 25; shot 6-po-aktualizaci
log "restart: pid $OLD -> $(adb shell pidof $P)"
adb shell am force-stop $P; sleep 2; start 25; shot 7-dalsi-spusteni
log "Stažené soubory: [$(adb shell ls /sdcard/Download | tr '\n' ' ')]"
adb logcat -d | grep -iE ' godot |AndroidRuntime|vezar|Phoenix' | tail -250 > "$OUT/log.txt"
exit 0
