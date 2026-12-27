#!/bin/sh

# [upgrade_daten] Argumente des Installers festhalten - unten sichert der gemeinsame Baustein
# [upgrade_daten] upgrade_daten.sh (neben diesem Skript) den ganzen Datenordner.
UPGD_ORDNER="$3"; UPGD_WURZEL="$5"
[ -f "$(dirname "$0")/upgrade_daten.sh" ] || { echo "<FAIL> Der Baustein upgrade_daten.sh fehlt neben $(basename "$0") - das Paket ist unvollstaendig, nichts angefasst."; exit 2; }
# [upgrade_daten] Einstellungen und Dienstmerker festhalten; nach einem abgebrochenen Update zuerst dessen Stand herstellen.
. "$(dirname "$0")/upgrade_daten.sh" && upgrade_daten_anfang "$UPGD_ORDNER" "$UPGD_WURZEL" "$(dirname "$0")"

ARGV0=$0 # Zero argument is shell command
ARGV1=$1 # First argument is temp folder during install
ARGV2=$2 # Second argument is Plugin-Name for scipts etc.
ARGV3=$3 # Third argument is Plugin installation folder
ARGV4=$4 # Forth argument is Plugin version
ARGV5=$5 # Fifth argument is Base folder of LoxBerry
# Rueckfall, falls sudo die Umgebung ausgeraeumt hat (env_reset).
# Das fuenfte Argument ist das Wurzelverzeichnis und traegt immer.
LBHOMEDIR="${LBHOMEDIR:-$5}"
# W4 (Gruppe 14): dieselbe Torbedingung wie preinstall.sh - ohne config/plugins, data/plugins UND
# config/system/general.json unter der Wurzel und mit einem Ordnernamen ohne Pfadtrenner wird nichts angefasst.
# Bis 3.2.14 rechneten die Skripte ohne Argumente mit Pfaden wie /data/plugins/.upgrade_sicherung (gemessen,
# Pruefbericht W4). plugininstall.pl uebergibt immer fuenf Argumente (Regeln/06) - das Tor gilt Handaufrufen.
BASE="${5:-$LBHOMEDIR}"
PDIR="${3:-wifi_ng}"
if [ -z "$BASE" ] || [ ! -d "$BASE/config/plugins" ] || [ ! -d "$BASE/data/plugins" ] \
   || [ ! -f "$BASE/config/system/general.json" ]; then
    echo "<WARNING> Kein LoxBerry-Wurzelverzeichnis erkannt ('$BASE') - nichts angefasst."
    exit 2
fi
case "$PDIR" in
    ''|*/*|*..*) echo "<WARNING> Unzulaessiger Ordnername '$PDIR' - nichts angefasst."; exit 2 ;;
esac

# ---------- Marke "Aktualisierung laeuft" ----------
#
# ALS ERSTES, vor jedem anderen Schritt - ab hier gilt die Anlage als in
# Arbeit. Sie liegt NEBEN dem Datenordner: purge_installation loescht
# data/plugins/<ordner>/ ohne jede Bedingung (Regeln/06), der Nachbar mit
# dem Punkt im Namen bleibt.
#
# WARUM DIESE LINIE SIE BRAUCHT - am 18.09.2026 in WSL gemessen
# (Pruefung-WiFi-Scanner-NG-3.2.7/Pruefstaende/messe_luecke.sh):
#
#   Fall B1b: wird die Oberflaeche in der Luecke geoeffnet, findet sie die
#   mitgelieferte Vorgabe ohne Merkwort, erzeugt eines und speichert - und
#   ws_config_write() zieht dabei die Zweitschrift
#   config/plugins/<ordner>.wifi_scanner.backup mit. Gemessen: aus
#   "TOKEN=ECHTESMERKWORT..., USERS=2, MACS=<erfundene Adresse>" wurde
#   "TOKEN=5b09b7cf27a433e51ca1c2a9, USERS=0, MACS=" - in der Datei UND in
#   der Zweitschrift. (Im Pruefstand standen ausschliesslich erfundene
#   Werte; eine Adresse gehoert auch als Beispiel in keine Quelldatei.)
#
#   Fall B1c: postinstall.sh holt danach NICHTS mehr zurueck. Seine Probe
#   vergleicht die Pruefsumme mit der mitgelieferten Vorgabe, und die stimmt
#   nach dem Schreiben nicht mehr. Gemessen: nur die Zeile
#   "<OK> mqtt_subscriptions.cfg aus der Zweitschrift wiederhergestellt.",
#   die fuer wifi_scanner.cfg blieb aus. In der Gegenprobe C2 (ohne
#   Seitenaufruf) steht sie.
#
#   Fall C: postupgrade.sh rettet wifi_scanner.cfg aus der
#   upgrade_sicherung - die Zweitschrift daneben bleibt aber kaputt. Genau
#   aus ihr heilt ws_config_read() spaeter, und nur sie uebersteht eine
#   Neuinstallation. Der Schaden ueberlebt das Upgrade also.
#
# Die Oberflaeche, der Endpunkt, die Befehlsbruecke und der Haus-Abnehmer lesen
# die Marke; postupgrade.sh - das letzte Hakenskript dieser Linie - entfernt sie
# an seinem Ende.
WS_MARKE="$BASE/data/plugins/$PDIR.upgrade_laeuft"
date +%s > "$WS_MARKE" 2>/dev/null
if [ -s "$WS_MARKE" ]; then
    chmod 0644 "$WS_MARKE" 2>/dev/null
    echo "<OK> Start und Oberflaeche bis zum Ende der Installation gesperrt."
else
    # 05.11.2026: ohne Marke haelt die Installation das Update fuer eine Neuinstallation und legt die Einstellungen beiseite; bis hierher nur eine Warnung.
    rm -f "$WS_MARKE" 2>/dev/null
    echo "<FAIL> Die Marke $WS_MARKE liess sich nicht anlegen - die Aktualisierung wird abgebrochen,"
    echo "<FAIL> die bisherige Fassung bleibt unveraendert installiert."
    exit 2
fi
# ---------- Update-Schutz (05.11.2026, Bauart Govee 0.9.34) ----------
# plugininstall.pl bricht nur bei Rueckgabewert >1 vor purge_installation ab. Die Kopie entsteht als <Ziel>.neu.<pid>, traegt 0600,
# BEVOR Inhalt hineinkommt, wird mit cmp verglichen und erst dann per mv an ihren Platz gestellt: eine heile Sicherung bleibt heil.
ZS_FEHL=""
zs_hinlegen() {   # $1 Quelle, $2 Ziel
    [ -d "$2" ] && return 1
    zs_neu="$2.neu.$$"
    rm -f "$zs_neu" 2>/dev/null
    if ( : > "$zs_neu" ) 2>/dev/null && chmod 600 "$zs_neu" 2>/dev/null \
       && cp "$1" "$zs_neu" 2>/dev/null && cmp -s "$1" "$zs_neu" \
       && mv -f "$zs_neu" "$2" 2>/dev/null; then
        return 0
    fi
    rm -f "$zs_neu" 2>/dev/null
    return 1
}
zs_schluss() {   # Fehlschlag gesammelt: Marke weg, Abbruch vor purge_installation
    [ -n "$ZS_FEHL" ] || return 0
    echo "<FAIL> Nicht gesichert:$ZS_FEHL - die Aktualisierung wird abgebrochen, damit der Purge die Originale nicht loescht."
    echo "<FAIL> Die bisherige Fassung bleibt installiert. Bitte Platz und Rechte unter config/plugins und data/plugins pruefen."
    rm -f "$WS_MARKE" 2>/dev/null
    exit 2
}

# ---------- Gruppe 14: Befehlsbruecke und Haus-Abnehmer NACH der Marke anhalten ----------
# befehlsbruecke.sh start und ws_haus.sh start sowie ihre Waechter (cron.01min) pruefen dieselbe Marke und
# starten nicht, solange sie liegt (hoechstens 3600 s). Beim Update von 3.2.14 gibt es beide noch nicht - dann tut
# der Block nichts. 9>&-: keine offene Sperre vererben.
for WS_SH in befehlsbruecke.sh ws_haus.sh; do
    if [ -f "$BASE/bin/plugins/$PDIR/$WS_SH" ] && command -v bash >/dev/null 2>&1; then
        echo "<INFO> $WS_SH: $(timeout 40 bash "$BASE/bin/plugins/$PDIR/$WS_SH" stop 2>&1 9>&- | head -n 1)"
    fi
done

# ---------- Einen laufenden Suchlauf abwarten (3.2.32) ----------
# Er schreibt sein Abbild erst am Ende und legte es sonst im geleerten Datenordner neu an; der gesicherte Stand waere
# verworfen. Neue Laeufe enden an der Marke (bin/check.pl); Fassungen bis 3.2.31 kennen sie nicht, deshalb haelt
# dieses Skript die Sperre bis zu seinem Ende.
WS_SPERRE="$BASE/data/plugins/$PDIR/check.lock"
if [ -f "$WS_SPERRE" ] && [ -r "$WS_SPERRE" ] && command -v flock >/dev/null 2>&1; then
    exec 7<"$WS_SPERRE"
    if ! flock -n 7; then
        echo "<INFO> Ein Suchlauf laeuft noch - es wird hoechstens 90 Sekunden gewartet."
        if flock -w 90 7; then
            echo "<OK> Der Suchlauf ist fertig."
        else
            echo "<INFO> Der Suchlauf laeuft weiter - die Aktualisierung geht trotzdem weiter."
        fi
    fi
fi

# ---------- E9 (Gruppe 14, 3.2.15): den MQTT-Listener der Vorfassung abraeumen ----------
#
# Den eigenen Listener (bin/mqtt_listener.pl) gibt es seit 3.2.15 nicht mehr; Befehle nimmt die Befehlsbruecke an.
# Der alte Prozess laeuft beim Update aber weiter, auch nachdem purge_installation seine Datei geloescht hat - argv
# bleibt "perl <home>/bin/plugins/<ordner>/mqtt_listener.pl". Bis 3.2.14 hielt ihn preupgrade.sh gar nicht an und
# postupgrade.sh nur, wenn die Datei noch da war: ohne Datei im neuen Paket bliebe er stehen, hoerte weiter auf
# wifi_ng/cmd/# und schriebe in die zurueckgespielte Konfiguration. Deshalb hier OHNE Dateipruefung, argumentweise
# (argv[0] ein perl, argv[1] zeichengenau der Pfad, genau zwei Argumente - die Pruefung von 3.2.7), mit W4b-Form
# (kill -9 nur, wenn derselbe Prozess noch lebt und noch unserer ist) und Nachzaehlen. Gleichlautend in preupgrade.sh
# (direkt nach der Marke) und postinstall.sh (Rueckfall); beide Stellen zusammen pflegen.
WS_LISTENER="$BASE/bin/plugins/$PDIR/mqtt_listener.pl"
ws_ist_listener() {
    [ -r "/proc/$1/cmdline" ] || return 1
    ws_n=0
    ws_treffer=0
    while IFS= read -r ws_arg; do
        ws_n=$((ws_n + 1))
        if [ "$ws_n" = 1 ]; then
            case "${ws_arg##*/}" in
                perl|perl5*) ;;
                *) return 1 ;;
            esac
        elif [ "$ws_n" = 2 ] && [ "$ws_arg" = "$WS_LISTENER" ]; then
            ws_treffer=1
        fi
    done <<WS_ARGUMENTE
$( { tr '\0' '\n' < "/proc/$1/cmdline"; } 2>/dev/null )
WS_ARGUMENTE
    [ "$ws_treffer" = 1 ] && [ "$ws_n" = 2 ]
}
ws_listener_abraeumen() {
    ws_weg=0
    for D in /proc/[0-9]*; do
        P=${D#/proc/}
        ws_ist_listener "$P" || continue
        kill "$P" 2>/dev/null
        for i in 1 2 3 4 5; do
            kill -0 "$P" 2>/dev/null || break
            sleep 1
        done
        kill -0 "$P" 2>/dev/null && ws_ist_listener "$P" && kill -9 "$P" 2>/dev/null
        sleep 0.2 2>/dev/null
        if kill -0 "$P" 2>/dev/null && ws_ist_listener "$P"; then
            echo "<WARNING> Der MQTT-Listener der Vorfassung (PID $P) liess sich nicht beenden."
        else
            echo "<OK> MQTT-Listener der Vorfassung beendet (PID $P)."
            ws_weg=$((ws_weg + 1))
        fi
    done
    ws_rest=0
    for D in /proc/[0-9]*; do
        ws_ist_listener "${D#/proc/}" && ws_rest=$((ws_rest + 1))
    done
    if [ "$ws_rest" -gt 0 ]; then
        echo "<WARNING> Es laufen noch $ws_rest MQTT-Listener der Vorfassung - nach dem Update den LoxBerry neu starten."
    elif [ "$ws_weg" -eq 0 ]; then
        echo "<INFO> Es lief kein MQTT-Listener der Vorfassung."
    fi
}
ws_listener_abraeumen

# ---------- Inhaltsprobe ----------
#
# Ob eine Datei als Sicherung taugt, entscheidet ihr INHALT, nicht ihre
# Groesse. Bis 3.2.7 stand hier "[ -s datei ]": eine abgeschnittene
# Konfiguration ist nicht leer, bestand die Probe und wurde ueber die heile
# Zweitschrift kopiert. Gemessen am 18.09.2026 in WSL
# (Pruefung-WiFi-Scanner-NG-3.2.8/Pruefstaende/messe_welle2.sh, Faelle C1-C3):
# vor TOKEN= abgeschnitten, mitten in [USER2] abgeschnitten, Abo-Datei
# abgeschnitten - dreimal war die heile Zweitschrift danach fort.
#
# Heil ist eine Config::Simple-Datei, wenn sie mit einem Zeilenumbruch endet
# (ein Abbruch mitten in einer Zeile laesst ihn fast immer weg), jede Zeile
# leer, Kommentar, [Abschnitt] oder SCHLUESSEL=Wert ist, [BASE] da ist und
# USERS=n zu n vollstaendigen Abschnitten [USER1]..[USERn] mit NAME und MACS
# passt. Nicht erkannt wird ein Schnitt genau an einer Zeilengrenze innerhalb
# von [BASE] - dafuer gibt es die Probe auf das Merkwort in ws_darf_ersetzen.
#
# Gleichlautend in postinstall.sh; beide Stellen zusammen pflegen.
ws_cfg_heil() {
    [ -f "$1" ] && [ -r "$1" ] || return 1
    [ "$(tail -c 1 "$1" 2>/dev/null | wc -l)" -eq 1 ] || return 1
    awk '
        /^[ \t]*$/ || /^[ \t]*[;#]/ { next }
        /^[ \t]*\[[^]]+\][ \t]*$/ {
            ab = $0; gsub(/[][ \t]/, "", ab); ab = toupper(ab); gesehen[ab] = 1; next
        }
        index($0, "=") > 1 {
            k = substr($0, 1, index($0, "=") - 1); gsub(/[ \t]/, "", k); k = toupper(k)
            v = substr($0, index($0, "=") + 1); gsub(/^[ \t]+|[ \t\r]+$/, "", v)
            if (ab == "BASE" && k == "USERS") { users = v }
            if (k == "NAME" || k == "MACS") { hat[ab SUBSEP k] = 1 }
            next
        }
        { kaputt = 1 }
        END {
            if (kaputt || !("BASE" in gesehen) || users !~ /^[0-9]+$/) { exit 1 }
            for (i = 1; i <= users + 0; i++) {
                if (!(("USER" i) SUBSEP "NAME" in hat) || !(("USER" i) SUBSEP "MACS" in hat)) { exit 1 }
            }
            exit 0
        }' "$1" 2>/dev/null
}
# Die Abo-Datei fuer das MQTT-Gateway: ein Thema je Zeile. Heil heisst hier
# nur: mindestens ein Thema, und die letzte Zeile ist vollstaendig.
ws_abo_heil() {
    [ -f "$1" ] && [ -r "$1" ] || return 1
    [ "$(tail -c 1 "$1" 2>/dev/null | wc -l)" -eq 1 ] || return 1
    grep -q '[^[:space:]]' "$1" 2>/dev/null
}
ws_heil() {   # ws_heil cfg|abo <datei>
    case "$1" in
        cfg) ws_cfg_heil "$2" ;;
        abo) ws_abo_heil "$2" ;;
        *)   return 1 ;;
    esac
}
ws_token() {
    sed -n 's/^[[:space:]]*TOKEN[[:space:]]*=[[:space:]]*//p' "$1" 2>/dev/null | head -n 1 | tr -d '[:space:]'
}
# Pruefsummen der mitgelieferten Vorgaben - dieselben wie in postinstall.sh.
ws_vorgabe() {
    case "$1" in
        cfg) echo "383233087c3d801f0a7f00b1ad5aef00c2df34118dd7e7d0c403aa213d4a0354" ;;
        abo) echo "8e8f8a5e3c6ba7c6fbfe7d6fed9f81f663067d3964501f51ad051cd65d6d5d98" ;;
    esac
}
ws_sha() { sha256sum "$1" 2>/dev/null | cut -d" " -f1; }
# Darf <quelle> den vorhandenen Stand <ziel> (Zweitschrift oder Sicherung)
# ersetzen? Nur wenn die Quelle heil ist, und nie so, dass Inhalt verloren
# geht:
#   - traegt das Ziel ein Merkwort und die Quelle keines, bleibt das Ziel;
#   - ist die Quelle zeichengenau die mitgelieferte Vorgabe, das Ziel aber
#     nicht, bleibt das Ziel. So sieht die Konfiguration aus, wenn ein
#     frueherer Update-Versuch nach dem Kopierschritt des Installers
#     abbrach und das Update jetzt erneut laeuft (Fall D9).
# Ein Ziel, das selbst nicht heil ist, darf eine heile Quelle immer ersetzen.
ws_darf_ersetzen() {   # ws_darf_ersetzen cfg|abo <quelle> <ziel>
    ws_heil "$1" "$2" || return 1
    [ -f "$3" ] || return 0
    ws_heil "$1" "$3" || return 0
    if [ "$1" = "cfg" ] && [ -n "$(ws_token "$3")" ] && [ -z "$(ws_token "$2")" ]; then
        return 1
    fi
    if [ "$(ws_sha "$2")" = "$(ws_vorgabe "$1")" ] && [ "$(ws_sha "$3")" != "$(ws_vorgabe "$1")" ]; then
        return 1
    fi
    return 0
}

# Der Sicherungsordner liegt unter data/, NICHT unter /tmp.
#
# /tmp ist auf dem LoxBerry eine Ramdisk: bricht die Installation ab oder
# startet der Rechner dazwischen neu, ist die Sicherung weg. Und /tmp ist fuer
# jeden lesbar - in der Konfiguration stehen MAC-Adressen und Namen der
# ueberwachten Personen, also eine Anwesenheitsliste des Haushalts.
# Geaendert am 10.08.2026.
# Die Sicherung liegt NEBEN dem Ordner, nicht darin. Gemessen an
# sbin/plugininstall.pl (Zweig master, 23.08.2026): der Installer ruft
# &purge_installation nicht nur beim Deinstallieren, sondern auch im
# Upgrade-Zweig (:886), und deren Rumpf loescht ohne jede Bedingung
# (:1629 ff.) config/plugins/<x>/, bin/plugins/<x>/, data/plugins/<x>/,
# templates/plugins/<x>/ und beide webfrontend/-Ordner. Eine Sicherung IN
# data/plugins/<x>/ wird also von genau dem Schritt vernichtet, den sie
# ueberdauern soll. Der Punkt im Namen ist der ganze Unterschied:
# "rm -rf .../<x>/" trifft den Nachbarn "<x>.upgrade_sicherung" nicht.
#
# DIE ALTE SICHERUNG FAELLT ERST, WENN DIE NEUE STEHT.
#
# Bis 3.2.7 stand hier "rm -rf $SICHER", danach mkdir und zwei "cp -p -r".
# Gemessen am 18.09.2026 in WSL (Bestand-2026-09-18/klasse-D, und
# Pruefung-WiFi-Scanner-NG-3.2.8/Pruefstaende/messe_welle2.sh, Faelle D1/D2):
# bricht ein Upgrade nach purge_installation ab und wird es erneut
# angestossen, ist die Sicherung die EINZIGE Abschrift der Konfiguration -
# und der zweite Lauf loeschte sie, bevor er feststellte, dass es nichts
# Neues mehr zu sichern gab (config/plugins/<x>/ ist ja schon fort). Von 12
# Dateien mit Merkwort blieb eine uebrig. Unter "ulimit -f 0" (jeder
# Schreibvorgang scheitert, wie auf einer vollen Karte) dasselbe.
#
# Jetzt nach dem Muster aus GardenaSmartSystem (preupgrade.sh): neu in
# <sicherung>.neu, jede Datei der Konfiguration byteweise nachgesehen, dann
# umbenennen; die alte faellt erst danach. Und: eine Sicherung mit heiler
# wifi_scanner.cfg wird nie durch eine ohne ersetzt.
SICHER="$BASE/data/plugins/$PDIR.upgrade_sicherung"
NEU="$SICHER.neu"
KONF="$BASE/config/plugins/$PDIR"
echo "<INFO> Creating backup folder for upgrading"
# $NEU ist nur der Rest eines frueheren, abgebrochenen Laufs dieses Blocks.
rm -rf "$NEU" 2>/dev/null
# E6 (Gruppe 14): die Protokolle werden nicht mehr gesichert - log/plugins/<ordner> loescht der Installer beim
# Upgrade nicht (Regeln/06: nur bei "all"); das Zurueckspielen ueberschrieb hoechstens neue Zeilen.
mkdir -p "$NEU/config" 2>/dev/null
chmod 0700 "$NEU" 2>/dev/null

SICHER_OK=0
if [ -d "$KONF" ]; then
    echo "<INFO> Backing up existing config files"
    if cp -p -r "$KONF/." "$NEU/config/" 2>/dev/null; then
        CP_RC=0
    else
        CP_RC=$?
    fi
    # Die Wirkung pruefen, nicht den Rueckgabewert allein (Hausregeln, 2).
    ABWEICHEND=$( { cd "$KONF" && find . -type f | while IFS= read -r f; do
                      cmp -s "$f" "$NEU/config/$f" || printf '%s ' "${f#./}"
                  done; } 2>/dev/null || echo "(Konfiguration nicht lesbar)" )
    if [ "$CP_RC" -eq 0 ] && [ -z "$ABWEICHEND" ]; then
        SICHER_OK=1
    else
        echo "<WARNING> Die Konfiguration liess sich NICHT vollstaendig sichern"
        echo "<WARNING> (cp Rueckgabewert $CP_RC; nicht in der Sicherung: ${ABWEICHEND:-keine})."
        ZS_FEHL="$ZS_FEHL Konfiguration"
    fi
else
    echo "<INFO> Keine Konfiguration vorhanden."
fi
# Liegt schon eine Sicherung, entscheidet der Inhalt wie bei der Zweitschrift
# (ws_darf_ersetzen): eine abgeschnittene wifi_scanner.cfg (Fall D10) oder die
# blosse Vorgabe aus einem abgebrochenen frueheren Versuch (Fall D9) ersetzt
# keine Sicherung mit echten Einstellungen.
if [ "$SICHER_OK" = "1" ] && [ -d "$SICHER" ] \
        && ! ws_darf_ersetzen cfg "$NEU/config/wifi_scanner.cfg" "$SICHER/config/wifi_scanner.cfg"; then
    SICHER_OK=0
    echo "<WARNING> Die jetzige wifi_scanner.cfg traegt weniger als die der bisherigen"
    echo "<WARNING> Sicherung (unvollstaendig, ohne Merkwort oder nur die Vorgabe)."
fi

if [ "$SICHER_OK" = "1" ]; then
    rm -rf "$SICHER.alt" 2>/dev/null
    if [ -d "$SICHER" ]; then mv "$SICHER" "$SICHER.alt" 2>/dev/null; fi
    if mv "$NEU" "$SICHER" 2>/dev/null; then
        rm -rf "$SICHER.alt" 2>/dev/null
        echo "<OK> Einstellungen fuer das Update gesichert."
    else
        if [ -d "$SICHER.alt" ] && [ ! -e "$SICHER" ]; then mv "$SICHER.alt" "$SICHER" 2>/dev/null; fi
        rm -rf "$NEU" 2>/dev/null
        echo "<WARNING> Die neue Sicherung liess sich nicht an ihren Platz bringen."
        echo "<WARNING> Platz und Rechte in $BASE/data/plugins pruefen."
        ZS_FEHL="$ZS_FEHL Update-Sicherung"
    fi
else
    rm -rf "$NEU" 2>/dev/null
    if [ -d "$SICHER" ]; then
        echo "<WARNING> Die bisherige Sicherung unter $SICHER bleibt unangetastet."
    fi
fi

# ==== NETZ-EINSTELLUNGEN-UPDATE (automatisch eingefuegt, nicht doppeln) ====
# Zweitschrift NEBEN den Konfigurationsordner, zusaetzlich zur bisherigen
# Sicherung. Grund: der Installer kopiert config/* aus dem Archiv ueber
# config/plugins/<ordner> (plugininstall.pl Zeile 899, cp -r ohne -n) und
# ueberschreibt dabei die Datei des Nutzers. Bisher haing die Rettung allein
# an postupgrade.sh. Laeuft das aus irgendeinem Grund nicht durch, greift
# jetzt postinstall.sh auf diese Zweitschrift zu - sie liegt ausserhalb des
# ueberschriebenen Ordners und wird vom Installer nicht angefasst.
NETZ_BASE="$BASE"
NETZ_PDIR="$PDIR"
NETZ_CFG="$NETZ_BASE/config/plugins/$NETZ_PDIR"
# Entschieden wird nach Inhalt (ws_darf_ersetzen oben), geschrieben
# unteilbar: erst <zweitschrift>.neu, nachgesehen, dann umbenannt. Ein
# "cp -p" direkt auf die Zweitschrift kappt sie beim Oeffnen - bricht es
# danach ab, ist weder die alte noch eine neue da (dieselbe Bauart wie oben).
netz_zweitschrift() {   # netz_zweitschrift cfg|abo <datei>
    quelle="$NETZ_CFG/$2"
    ziel="$NETZ_BASE/config/plugins/$NETZ_PDIR.backup.$2"
    [ -f "$quelle" ] || return 0
    if ! ws_darf_ersetzen "$1" "$quelle" "$ziel"; then
        if [ -f "$ziel" ]; then
            echo "<WARNING> $2 traegt weniger als die Zweitschrift daneben (unvollstaendig,"
            echo "<WARNING> ohne Merkwort oder nur die Vorgabe) - die Zweitschrift bleibt, wie sie ist."
        else
            echo "<WARNING> $2 ist nicht vollstaendig - keine Zweitschrift angelegt."
        fi
        return 0
    fi
    if zs_hinlegen "$quelle" "$ziel"; then
        echo "<OK> Zweitschrift von $2 angelegt."
    else
        echo "<WARNING> Die Zweitschrift von $2 liess sich nicht schreiben; die bisherige bleibt."
        ZS_FEHL="$ZS_FEHL $2"
    fi
}
# 3.2.24 (Sicherungsmodul, 18.11.2026): EINE Zweitschrift unter EINEM Namen. Bis 3.2.23 schrieb die Oberflaeche
# bei jedem Speichern <ordner>.wifi_scanner.backup und dieses Skript <ordner>.backup.wifi_scanner.cfg - zwei
# Verfahren fuer dieselbe Datei (Regeln/05: ein Sicherungsverfahren, nicht zwei). Seit 3.2.24 schreibt auch die
# Oberflaeche den Namen des Hausstandards. Der alte Name wird hier uebernommen: ist die Zweitschrift darunter heil
# und juenger als die unter dem neuen Namen (oder fehlt diese), tritt sie an deren Stelle, wenn ws_darf_ersetzen
# es erlaubt (dieselbe Inhaltsregel wie unten). Danach entscheidet netz_zweitschrift wie bisher, ob die
# Konfiguration selbst sie ersetzt. Steht unter dem neuen Namen eine heile Zweitschrift, faellt der alte weg - er
# bleibt nicht verwaist liegen (postinstall.sh spielt nur den neuen zurueck).
WS_ZS_ALT="$NETZ_BASE/config/plugins/$NETZ_PDIR.wifi_scanner.backup"
WS_ZS_NEU="$NETZ_BASE/config/plugins/$NETZ_PDIR.backup.wifi_scanner.cfg"
if [ -f "$WS_ZS_ALT" ] && { [ ! -f "$WS_ZS_NEU" ] || [ "$WS_ZS_ALT" -nt "$WS_ZS_NEU" ]; } \
        && ws_darf_ersetzen cfg "$WS_ZS_ALT" "$WS_ZS_NEU"; then
    if zs_hinlegen "$WS_ZS_ALT" "$WS_ZS_NEU"; then
        echo "<OK> Die Zweitschrift unter dem bisherigen Namen ist uebernommen ($WS_ZS_NEU)."
    else
        echo "<WARNING> Die Zweitschrift unter dem bisherigen Namen liess sich nicht uebernehmen; sie bleibt liegen."
    fi
fi
netz_zweitschrift abo mqtt_subscriptions.cfg
netz_zweitschrift cfg wifi_scanner.cfg
if [ -f "$WS_ZS_ALT" ] && ws_heil cfg "$WS_ZS_NEU"; then
    if rm -f "$WS_ZS_ALT" 2>/dev/null && [ ! -e "$WS_ZS_ALT" ]; then
        echo "<INFO> Die Zweitschrift unter dem bisherigen Namen ist entfernt; es gilt $WS_ZS_NEU."
    else
        echo "<WARNING> Die Zweitschrift unter dem bisherigen Namen liess sich nicht entfernen ($WS_ZS_ALT)."
    fi
fi

zs_schluss
# befehle/ ueberlebt das Update bewusst nicht: die Befehlsbruecke legt den Ordner samt Optionsdatei beim
# Start neu an (Regeln/06, Entscheidung des Hausherrn 15.11.2026). Alles andere im Datenordner traegt der
# Baustein unten ueber das Update.
UPGD_OHNE="befehle"
# [upgrade_daten] Gemeinsamer Baustein (Werkzeuge/gemeinsam/upgrade_daten.sh): den ganzen Datenordner
# [upgrade_daten] neben den Ordner sichern; misslingt das, bricht die Aktualisierung mit Rueckgabe 2 ab.
if [ -f "$(dirname "$0")/upgrade_daten.sh" ] && . "$(dirname "$0")/upgrade_daten.sh"; then
    upgrade_daten_sichern "$UPGD_ORDNER" "$UPGD_WURZEL" || exit 2
else
    echo "<FAIL> Der Baustein upgrade_daten.sh fehlt neben $(basename "$0") - die Aktualisierung wird abgebrochen,"
    echo "<FAIL> die bisherige Fassung bleibt installiert."
    exit 2
fi
exit 0
