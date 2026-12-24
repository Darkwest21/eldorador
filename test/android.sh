#!/bin/bash
# Zkouška na virtuálním telefonu: hra ve verzi 39 se uvnitř sama aktualizuje na novou,
# rozehraná hra musí zůstat, pak obrana, osada, schování hry, tlačítko Zpět a čistá instalace.
# Zkušební APK (Vezar-39-test.apk) bere aktualizace z větve aktualizace-test a vypisuje FPS.
OUT=$1; mkdir -p "$OUT"; P=cz.vezar.hra; R="$OUT/vysledek.txt"
NEW=$(ls apk/Vezar-[0-9]*.apk | grep -oE 'Vezar-[0-9]+\.apk' | grep -oE '[0-9]+' | sort -n | tail -1)
log() { echo "$*" | tee -a "$R"; }
start() { # čekání po spuštění; virtuální telefon hned po startu první pokus občas zahodí
  for try in 1 2 3 4; do
    adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 6
    [ -n "$(adb shell pidof $P)" ] && break; log "spuštění: $try. pokus nic"; sleep 10
  done; sleep "$1"; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
# Displej je zmenšený na 1280×720, ať počítání bez grafické karty stíhá; ťuká se rovnou v souřadnicích hry.
tap() { adb shell input tap "$1" "$2"; sleep "${3:-2}"; }
fps() { sleep 14; log "$1: $(adb logcat -d | grep -oE 'Project FPS: [0-9]+' | tail -11 | awk '{s+=$3;n++} END {if (n) printf "%.1f FPS", s/n; else printf "FPS neznámé"}'), paměť $(adb shell dumpsys meminfo $P | awk '/TOTAL PSS:/ {printf "%d MB", $3/1024; exit}')"; }

log "Android $(adb shell getprop ro.build.version.release), nová verze $NEW"
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
adb shell wm size 720x1280; adb shell wm density 280; sleep 5
adb logcat -G 16M; adb logcat -c
log "instalace 39: $(adb install -r apk/Vezar-39-test.apk 2>&1 | tail -1)"

start 40; shot 01-39-menu; fps "menu 39"
tap 220 321 4                                   # Obrana: dva kameníci, první vlna
tap 184 684; tap 480 360; tap 480 360 3
tap 184 684; tap 544 360; tap 544 360 3
tap 567 36 9; shot 02-39-obrana; fps "obrana 39"
tap 764 36 4; tap 220 395 4                     # Menu, Osada: pila a kladivo
tap 282 660 3; tap 580 668 3; tap 640 330 3; tap 493 668 8
shot 03-39-osada; fps "osada 39"
tap 395 36 4; tap 220 543 12; shot 04-39-nabidka # Menu, Nastavení
OLD=$(adb shell pidof $P)
tap 640 601 45; shot 05-po-aktualizaci
NOW=$(adb shell pidof $P)
log "aktualizace: proces $OLD -> ${NOW:-nic}"
[ -z "$NOW" ] && start 25

shot 06-nova-menu; fps "menu $NEW"
tap 220 395 5; shot 07-nova-osada; fps "osada $NEW"
tap 397 36 4; tap 220 321 5; shot 08-nova-obrana; fps "obrana $NEW"
adb shell input keyevent KEYCODE_HOME; sleep 4; start 6; shot 09-pozastaveno
tap 640 366 5; shot 10-pokracuje
adb shell input keyevent KEYCODE_BACK; sleep 4; shot 11-zpet-do-menu
adb shell am force-stop $P; sleep 2; start 25; shot 12-dalsi-spusteni
adb logcat -d | grep -iE ' godot |AndroidRuntime|DEBUG   :' | grep -v 'Project FPS' | tail -300 > "$OUT/log.txt"

adb uninstall $P >/dev/null 2>&1; adb logcat -c
log "čistá instalace $NEW: $(adb install "apk/Vezar-$NEW.apk" 2>&1 | tail -1)"
start 35; shot 13-cista-menu
# Po položení základů muž ustoupí před ně, proto se na něj ťuká níž.
tap 220 395 5; tap 282 660 3; tap 580 668 4; tap 646 385 3; tap 493 668 12; shot 14-cista-osada
tap 397 36 4; tap 220 321 4; tap 184 684; tap 480 360; tap 480 360 3; shot 15-cista-obrana
log "běží: $(adb shell pidof $P | wc -w)"
log "Stažené soubory: [$(adb shell ls /sdcard/Download | tr '\n' ' ')]"
adb logcat -d | grep -iE ' godot |AndroidRuntime|DEBUG   :' | tail -200 > "$OUT/log-cista.txt"
log "chyby skriptů a pády hry: $(cat "$OUT"/log*.txt | grep -cE "SCRIPT ERROR|Parse Error|Process: $P|>>> $P <<<")"
exit 0
