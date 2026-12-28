# WiFi Scanner NG

Anwesenheitserkennung für LoxBerry: Das Plugin prüft, ob die Geräte
bestimmter Personen im Netz erreichbar sind, und meldet „anwesend" oder
„abwesend" an den Miniserver.

Fortführung des [WifiScanner-Plugins von Dominik
Holland](https://github.com/Gagi2k/LoxBerry-Plugin-WifiScanner) (Apache
License 2.0). Herkunft und die vollständige Liste der Änderungen stehen in
[NOTICE](NOTICE).

## Neu in 3.2.34

- **„Der WLAN-Scanner ist seit einer Viertelstunde gestört“ zählt nur geprüfte Zeit:** War der LoxBerry aus oder die Suche abgeschaltet, beginnt die Viertelstunde neu. Bisher kam die Meldung nach einer Pause schon beim ersten gescheiterten Suchlauf, etwa wenn die Fritz!Box noch startete. Das gilt für jeden Takt, auch für den stündlichen. Wird die Suche während einer gemeldeten Störung abgeschaltet, endet die Störung ohne „läuft wieder“.
- **Suchaufträge zählen nicht mit:** Ob der Scanner gestört ist, entscheidet nur die regelmäßige Suche, in den Meldungen wie im Healthcheck. Bisher hieß es „Der WLAN-Scanner läuft wieder“, wenn die Fritz!Box noch gestört war und ein Suchauftrag nur mit Ping gelang; danach kam die Störung noch einmal.
- **Keine Störungsmeldung ohne Einrichtung:** Ist noch keine Person angelegt oder die regelmäßige Suche ausgeschaltet, meldet und sagt das Plugin keinen Ausfall an, wie es auch der Healthcheck hält. Ein gescheiterter Suchauftrag aus Loxone steht weiter im Reiter *Einstellungen* und in `status/ok`.
- **Suche läuft weiter, wenn eine Ansage hängt:** Kam die Weitergabe einer Meldung nicht zurück, blieben alle weiteren Suchläufe aus. Jetzt bricht das Plugin sie nach 15 Sekunden ab.
- **Ansagen und SignalBot:** Hat sich eine Störung schon erledigt, bevor die Meldung hinausgeht, wird sie nicht mehr gesendet. Was während einer laufenden Ansage dazukommt, geht gleich danach hinaus und bleibt nicht liegen. Tritt dieselbe Störung nach einer Entwarnung bald wieder ein und hält an, kommt die zweite Meldung, sobald die eingestellte Sperre („Dieselbe Meldung frühestens wieder nach“) vorbei ist; bisher blieb sie aus. Wird eine Meldung eingeschaltet, während die Störung schon besteht, kommt sie nach der üblichen Wartezeit einmal; bisher blieb sie aus. Wer die Ansage ausschaltet, während eine Meldung noch auf das Ende der Sperre wartet, bekommt sie über SignalBot, sofern das eingeschaltet ist.
- **Healthcheck bei voller oder gesperrter Speicherkarte:** Lassen sich Daten- oder Konfigurationsordner des Plugins nicht beschreiben, nennt der Healthcheck das jetzt als Warnung.
- **SignalBot ohne Broker:** Ist der MQTT-Broker gerade nicht erreichbar, holt das Plugin die Meldung nach, sobald er wieder da ist, auch die Entwarnung. Bisher ging sie verloren.
- **Healthcheck ohne Meldeweg:** Der Healthcheck zeigt eine Störung jetzt auch dann, wenn weder Ansage noch SignalBot eingerichtet ist.

## Neu in 3.2.33

- **Neu – Zustand im Healthcheck des LoxBerry:** Das Plugin meldet dem LoxBerry selbst, ob es arbeitet. Geprüft wird: Zeitplan und Alter des letzten Suchlaufs, eine länger anhaltende Störung der Suche, Personen ohne Adresse, die Schnellprüfung beim Weggehen, der Weg über MQTT und die Haken im MQTT-Gateway V2. Zu sehen ist das in LoxBerry unter *Healthcheck*.
- Fehlt in der `general.json` die Angabe, ob das MQTT-Gateway von selbst startet (LoxBerry 3.0), gilt es jetzt wie bei LoxBerry selbst als eingeschaltet. Bisher meldete das Plugin dort zu Unrecht, das Gateway sei aus.
- Gehen die Einstellungen verloren oder sind sie beschädigt, holt das Öffnen der Seite sie aus der Zweitschrift zurück. Bisher überschrieb es dann auch die Zweitschrift mit den Vorgaben.
- Wird eine abgebrochene Aktualisierung wiederholt, etwa nach einem Stromausfall, kommen Einstellungen und Daten auf den Stand davor zurück.
- Springt die Uhr des LoxBerry während einer Aktualisierung zurück, ruht der Hintergrundlauf trotzdem bis zu ihrem Ende. Bisher konnte er mitten in der Aktualisierung anlaufen.

## Neu in 3.2.32

- **Behoben – Suchlauf während eines Updates:** Ein Suchlauf, der beim Beginn des Updates schon lief, schrieb sein Ergebnis in den gerade geleerten Datenordner; der gesicherte Stand wurde dann verworfen, und das Installationsprotokoll warnte. Das Update wartet jetzt bis zu 90 Sekunden auf das Ende des Suchlaufs, und während des Updates beginnt kein neuer.

## Neu in 3.2.31

- **Neuer Reiter „Schaubild“:** Er zeigt, wer beim letzten Suchlauf da war und worüber die Person gefunden wurde, dazu den Stand der Suche. Suchlauf, Takt, Suchweg und regelmäßige Suche lassen sich dort bedienen; das ist ab Werk gesperrt. Der Probelauf zeigt, was gesendet würde, und darunter stehen die letzten 20 Befehle.
- **Berichtigt – Entfernen eines anderen Plugins:** LoxBerry ruft beim Entfernen eines Plugins auch die Entfernungsskripte der Plugins auf, deren Name gleich beginnt. Dieses Plugin prüft jetzt, ob es selbst gemeint ist, und tut sonst nichts.
- Das Entfernungsskript erkennt das LoxBerry-Verzeichnis nur noch an, wenn darin `config/system/general.json` liegt.
- Eingaben, die nur aus Ziffern bestehen dürfen, werden ohne die PHP-Erweiterung `ctype` geprüft.
- Beschriftungen sind mit ihrem Eingabefeld verbunden: Ein Klick auf den Text setzt den Cursor in das Feld, und ein Vorleseprogramm nennt es.
- Kommt ein Eingabewert als Liste statt als Text, antwortet das Plugin mit „400“ und einer Erklärung statt mit einer PHP-Meldung.
- Reiter *Test*: Ist ein Eintrag der Sprachausgabe ungültig, nennt die Prüfzeile ihn samt Grund. Bisher stand dort nur, dass die Ansage aus ist.

## Neu in 3.2.30

- Gemeinsames Sprachmodul 1.5.1 (Beitrag von Liver64, AWM-Abfuhr PR #4): Ist das Plugin Sonos4Lox auf demselben LoxBerry installiert und sind dort Zonen eingerichtet, wird die Sonos-Zone (Sprachausgabe und weitere Ausgabeziele) aus einer Liste gewählt statt von Hand eingetippt. Ohne Sonos4Lox bleibt das Eingabefeld. Ein gespeicherter Zonenname, den Sonos4Lox nicht mehr kennt, bleibt erhalten und wählbar.
- Interne Verweise in Kommentaren vereinheitlicht; am Verhalten ändert sich nichts.

## Neu in 3.2.28

- **Statusmeldungen an SignalBot (Auftrag des Hausherrn 23.11.2026):** Im Reiter *Einstellungen* steht unter den Sprachansagen der neue Block „Meldungen an SignalBot“, ab Werk aus. Eingeschaltet schickt das Plugin dieselben Anlässe, die es ansagen kann – je Anlass eigener Haken, auch ohne eingerichtete Ansage – als Nachricht über MQTT an das Plugin SignalBot (Thema `haus/meldung/<ordner>`, nie retained; SignalBot ab 0.9.44 mit „Meldungen unter haus/meldung annehmen“ und diesem Ordner unter „Meldungen anderer Plugins annehmen von“). Dieselbe Meldung frühestens wieder nach der eingestellten Sperre (Vorgabe 60 Minuten), „wieder da“ nur nach einer gemeldeten Störung, höchstens 10 Nachrichten je Stunde, darüber eine Sammelzeile; die Nachtruhe stellt SignalBot. Ein Text, der wie ein Zugangsdatum aussieht, geht nicht hinaus. Der Knopf „Testmeldung senden“ prüft den Weg mit Quittung, die Zeile darunter nennt die letzte. Gemeinsames Modul `meldung.php`, Texte im Abschnitt `[SIGNALMELDUNG]`.
- Gemeinsames Sicherungsmodul auf 1.3.0 nachgezogen (Einheitlichkeit, wie in der Welle Lade-Beanstandungen); am Verhalten von „Einstellungen sichern“ und „Einstellungen zurückspielen“ ändert sich nichts.

## Neu in 3.2.27

- Gemeinsames Sprachmodul 1.5.0 (Entscheidung des Hausherrn 22.11.2026): Die Nachtruhe der Ansagen kann an Nicht-Schultagen (Samstag, Sonntag, Feiertage, Ferien) später enden. Neues Feld „Nachtruhe an Nicht-Schultagen bis“ bei „Wann gesprochen wird“, ab Werk leer: Dann gilt die Zeit, die im Plugin Ferien und Feiertage eingestellt ist (MQTT-Thema `haus/ansage/nachtruhe_frei_bis`); ohne sie endet die Nachtruhe wie an Schultagen. Ob heute ein Schultag ist, sagt `haus/kalender/heute/frei` (nur bei `haus/kalender/datum` = heute); ohne diese Aussage zählen nur Samstag und Sonntag. Dringende Ansagen übergehen die Nachtruhe wie bisher. Ohne Vorgabe und ohne eigene Zeit ändert sich nichts.
- Reiter Test: neue Zeile zum Ende der Nachtruhe an Nicht-Schultagen (Quelle der Zeit, Art des heutigen Tages).

## Neu in 3.2.26

- Die Kopfzeile zeigt jetzt die installierte Fassung, einheitlich in allen Plugins.

## Neu in 3.2.25

- **Behoben – Takt lief während des Updates:** Während einer Aktualisierung ruht jetzt der Minutentakt, bevor irgendetwas angelegt wird. Bis 3.2.24 lief er in der Lücke zwischen dem Löschen der alten Fassung und `postinstall.sh` und legte im Datenordner `befehle/`, `haus/` neu an. Ist die Marke eine Stunde oder älter, liegt sie in der Zukunft oder enthält sie keine Unixzeit, gilt sie nicht, damit eine abgebrochene Aktualisierung den Takt nicht dauerhaft stilllegt. Alle Plugins dieser Reihe fragen die Marke mit demselben Block ab. Es wirkt schon beim Update auf diese Fassung, denn der Installer legt die Takte der neuen Fassung vor der Lücke an, und das `preupgrade.sh` der neuen Fassung legt die Marke an. Gemessen in einer Nachstellung des Update-Ablaufs auf dem Arbeitsrechner (WSL); am Gerät nicht gemessen.
- **Geändert – Befehlsbrücke 1.0.3:** Während einer Aktualisierung legen Wächter und Start der Befehlsbrücke nichts mehr an. Bis 1.0.2 entstanden in der Lücke `befehle/`, die Optionsdateien und die Sperrdatei, bevor die Marke den Start abwies. Gemessen in einer Nachstellung auf dem Arbeitsrechner (WSL); am Gerät nicht gemessen.
- **Gemeinsames Sprachmodul 1.4.4:** Das Modul bringt einen gemeinsamen Weg mit, die Einstellungen der Sprachausgabe in der Konfiguration zu prüfen: unbekannte Einträge verwerfen, jeden ungültigen Eintrag einzeln nennen und alles mit denselben Sätzen melden. Dieses Plugin ruft diesen Weg nicht auf; an seinem Verhalten ändert sich dadurch nichts. Gemessen auf dem Arbeitsrechner: Abschrift byte-gleich mit der Stammfassung 1.4.4, Abschnitt [ANSAGE] der Sprachdateien um die drei Sätze dieses Wegs ergänzt und gleich der Textdatei 1.4.4 (317 Schlüssel), Syntax unter PHP 7.4 und 8.4; am Gerät nicht gemessen.

## Neu in 3.2.24

- **Verhalten geändert – Einstellungen sichern und zurückspielen mit dem gemeinsamen Sicherungsmodul 1.2.11:** Die beiden Knöpfe im Reiter *Einstellungen* verhalten sich jetzt wie in den übrigen Plugins dieser Reihe.
  - Zwischen dem Feld für die Sicherungsdatei und dem Knopf *Zurückspielen* steht ein Haken „Ja, die geltenden Einstellungen durch die Sicherung ersetzen“, ab Werk aus. Ohne ihn wird die Datei nicht gelesen und nichts geändert, und die Meldung sagt es. Die Datei darf jetzt bis 256 KB groß sein (bisher 64 KB).
  - Eine Einstellung in der Datei, die diese Fassung nicht kennt, weist die Datei nicht mehr als Ganzes ab. Sie wird verworfen und in der Meldung mit ihrem Namen genannt, nie mit ihrem Wert; die übrigen Einstellungen werden zurückgespielt.
  - Ein leerer Wert in der Datei überschreibt keinen gesetzten; der bisherige bleibt und wird genannt. Für das Merkwort galt das schon bisher.
  - Eine Datei mit einem unzulässigen Wert, mit einer Person ohne Name oder Adressliste oder mit einer falschen Personenzahl ändert weiter gar nichts.
  - Einträge der geltenden `wifi_scanner.cfg`, die diese Fassung nicht kennt, fallen beim Zurückspielen weg und werden mit Namen genannt.
  - Die neue Sicherungsdatei trägt einen Kopf mit Kennzeichen und Fassung (`_plugin`, `_fassung`) und führt den Abschnitt `BASE` und die Personen (`USER`) als eigene Abschnitte. Sicherungen der Fassungen bis 3.2.23 werden weiter angenommen; die Meldung sagt „ältere Sicherung erkannt“.
  - Fehlen in einer Sicherung bis 3.2.14 die fünf Einstellungen aus 3.2.15 (Endpunkt, Befehle über MQTT, eingreifende Befehle, Haus-Abnehmer, Weckpaket), behalten sie jetzt ihren geltenden Wert, wie in allen Plugins dieser Reihe. Bisher bekamen sie einen Übergangswert (Endpunkt an, wenn ein Merkwort da war).
  - Nach dem Zurückspielen sagt die Meldung, was mit dem Zeitplan geschah.
- **Eine Zweitschrift statt zwei:** Die Oberfläche schreibt die Zweitschrift jetzt unter `<ordner>.backup.wifi_scanner.cfg`, demselben Namen, den das Update anlegt und nach einem Verlust zurückspielt. Bisher schrieb sie daneben eine zweite unter `<ordner>.wifi_scanner.backup`. Das Update übernimmt diese, wenn sie jünger ist, und entfernt den alten Namen danach; ebenso das nächste Speichern.
- **Knopf „Dokumentation“:** `plugin.cfg` nennt jetzt `WEBSITE=` mit diesem Repository.
- `check.pl` liest `wifi_scanner.cfg` unverändert; ihr Format hat sich nicht geändert.
- Gemessen mit dem Prüfstand auf dem Arbeitsrechner unter PHP 7.4 und 8.4, der über einen Webserver die echten Knöpfe drückt; Sicherungen aller 24 Fassungen 3.2.0 bis 3.2.23 werden angenommen. Am Gerät nicht gemessen.
- **Sicherungsmodul 1.2.11:** Wandelt ein Plugin beim Zurückspielen eine Sicherung aus einer Textdatei um, sagt die Meldung das jetzt mit einem gemeinsamen Satz, und Mängel darin werden in allen Plugins mit denselben Bezeichnungen genannt. Dieses Plugin wandelt keine Textdateien um; an seinem Verhalten ändert sich dadurch nichts. Gemessen mit dem Prüfstand auf dem Arbeitsrechner unter PHP 7.4 und 8.4. Am Gerät nicht gemessen.

## Neu in 3.2.23

- **Endpunkt:** Ein Aufruf mit einem Parameter `aktion`, der länger als 32 Zeichen oder als Feld (`aktion[]=`) übergeben ist, wird jetzt mit HTTP 400 `ERR=AKTION` abgewiesen, wie jede unbekannte Aktion; ohne gültiges Merkwort weiter mit 403 `ERR=TOKEN`. Bis 3.2.22 behandelte der Endpunkt einen solchen Aufruf wie eine Abfrage und antwortete mit HTTP 200 und der Antwortzeile, als wäre nichts geschehen. Ausgelöst wurde dabei nichts.
- **Konfiguration:** Die zweite Kopfzeile von `wifi_scanner.cfg` trägt nicht mehr Datum und Uhrzeit des Speicherns, sondern den festen Text `; WiFi Scanner NG`. Bisher war jedes Speichern eine inhaltliche Änderung der Datei, auch wenn kein Wert geändert war. Wann die Datei geschrieben wurde, steht in ihrem Änderungsdatum. Gelesen wird die Zeile von niemandem; am Verhalten ändert sich nichts.
- Gemessen ist das mit einem Prüfstand unter PHP 7.4, 8.4 und 8.5 auf dem Arbeitsrechner, nicht am Gerät.

## Neu in 3.2.22

- **Ansage-Brücke des Dienstes:** `bin/ws_ansage.php` nimmt eine LoxBerry-Wurzel nur noch an, wenn `config/plugins`, `data/plugins` und `config/system/general.json` vorhanden sind; sonst antwortet es mit `KENNUNG=WURZEL` und Rückgabewert 1.
- **Gemeinsames Sprachmodul 1.4.3:** Als LoxBerry-Wurzel aus `LBHOMEDIR` gilt für die Sprachausgabe nur noch ein Ordner mit `config/plugins`, `data/plugins` und `config/system/general.json`; bis 1.4.2 genügte `config/system`, und ein Prüfstand oder Rest mit diesem Ordner wurde wie ein LoxBerry gelesen. Auf einem LoxBerry ändert sich nichts.

## Neu in 3.2.21

- Gemeinsames Sprachmodul 1.4.2: Wird eine Ansage bewusst nicht gesprochen (gerade eben schon gesagt, gesperrt oder Ruhezeit), steht das im Protokoll jetzt so – und nicht mehr als Fehler.

## Neu in 3.2.20

- **Update:** Scheitert die Sicherung oder die Marke, bricht das Update ab und die bisherige Fassung bleibt.
- **Sprechtoken:** Ein von Hand eingetragenes Alexa- oder Google-Token wird nicht mehr vom Token des Nachbar-Plugins überschrieben.
- **Handy mit neuer IP:** Das Plugin legt keine festen ARP-Einträge mehr an und räumt alte weg. Bisher hielten sie bis zum Neustart die alte IP fest: falsche An- oder Abwesenheit, und ein anderes Gerät auf dieser IP war vom LoxBerry aus nicht erreichbar.
- **Werkzeug fehlt:** Fehlt `arping` oder `arp-scan` oder verweigert sudo, gilt das nicht mehr als „alle abwesend“: Betroffene Personen stehen über MQTT auf -1, `status/ok` auf 0, mit dem Grund.
- **Formular:** Ein beanstandeter Tafel- oder HomePod-Name bleibt zur Korrektur im Feld stehen.

## Neu in 3.2.19

- Vor einem Download wird jeder offene Ausgabepuffer geleert: PHP-Warnungen oder Reste landen nicht mehr in der heruntergeladenen Vorlage oder Sicherung.

## Neu in 3.2.18

- Die Oberfläche zeigt PHP-Fehler nicht mehr im Browser an: Sie verrieten Serverpfade und hätten heruntergeladene Dateien beschädigt.

## Neu in 3.2.17

**Ab dieser Fassung sind die Sprachansagen ab Werk an, auch nach einem Update, wenn Sie die Ausgabeart nie gespeichert haben.** Eine gespeicherte Einstellung bleibt, wie sie ist, auch „aus“. **Ausschalten:** Reiter *Einstellungen*, Abschnitt *Sprachansagen*, Ausgabeart **„aus“** wählen und speichern; das bleibt auch nach jedem weiteren Update aus.

* **Was angesagt wird:** nur der Ausfall des Scanners (regelmäßiger Suchlauf seit 15 Minuten gestört, ab der zweiten gescheiterten Suche), und wieder da (nur nach einer angesagten Störung); nachts schweigt das. Ankunft und Anwesenheit werden nicht angesagt.
* **Wohin:** ab Werk zugleich Loxone Music Server (braucht seine Adresse), Google-Lautsprecher über Chromecast4lox (braucht dort ein Standardgerät oder hier den Namen) und Amazon Echo über Alexa-NG. Ein Ziel, das nicht bereitsteht, wird ohne Fehler übergangen; der Abschnitt *Sprachansagen* sagt, was ihm fehlt. Das Sprechtoken der beiden Plugins müssen Sie nicht abschreiben: Es wird übernommen, in der Konfiguration gespeichert und nachgezogen; ein von Hand eingetragenes bleibt.
* **Wann nicht:** Nachtruhe 22 bis 7 Uhr (einstellbar, wird nicht nachgeholt; Dringendes spricht trotzdem), dieselbe Ansage höchstens einmal in 30 Minuten (einstellbar) und solange Loxone das retained MQTT-Thema `haus/ansage/ruhe` auf 1 setzt (das gilt auch für Dringendes). Die Testansage spricht immer. Ausgabeart, Ziele und Regeln reisen in der Sicherung mit, das Sprechtoken nie.
* **Der Dienst wartet nicht auf Lautsprecher:** Gesprochen wird in einem eigenen Vorgang.


## Neu in 3.2.16

Pflegefassung der Nachtwelle (29.10.2026), ohne neue Funktion und ohne Änderung an Werten, Themen
und Befehlen:

* **Befehlsbrücke 1.0.2** (gemeinsame Stammfassung, bisher 1.0.0): `stop` legt als root nichts mehr an,
  `befehle_start.log` wird gekappt, eine leere Uhr startet den Dienst nicht, der Befehlsordner ist nur für
  das Plugin lesbar (0700). Die Vorlage der MQTT-Befehle baut das Plugin selbst; sie hatte schon
  Windows-Zeilenenden (CRLF). Ein Neuimport ist nicht nötig.
* **Reiter Test, neue Zeile „Gateway V2: sind alle Datenpunkte der Hakenliste angehakt?“** Unter MQTT-Gateway V2
  liest das Plugin `config/system/subscriptions.json` und nennt jeden Datenpunkt der Hakenliste, der dort nicht
  angehakt ist, und jeden, bei dem „Noncached“ nicht stimmt (`wifi_ng/status/ok` braucht es, die übrigen nicht).
  Unter Gateway V1 und beim Weg UDP heißt die Zeile „trifft nicht zu“.
* **Neues Plugin-Symbol** nach dem Hausstandard (größeres Motiv, gleiche Form wie die übrigen Plugins).

## Neu in 3.2.15

Werte über das MQTT-Gateway in einfache Virtuelle Eingänge, Befehle über die gemeinsame Befehlsbrücke statt des
eigenen Listeners, der HTTP-Endpunkt nur noch auf Wunsch und mit Merkwort – dazu Korrekturen aus einer Prüfung.

* **Befehlsbrücke statt MQTT-Listener:** Befehle aus Loxone gehen als `publish wifi_ng/befehl/<name> <wert>` an den
  UDP-Eingang des MQTT-Gateways und von dort an die Befehlsbrücke: `scan jetzt|beides|fritzbox|ping`,
  `modus beides|fritzbox|ping`, `takt 1|3|5|10|15|30|60`, `suche 0|1`. Haken „Befehle über MQTT annehmen“ im Reiter
  MQTT, ab Werk aus; „Suche an/aus“ braucht zusätzlich „Eingreifende Befehle über MQTT annehmen“. Antwort in
  `wifi_ng/befehl/<name>/quittung`, nie retained. Die Themen `wifi_ng/cmd/…` gelten nicht mehr; `bin/mqtt_listener.pl`
  und `daemon/daemon` sind entfallen, ein laufender Listener der Vorfassung wird beim Update beendet, seine
  Sperrdateien und sein Protokoll werden entfernt, ein zurückbehaltenes `wifi_ng/status/listener` geleert. Neue
  Abhängigkeit: `mosquitto-clients`. Wächter jede Minute (`cron.01min`).
* **Werte:** `status/mode`, `/interval` und `/enabled` sendet jetzt der Suchlauf (retained) und das Plugin nach jeder
  Änderung. Eine Person ohne Aussage (Suche gestört) bekommt **-1** retained statt ihres alten Werts (`status/ok`
  steht dann auf 0); über UDP bleibt es bei „keine Zeile“. Reiter *Einbindung in Loxone*: Namenstabelle mit
  Kopierknopf und den Haken für Gateway-Fassung 2 (6 Haken, `status/ok` Noncached), Befehlstabelle, Knopf *Vorlage
  MQTT-Befehle*. Die Vorlage „WifiScanner Anwesenheit“ (Virtueller HTTP-Eingang an `http://localhost`) entfällt.
* **Neue Anlagen senden über MQTT** (ab Werk bisher UDP); ein Update behält den Weg der Anlage.
* **HTTP-Endpunkt nur mit Haken:** „HTTP-Endpunkt für Loxone annehmen“ (Reiter Einbindung, *Bestehende Anlagen*), neu ab
  Werk aus, beim Update an, wenn schon ein Merkwort da war. **Auch die Abfrage braucht jetzt das Merkwort**
  (`?token=…`) – ein Loxone-Eingang, der die Zeile ohne Merkwort holt, bekommt 403. `aktion=listener` antwortet 409
  `ERR=ENTFALLEN`; das Feld `LISTENER` meldet jetzt „Befehlsbrücke bereit“.
* **Schnellprüfung bei Bluetooth-Weggang** (ab Werk aus): WiFi-Scanner-NG hört auf `haus/anwesenheit/<person>`
  (BLE-Scanner NG) und sucht einmal sofort, wenn eine Person von 1 auf 0 geht – höchstens einmal je Minute, nur bei
  eingeschalteter regelmäßiger Suche, mit Schutz gegen Rückkopplung; schweigt die Quelle, sagt es der Reiter Test.
* **Weckpaket** (ab Werk aus): vor jeder aktiven Suche eine DNS-SD-Anfrage an Port 5353 einer bekannten IPv4-Adresse.
  Ob es Telefonen im Ruhezustand hilft, ist nicht gemessen.
* **Reiter Test:** neue Zeilen für Sprachdateien (Schlüssel und Platzhalter), Befehlsbrücke, Reste des Listeners,
  Modusregel, Namenstabelle, Endpunkt, Vorlage MQTT-Befehle, Werte, die die Suche verändert läse, und die
  Schnellprüfung.
* **Korrekturen:** Fritz!Box mit nur einem Untergerät oder Hosts-Dienst im zweiten Untergerät (TR-064) wird gefunden;
  ohne eingetragenen Miniserver bricht der Lauf nur noch bei UDP ab; IPv6-Adressen über `ping -6`; „Gefundener
  Broker“ aus `general.json` (LoxBerry 3/4); Selbstheilung der Konfiguration unteilbar mit 0600; sichtbares `?>` im
  Reiter Einbindung entfernt; Anführungszeichen in Adressen werden beanstandet statt still entfernt; Backslash und
  Leerzeichen am Komma im Fritz!Box-Zugang werden beanstandet; Personen „status“/„befehl“ werden beanstandet; Reiter
  Logdateien über LoxBerry; Hilfeverweis auf die Plugin-Seite; Diagnose mit `perl -I libs/perllib` und derselben
  Werkzeugsuche wie der Reiter Test; Hakenskripte prüfen die LoxBerry-Wurzel, die Deinstallation leert als
  `loxberry` mit hartem Zeitlimit; Protokolle werden beim Update nicht mehr gesichert und zurückkopiert.
* **Wer die Musterseite schon gebaut hat:** die Eingänge als einfache Virtuelle Eingänge (Namen gleich), eine Formel
  „Beispiel da (WLAN)“ vor „Jemand zu Hause“, En der Analogwertvalidierung an `wifi_ng_status_enabled`, die vier
  Befehle an den Ausgang „LoxBerry MQTT-Gateway“ – Einzelheiten in der Baustein-Liste.

## Neu in 3.2.14

Vollausstattung aus dem [LoxBerry-Plugins Musterprojekt](https://github.com/timanders22/LoxBerry-Plugins-Musterprojekt) mit einem Bild und
Schritt-für-Schritt-Anleitung; neue Vorlage für die Steuerung aus Loxone.

* **Reiter Einbindung in Loxone:** Baustein-Liste mit 25 statt 14 Zeilen (bei einer Person). Neu sind
  die Eingänge Suchweg, Takt, regelmäßige Suche und Laufzähler, ein Lebenszeichen über den Laufzähler
  (Analogwertvalidierung „WLAN-Suche steht“ – meldet, wenn LoxBerry, Zeitplan oder MQTT-Gateway stehen;
  bisher blieb `status/ok` dann auf 1), die Störmeldung erst nach 5 Minuten (ODER und
  Einschaltverzögerung), zwei Status-Bausteine („WLAN-Suche“, „Wer ist zu Hause“) und drei Tasten mit
  vier Befehlen. Darüber ein Kasten „So übernehmen Sie diese Seite“, darunter Hinweise und das neue Bild
  der Seite „WiFi-Scanner-NG“. Die Eingänge `wifi_ng_status_ts` und `_listener` behalten ihre Nummer,
  stehen aber nicht mehr in der Liste (die Seite braucht sie nicht).
* **Neue Vorlage „WiFi-Scanner-NG Steuerung“:** Knopf „Vorlage der Steuerbefehle erzeugen“ im Reiter
  Einbindung in Loxone, Datei `VQ_wifiscanner_steuern.xml` für einen Virtuellen Ausgang mit vier Befehlen
  an den eigenen Endpunkt (mit Merkwort): `WIFI_SUCHE_JETZT` (Sofort-Suche), `WIFI_SUCHE_EIN` und
  `WIFI_SUCHE_AUS` (regelmäßige Suche), `WIFI_TAKT_SCHNELL` (Ein: Takt 1 Minute, Aus: der beim Erzeugen
  eingestellte Takt, bei 1 Minute 3). Die Befehle kannte der Endpunkt schon; neu ist die fertige
  Importdatei. Befehlstitel fest deutsch, nur die Kommentare übersetzt. Die Prüfzeile im Reiter Test
  („Sind die erzeugten Loxone-Vorlagen wohlgeformt?“) prüft beide Dateien.
* **Wer die Seite schon gebaut hat:** die Leitung von „WLAN-Suche gestört“ zur Benachrichtigung entfernen –
  die Benachrichtigung hängt jetzt an „WLAN-Störung bestätigt“; an der Analogwertvalidierung den Haken bei
  „En“ entfernen. Die Eingangsvorlage nicht neu importieren: die neuen Eingänge stehen schon darin.
* **Textberichtigung #14:** Die Benachrichtigung „WLAN-Anwesenheit gestört“ ist keine Option mehr, sondern
  Teil der Seite; ihr Text sagt jetzt, was folgt und wo man nachsieht: „WLAN-Anwesenheit misst nicht – ‚Alle
  weg‘ schaltet nicht mehr; in der App den Status ‚WLAN-Suche‘ lesen“.
* Kein Such- oder Sendeverhalten geändert. Gerendert unter PHP 7.4, 8.4 und 8.5, nicht am Gerät und nicht
  in Loxone Config angesehen.

## Neu in 3.2.13

Reiter „Einbindung in Loxone“ zeigt ein Bild der Bausteine aus dem gemeinsamen Musterprojekt und
verlinkt die Projektdatei.

* Unter der Baustein-Liste steht das Bild der Seite „WiFi-Scanner-NG“ aus dem
  [LoxBerry-Plugins Musterprojekt](https://github.com/timanders22/LoxBerry-Plugins-Musterprojekt); das Bild liegt im Plugin,
  nachgeladen wird nichts. Config kürzt lange Bausteinnamen, die vollen Namen stehen in der Tabelle.
  Das Musterprojekt zeigt eine Person („Beispiel“); die Liste im Reiter rechnet mit den angelegten
  Personen.
* Gerendert unter PHP 7.4, 8.4 und 8.5, nicht am Gerät angesehen.

## Neu in 3.2.12

Baustein-Liste in der Schreibweise des Leitungswerkzeugs.

* **Baustein-Liste (Reiter Einbindung in Loxone):** Die Spalte „Eingänge verbinden mit“ nennt die
  Quellen in fester Form: `Ausgang von Jemand zu Hause (#9)` statt „Eingang = #9 (Jemand zu Hause)“,
  `I1 = Ausgang von Niemand zu Hause (#11), I2 = Ausgang von WLAN-Suche misst (#10)` am UND.
  Gleiche Bausteine, gleiche Verbindungen.
* Gerendert unter PHP 7.4, 8.4 und 8.5, nicht am Gerät angesehen.

## Neu in 3.2.11

Kopf wie alle Hausplugins: Statusübersicht über den Reitern, Zusammenfassung oben im ersten Reiter.

* **Statusübersicht über den Reitern** als Tabelle: periodischer Scan, Zeitplan, MQTT-Listener (mit PID),
  Weg zu Loxone, Zahl der Personen. Dieselben Werte standen bisher als eine Zeile in einem blauen
  Hinweiskasten; die Warnungen darunter bleiben.
* **Zusammenfassung** des Plugins in einem grünen Kasten oben im Reiter Einstellungen.
* Nur Oberfläche; gerendert unter PHP 7.4, 8.4 und 8.5, nicht am Gerät angesehen.

## Umstieg auf 3.0.0 — bitte vor dem Update lesen

> **Diese Fassung heißt anders und wird deshalb nicht als Update angeboten.**

Ordner und MQTT-Thema hießen bisher `wifiscanner` — genauso wie im
Originalplugin. Wer beide installiert hatte, bekam die Anwesenheit zweier
Installationen unter denselben Themen gemeldet. Ab 3.0.0 heißt beides
`wifi_ng`.

Zwei Folgen:

1. **LoxBerry sieht ein anderes Plugin.** Die Kennung entsteht aus Autorname,
   E-Mail und Plugin-Name; mit dem neuen Namen ist das für LoxBerry ein
   neues Plugin. Eine vorhandene Installation bekommt dieses Update **nicht**
   angeboten — es ist einmal von Hand zu installieren. Ein Blick in die alte
   Oberfläche vor der Deinstallation lohnt sich, um die Personen- und
   Geräteliste abzuschreiben.
2. **Die MQTT-Themen wandern.** Aus

       wifiscanner/<Person>          wird    wifi_ng/<Person>
       wifiscanner/status/...        wird    wifi_ng/status/...
       wifiscanner/cmd/...           wird    wifi_ng/cmd/...

   Jeder virtuelle Eingang und jeder Ausgang im Miniserver, der auf diese
   Themen hört oder sendet, muss nachgezogen werden. Im MQTT Gateway ist das
   Abonnement `wifi_ng/#` einzutragen; das alte `wifiscanner/#` kann weg.

Das Repository heißt jetzt `LoxBerry-Plugin-WiFi-Scanner-NG`.

> **Hinweis zu dieser Datei.** Beim Bearbeiten der Fassung 2.5.2 habe ich
> diese README versehentlich überschrieben — ein Skript hat die Datei zum
> Schreiben geöffnet, bevor der Text feststand, und sie damit geleert. Eine
> Sicherung gab es nicht. Der vorliegende Text ist aus dem Quelltext, den
> Sprachdateien und der Konfigurationsvorlage neu geschrieben; er beschreibt
> den Stand von 2.5.2 vollständig. **Nicht wiederherstellbar waren die
> Änderungsnotizen zu den Fassungen 2.4 und 2.5** — sie standen nur hier.

## Wie gesucht wird

Zwei Wege, die sich ergänzen:

* **Fritz!Box fragen.** Der Router weiß ohnehin, wer angemeldet ist. Schnell
  und völlig lautlos — es geht kein einziges Paket an die Geräte.
* **Anpingen.** Nötig ohne Fritz!Box. Weckt Geräte unter Umständen aus dem
  Ruhezustand.

Beide zusammen sind der schonendste Weg: erst den Router fragen, und nur wer
dort fehlt, wird angepingt.

Zum Anpingen benutzt das Plugin `arping`, `arp` und `arp-scan` — für die
ersten beiden braucht es `sudo`, die Regeln dafür liefert das Plugin mit.
Seit 2.5.2 werden die Programme der Reihe nach in `/usr/sbin`, `/sbin`,
`/usr/bin` und `/bin` gesucht. Die `sudoers`-Regel nennt nur `/usr/sbin`;
liegt ein Programm anderswo, weist `sudo` den Aufruf ab. Wo die Programme
liegen und ob die Regel passt, zeigt der Reiter *Test*. (Einen Verweis in
`/usr/sbin` legt das Plugin nicht mehr an: `postinstall.sh` läuft als
`loxberry` und konnte das nie.)

## Personen und Geräte

Je Person eine Zeile. Dazu gehören die **MAC-Adressen** (Form
`aa:bb:cc:dd:ee:ff`) und/oder **feste IP-Adressen** der Geräte dieser Person,
getrennt durch Semikolon, Komma oder Leerzeichen. Sobald eines der Geräte
erreichbar ist, gilt die Person als anwesend.

Der Name wird zum MQTT-Thema — Umlaute werden ersetzt (`ä` → `ae`),
Leerzeichen und andere Zeichen werden zu `_`. Eine Zeile ohne Namen, ohne
Adresse oder mit einer ungültigen Adresse (auch einer MAC-Adresse mit
Bindestrichen) wird beim Speichern beanstandet; gespeichert wird dann gar
nichts, und die Eingaben stehen markiert wieder im Formular. Ebenso, wenn
aus zwei Namen dasselbe Thema entstünde oder der Name Anführungszeichen trägt.

**Umstieg für Namen mit Umlaut oder ß.** Bisher ging die Anwesenheit einer
Person wie „Jürgen“ unter `wifi_ng/J_rgen` hinaus, während Oberfläche,
Themenliste und Loxone-Vorlage `wifi_ng/Juergen` nannten. Jetzt sendet das
Plugin unter dem Namen, den die Oberfläche zeigt (`wifi_ng/Juergen`). Das
alte Thema bekommt einmal `-` (keine Aussage) und bleibt so stehen. Wer in
Loxone einen Eingang auf das alte Thema gelegt hat, stellt ihn auf den
Namen aus dem Reiter *Einbindung in Loxone* um. Namen ohne Umlaut, ß oder
andere Sonderzeichen sind nicht betroffen.

Eine ausgetragene oder umbenannte Person bekommt beim Speichern und beim
Zurückspielen einer Sicherung einmal `-`
unter ihrem bisherigen Thema, damit ihr letzter Wert nicht stehen bleibt.

## Weg zum Miniserver

**MQTT** ist der Regelweg. Die Themen sind benannt und kommen *retained* an —
nach einem Neustart des Miniservers steht der letzte Stand sofort wieder da:

```
wifi_ng/<Person>        1 = anwesend, 0 = abwesend, -1 = keine Aussage, - = ausgetragen
```

Fällt die Suche aus — Fritz!Box nicht erreichbar oder antwortet unbrauchbar,
Anmeldung abgewiesen, beide Wege ausgeschaltet —, bekommen die Personen
ohne Messung seit 3.2.15 `-1` (keine Aussage, retained), und
`wifi_ng/status/ok` steht mit dem Grund auf 0. In Loxone gilt die
Anwesenheit deshalb nur zusammen mit `ok`. Ein ausgefallener Lauf ist kein
„alle weg“.

**UDP** gibt es zusätzlich, für Aufbauten ohne MQTT-Gateway. Gesendet wird
`<Name>:<0|1>` an den in den Einstellungen gewählten Port (Vorgabe 7007).
Über UDP geht eine Person ohne Messung gar nicht hinaus. Der Wechsel auf UDP
leert die zurückbehaltenen Themen unter `wifi_ng/`. Seit 3.2.15 steht eine
neue Anlage ab Werk auf MQTT.

Der Reiter *Einbindung in Loxone* führt eine **Baustein-Liste** zum Nachbauen, mit einem
Kasten „So übernehmen Sie diese Seite“: einfache Virtuelle Eingänge nach der Namenstabelle, je
Person eine Formel (-1 zählt nicht als „da“), eine ODER-Kette über die Formeln (je ODER höchstens
zwei Eingänge), eine Ausschaltverzögerung, „Alle weg (gemessen)“
nur bei `status/ok` = 1, ein Lebenszeichen über den Laufzähler (Analogwertvalidierung), eine
Meldung erst nach 5 Minuten Störung, zwei Status-Bausteine und drei Tasten mit vier Befehlen an
die Befehlsbrücke.

Die Bausteine dieser Liste stehen fertig verbunden auf der Seite „WiFi-Scanner-NG“ im
[LoxBerry-Plugins Musterprojekt](https://github.com/timanders22/LoxBerry-Plugins-Musterprojekt), einer gemeinsamen
Projektdatei mit allen Plugin-Seiten und Vorlagen.

## Steuerung per MQTT aus Loxone

Seit 3.2.15 nimmt die gemeinsame **Befehlsbrücke** die Befehle an (der eigene Listener auf `wifi_ng/cmd/#` ist
entfallen). Loxone sendet über einen Virtuellen Ausgang an den UDP-Eingang des MQTT-Gateways
`publish wifi_ng/befehl/<name> <wert>` (nie retained); die Brücke quittiert unter `wifi_ng/befehl/<name>/quittung`.

| Thema | Nutzlast | Wirkung | Haken |
|---|---|---|---|
| `wifi_ng/befehl/scan` | `jetzt`, `beides`, `fritzbox`, `ping` | Sofort einen Suchlauf starten | Befehle über MQTT annehmen |
| `wifi_ng/befehl/modus` | `beides`, `fritzbox`, `ping` | Suchweg umstellen (wird gespeichert) | dto. |
| `wifi_ng/befehl/takt` | `1,3,5,10,15,30,60` | Takt in Minuten (keine Sperre) | dto. |
| `wifi_ng/befehl/suche` | `0` / `1` | Regelmäßiges Suchen an oder aus | dazu „Eingreifende Befehle über MQTT annehmen“ |

Beide Haken stehen im Reiter *MQTT* und sind ab Werk aus – jeder im Heimnetz kann über den UDP-Eingang des
Gateways Befehle senden. Der Knopf *Vorlage MQTT-Befehle* im Reiter *Einbindung in Loxone* liefert die Befehle als
Virtuellen Ausgang. Der Stand kommt retained über `wifi_ng/status/mode`, `/interval`, `/enabled` (vom Suchlauf und
nach jeder Änderung); `mode` ist `-1`, wenn beide Suchwege aus sind.

Bestehende Anlagen ohne MQTT steuern über den eigenen Endpunkt – seit 3.2.15 nur mit dem Haken „HTTP-Endpunkt für
Loxone annehmen“ und mit Merkwort auch für die Abfrage; die *Steuervorlage (HTTP)* steht im zugeklappten Abschnitt
*Bestehende Anlagen*. Nach „Neues Merkwort erzeugen“ die Vorlage neu erzeugen.

## Zeitplan

Kurze Abstände erkennen schneller, erzeugen aber mehr Netzverkehr. Drei bis
fünf Minuten sind ein guter Mittelweg. Ist das regelmäßige Suchen aus, scannt
das Plugin nur noch auf Befehl — aus Loxone über die Befehlsbrücke oder den Endpunkt,
oder von Hand im Reiter *Test*; ein Lauf aus dem Zeitplan sucht dann nicht.
`OK` am Endpunkt geht auf 0, sobald der letzte Lauf älter ist als das
Dreifache des Takts.

## Konfiguration

`config/plugins/<ordner>/wifi_scanner.cfg`, Abschnitt `[BASE]`:

| Schlüssel | Bedeutung |
|---|---|
| `FRITZBOX_ENABLE` | Router fragen (0/1) |
| `FRITZBOX`, `FRITZBOX_PORT` | Adresse und Port der Fritz!Box |
| `ACTIVE_SCAN` | Anpingen (0/1) |
| `USE_CACHE` | Zuerst die ARP-Tabelle des LoxBerry lesen. Spart Suchläufe; seit 3.2.20 legt das Plugin dort keine festen Einträge mehr an |
| `CRON` | Takt in Minuten |
| `ENABLED` | Regelmäßiges Suchen (0/1) |
| `UDP_ENABLE`, `PORT` | UDP-Versand und Zielport |
| `USERS` | Anzahl der Personen; je Person ein Abschnitt `[USERn]` |

Beim Speichern legt das Plugin eine Kopie neben dem Konfigordner ab
(`config/plugins/<ordner>.backup.wifi_scanner.cfg`). Fehlt die Konfiguration
oder ist sie leer oder beschädigt, holt das Öffnen der Seite sie daraus zurück;
eine beschädigte Datei bleibt als `.kaputt` daneben liegen. Die Kopie dient
auch der Rettung bei einer **Aktualisierung**.
Eine **Neuinstallation** übernimmt sie nicht: liegt sie — oder eine andere
Zweitschrift — noch von einer früheren Installation da, legt `preinstall.sh`
sie nach `<name>.alt` und meldet das mit einer Warnung; die Deinstallation
räumt sie ab. Wer Einstellungen über eine Neuinstallation retten will, nimmt
„Einstellungen sichern“ und „Zurückspielen“.

Die Deinstallation leert außerdem die zurückbehaltenen Themen unter
`wifi_ng/` beim Broker und entfernt den Zeitplan-Verweis `wifi_scanner`.

**Grenze: eine zweite Installation.** Installiert man das Plugin ein zweites
Mal (LoxBerry nennt den Ordner dann `wifi_ng01`), bekommt die zweite eigene
Einstellungen, aber dieselben MQTT-Themen: beide senden unter `wifi_ng/`,
beide hören auf `wifi_ng/cmd/#`, und die Deinstallation der einen leert die
zurückbehaltenen Themen beider. Zwei Installationen nebeneinander sind
deshalb nicht vorgesehen.

## Version 3.2.10

Baustein-Liste und Listener nur bei MQTT (Verbesserungsliste WiFi-c1, X-8).
Gemessen mit Attrappen für Fritz!Box, Perl-Module, Broker und Gateway unter PHP 7.4, 8.3 und 8.5; nicht am Gerät, nicht an einer echten Fritz!Box.

* **Baustein-Liste:** Der Reiter „Einbindung in Loxone“ zeigt jetzt, welche Bausteine man in Loxone Config anlegt und wie man sie verbindet. Dazu gehören die Eingänge der Vorlage `VI_wifiscanner.xml`, eine ODER-Kette für „jemand zu Hause“, eine Ausschaltverzögerung, „Alle weg (gemessen)“ nur bei `status_ok` = 1 und eine Störmeldung. Jeder UND/ODER-Baustein bekommt höchstens zwei Eingänge.
* **Listener nur bei MQTT:** Ist UDP als Weg gewählt, startet der MQTT-Listener nicht mehr. Bisher lief er auch dann mit. Ein Wechsel von MQTT zu UDP hält ihn an, ein Wechsel zurück startet ihn.

## Version 3.2.9

Durchgang mit vier Prüfern (Befunde: `Pruefung-Durchgang-2026-09-29/WiFi-Scanner_BEFUNDE_UND_VERBESSERUNGEN.md`, Entscheidungen 1, 4, 5, 8, 16, 19, 26).
Gemessen mit Attrappen für Fritz!Box, Perl-Module, sudo, Broker und Gateway unter PHP 7.4, 8.3 und 8.5 sowie im Installer-Prüfstand; nicht am Gerät, nicht an einer echten Fritz!Box.

* **Ausfall ist nicht „abwesend“:**
  * Ist die Fritz!Box gestört (nicht erreichbar, 401, HTTP 500, SOAP-Fehler, HTML statt XML), geht keine Person mehr auf 0. Bisher meldete das Plugin dann alle als abwesend, teils sogar mit `ok=1`.
  * Das Abbild behält den letzten Stand, und `ok=0` nennt den wahren Grund.
* **Umlaute im Namen:** Gesendet wird jetzt das Thema, das Oberfläche und Vorlage nennen, also `wifi_ng/Juergen` statt `wifi_ng/J_rgen`. Das alte Thema bekommt einmal `-`. **In Loxone:** Eingänge von Personen mit Umlaut auf den neuen Namen umstellen.
* **Takt:** Bisher setzte jedes unveränderte Speichern im Browser den Takt still auf 1 Minute. Bitte nach dem Update den Takt im Reiter Einstellungen prüfen.
* **Personen und MQTT:**
  * Eine ausgetragene oder umbenannte Person bekommt einmal `-`, auch beim Zurückspielen einer Sicherung.
  * Retained Befehle werden beim Start des Listeners nicht mehr ausgeführt.
  * Nach einem Broker-Abriss abonniert der Listener neu, und es läuft nur ein Listener.
* **Endpunkt und Befehle:**
  * `OK=0` ab dem Dreifachen des Takts; `ZAEHLER` stimmt.
  * Gleicher Modus oder Takt binnen 60 s ergibt `UNVERAENDERT=1`.
  * `status/mode` meldet `-1`, wenn keine Suche eingeschaltet ist.
* **Speichern:**
  * PRG; bei einer Beanstandung wird nichts gespeichert, die Eingaben kommen markiert zurück.
  * Eine MAC mit Bindestrichen wird abgewiesen, ebenso Anführungszeichen in Namen und im Fritz!Box-Kennwort.
  * Doppelte oder leere Themennamen werden beanstandet.
  * `?config` zeigt beim Kennwort nur „gesetzt (n Zeichen)“.
* **Installer:**
  * Eine Neuinstallation spielt keine Reste ein (`.alt` und Warnung).
  * Ein Update auf voller Karte kürzt die Konfiguration nicht mehr auf 0 Byte.
  * Die Deinstallation räumt die retained Themen und den Zeitplan-Verweis ab.
  * Kein wirkungsloser Verweis in `/usr/sbin` mehr; der Reiter Test zeigt, wo `arping`, `arp` und `arp-scan` liegen.

## Version 3.2.8 — Sicherungen, die einen Abbruch überstehen

Drei Fehlerbehebungen aus einer Bestandsmessung über alle Plugins dieses
Hauses. Alle am 18.09.2026 in einer Ubuntu-WSL nachgestellt, vorher rot und
nachher grün gemessen; jede Korrektur wurde einzeln wieder herausgenommen,
und die Messung wurde dann genau an ihrer Stelle wieder rot. Am Gerät ist
nichts davon nachgemessen.

### Die alte Sicherung fiel, bevor die neue stand

Vor jedem Update sichert `preupgrade.sh` die Einstellungen nach
`data/plugins/<ordner>.upgrade_sicherung`. Bis 3.2.7 löschte es dazu
zuerst die vorhandene Sicherung und kopierte dann neu. Bricht ein Update ab,
nachdem LoxBerry den Konfigordner schon abgeräumt hat, ist diese Sicherung
aber die **einzige** Abschrift der Einstellungen — und ein zweiter
Update-Versuch löschte sie, bevor er feststellte, dass es nichts mehr zu
sichern gab. Gemessen: die Konfiguration war danach fort. Dasselbe, wenn das
Schreiben scheitert (volle Karte), und dasselbe, wenn der erste Versuch erst
nach dem Kopieren der neuen Dateien abbrach: dann stand die mitgelieferte
Vorgabe da und wurde über die echte Sicherung gelegt.

Jetzt entsteht die neue Sicherung daneben, jede Datei wird nachgesehen, und
erst dann wird umbenannt. Eine Sicherung mit echten Einstellungen wird nie
durch eine abgeschnittene Konfiguration oder durch die bloße Vorgabe ersetzt.

Dieselbe Bauart stand an zwei weiteren Stellen und ist dort ebenso behoben:
beim Schreiben der Zweitschriften in `preupgrade.sh`, und in der Oberfläche,
die bei jedem Speichern `config/plugins/<ordner>.wifi_scanner.backup`
mitschreibt — dort war die Zweitschrift nach einem gescheiterten Schreiben
0 Byte groß.

### Die Zweitschrift wurde nach Größe statt nach Inhalt beurteilt

`preupgrade.sh` legte die Zweitschriften `<ordner>.backup.wifi_scanner.cfg`
und `<ordner>.backup.mqtt_subscriptions.cfg` an, sobald die Datei „nicht
leer“ war. Eine abgeschnittene Konfiguration ist nicht leer: sie wurde über
die heile Zweitschrift kopiert, und der Rückweg war fort. Umgekehrt holte
`postinstall.sh` eine abgeschnittene Konfiguration nicht aus der Zweitschrift
zurück, spielte aber eine abgeschnittene Zweitschrift ungeprüft ein.

Jetzt gilt eine Datei nur dann als vollständig, wenn ihre letzte Zeile
vollständig ist, jede Zeile die Form der Datei hat und `USERS` zur Zahl der
Personenabschnitte passt. Eine Zweitschrift mit Merkwort wird nie durch einen
Stand ohne ersetzt. Wird eine unvollständige Konfiguration aus der
Zweitschrift geheilt, bleibt der verdrängte Stand als
`wifi_scanner.cfg.kaputt` (nur für den Besitzer lesbar) daneben liegen.

Nicht erkannt wird ein Schnitt genau an einer Zeilengrenze mitten in
`[BASE]`, wenn danach nichts mehr fehlt, woran es sich zeigen ließe.

### Die LoxBerry-Wurzel wurde geraten

Ohne `LBHOMEDIR` suchen `daemon/daemon` und die Oberfläche das
LoxBerry-Verzeichnis vom eigenen Ablageort aus nach oben, `uninstall` nahm
schlicht drei Ebenen darüber. Auf einem Rechner, auf dem Reste anderer
Prüfläufe liegen, trifft das ein Verzeichnis, das kein LoxBerry ist. Gemessen:
die Oberfläche schrieb dort ihre Konfiguration hinein, `daemon/daemon`
startete den Listener eines fremden Baums, und `uninstall` löschte eine
fremde Datei. Jetzt gilt nur ein Verzeichnis mit
`config/system/general.json` als Wurzel — die hat jeder LoxBerry. Findet
`uninstall` keine, meldet es das und rührt nichts an. Auf einem LoxBerry
ändert sich dadurch nichts: der Installer übergibt die Wurzel ohnehin.

### Aufgeräumt

* `uninstall` entfernt auch die Zwischenstände, die nach einem Abbruch
  mitten im Sichern liegenbleiben können (`….upgrade_sicherung.neu`, `.alt`,
  `….backup.*.neu`, `….wifi_scanner.backup.tmp.*`) — sie tragen dieselben
  Namen und Adressen wie die Sicherung.
* Die Funktion `ws_lib_pfade()` wurde nirgends aufgerufen und ist entfernt.

### Beim Aktualisieren

Nichts zu tun. Einstellungen, Merkwort und Zeitplan bleiben unverändert.
Neu im Installationsprotokoll sind Warnungen, wenn eine Datei unvollständig
ist oder eine vorhandene Sicherung stehen bleibt.

## Version 3.2.7 — die Aktualisierungslücke wird gesperrt

Zwei Fehlerbehebungen, beide am 18.09.2026 in einer Ubuntu-WSL nachgestellt
und gemessen. Am Gerät ist nichts davon nachgemessen.

### Der Befund: ein Seitenaufruf mitten im Update löschte die Zweitschrift

Beim Aktualisieren räumt LoxBerry `config/plugins/<ordner>/`,
`data/plugins/<ordner>/` und beide Webordner ab, kopiert dann die neuen
Dateien und ruft erst danach die Hakenskripte. Zwischen dem Abräumen und
`postupgrade.sh` liegt am Gerät fast eine Minute. In dieser Zeit steht in
`wifi_scanner.cfg` die mitgelieferte Vorgabe — ohne Personen, ohne Merkwort.

Wurde die Oberfläche in dieser Minute geöffnet, tat sie genau das, wofür sie
gebaut ist: sie fand kein Merkwort, erzeugte eines und speicherte. Und
`ws_config_write()` zieht bei jedem Speichern die Zweitschrift
`config/plugins/<ordner>.wifi_scanner.backup` mit. Gemessen wurde der
Übergang von

```
TOKEN=ECHTESMERKWORT…   USERS=2   MACS=<zwei erfundene Adressen>
```

auf

```
TOKEN=5b09b7cf27a433e51ca1c2a9   USERS=0   MACS=
```

— in der Konfiguration **und** in der Zweitschrift. `postinstall.sh` holte
danach nichts mehr zurück: seine Probe vergleicht die Prüfsumme mit der
mitgelieferten Vorgabe, und die stimmte nach dem Schreiben nicht mehr.
`postupgrade.sh` rettete zwar die Konfiguration aus der
`upgrade_sicherung` — die Zweitschrift daneben blieb kaputt. Genau aus ihr
heilt das Plugin später, und nur sie übersteht eine Neuinstallation. Der
Schaden überlebte das Update also.

Im selben Fenster startete `daemon/daemon` bei einem Neustart den
MQTT-Listener mit der Vorgabe-Konfiguration.

### Behoben

* `preupgrade.sh` legt als **Erstes** die Marke
  `data/plugins/<ordner>.upgrade_laeuft` mit der Unixzeit an — neben dem
  Datenordner, weil der Ordner selbst gelöscht wird.
* `daemon/daemon` startet nicht, solange die Marke gilt.
* Die Oberfläche zeigt bei liegender Marke nur einen Hinweis: keine
  Einstellungen, kein neues Merkwort, kein Speichern. Ein abgeschicktes
  Formular wird abgewiesen und das auch gesagt.
* `ws_config_write()` schreibt bei liegender Marke gar nichts — ein
  Wachposten für jeden Aufrufer, auch für künftige.
* Der Endpunkt für den Miniserver beantwortet auslösende Aufrufe in dieser
  Zeit mit HTTP 503 und `ERR=UPGRADE`.
* `postupgrade.sh` — das letzte Hakenskript dieses Plugins — entfernt die
  Marke **nach** dem Start des Listeners; `uninstall` räumt sie weg.
* Die Marke gilt höchstens eine Stunde. Ist sie älter, unlesbar oder kein
  Zeitpunkt, wird sie übergangen: eine abgebrochene Installation darf das
  Plugin nicht dauerhaft stilllegen. Ist die Uhr nicht lesbar, gilt sie —
  ein Schutz fällt geschlossen aus.
* Der Reiter Test sagt, ob eine Marke liegt, wie alt sie ist und wo.

### Der zweite Befund: ein fremder Prozess wurde für den Dienst gehalten

Die Suche nach dem laufenden Listener verglich bis 3.2.6 die ersten beiden
Argumente eines Prozesses mit dem Pfad von `mqtt_listener.pl` — ohne zu
fragen, **wer** die Datei in der Hand hat. Ein Köder `tail <pfad> -f`
(GNU tail vertauscht Option und Dateiname, der Pfad steht damit im ersten
Argument) genügte:

* `daemon/daemon` hielt ihn für den eigenen Dienst und startete den Listener
  **nicht**;
* der Knopf „Listener neu starten“ im Reiter Test **beendete** ihn;
* `postupgrade.sh` und `uninstall` ebenfalls — beide laufen als root.

Seit 3.2.7 prüfen alle fünf Stellen argumentweise: das erste Argument muss
ein perl-Interpreter sein, das zweite zeichengenau der eigene Pfad, und ein
drittes darf es nicht geben. Ein Editor, ein `tail` oder ein zweites
Exemplar des Plugins trifft damit nicht mehr.

Kein Benutzerfilter: in diesem Plugin startet den Listener einmal
`daemon/daemon` als `loxberry` und einmal `postinstall.sh` als der Benutzer
des Installers. Der Eigentümer ist also nicht ein fester Wert; ein Filter
darauf übersähe den eigenen Dienst.

### Zwei Nebenbefunde derselben Messung

* **Es wurde nur ein Listener beendet.** Liefen zwei — die Lage entsteht,
  wenn das Update die PID-Datei mitlöscht und ein zweiter Start dazukommt —,
  hielt „Listener neu starten“ genau einen an. Gemessen: vorher 2, nachher 1.
  Jetzt gehen alle eigenen mit.
* **Dreizehn Fehlerzeilen je Lauf im Installationsprotokoll.** Das
  `2>/dev/null` hing an `tr`, nicht an der Umleitung; ein Prozess, der
  während der Suche endet, erzeugte eine Meldung der Schale. Jetzt wird
  zuerst gefragt, ob die Datei lesbar ist — so, wie `uninstall` es schon tat.

### Beim Aktualisieren

Nichts zu tun. Die Marke entsteht und vergeht innerhalb der Installation.
Einstellungen, Merkwort und Zeitplan bleiben unverändert.

## Version 3.2.4 — das Lebenszeichen geht ohne Retain hinaus

Eine Fehlerbehebung, am Gerät gefunden und am Broker belegt.

### Der Befund

Am 14.09.2026 lag im Broker zurückbehalten:

```
wifi_ng/status/listener 1
```

Der Dienst lief in diesem Moment — aber `ENABLED=0`, es lief also kein
Cron, der den Wert je auf `0` hätte korrigieren können. Wäre der Listener
gestorben, hätte dort für immer `1` gestanden.

Das ist genau die Falschaussage, gegen die das Lebenszeichen in 3.2.0 gebaut
wurde. Retained gesendet wird es selbst zu einer.

Betroffen waren alle vier Themen des Lebenszeichens: `status/ok`,
`status/ts`, `status/zaehler` und `status/listener`.

### Warum es so weit kam

Das Lebenszeichen stammt vom 26.08.2026. Der Hausstandard, der die drei
Arten unterscheidet, wurde am **03.09.2026** festgelegt:

> Zustände retained, Messwerte mit Zeitbezug nicht, das Lebenszeichen nie.

Dazwischen wurde das Plugin zweimal angefasst, ohne dass jemand die
Retain-Entscheidung nachgezogen hätte. Dieselbe Regel nennt den Fall
ausdrücklich — `ultraschall/online 0` aus einem längst beendeten Dienst.

### Behoben

Vier `retain()` in `bin/check.pl` und eines in `bin/mqtt_listener.pl` sind
`publish()` geworden. **Die Zustände bleiben retained**, damit Loxone nach
einem Neustart des Miniservers sofort den Stand hat:

| Thema | Art | Retain |
|---|---|---|
| `wifi_ng/<Person>` | Zustand | ja |
| `wifi_ng/status/mode` | Zustand | ja |
| `wifi_ng/status/interval` | Zustand | ja |
| `wifi_ng/status/enabled` | Zustand | ja |
| `wifi_ng/status/ok` | Lebenszeichen | **nein** |
| `wifi_ng/status/ts` | Lebenszeichen | **nein** |
| `wifi_ng/status/zaehler` | Lebenszeichen | **nein** |
| `wifi_ng/status/listener` | Lebenszeichen | **nein** |

### Zwei Nebenbefunde derselben Messung

**`wifi_ng/status/zaehler` fehlte in der Themenliste.** `check.pl` sendet es
seit 3.2.0, `ws_themen()` kannte es nicht — und damit stand es in keiner
Tabelle, die der Anwender zu sehen bekommt.

**Die Prüfzeile hat es nicht gemerkt.** Sie fragte nur, ob jedes *gelistete*
Thema auch gesendet wird — nicht, ob jedes *gesendete* gelistet ist. Eine
Prüfung dieser Bauart ist grün, solange die Liste zu kurz ist, und je kürzer
die Liste, desto grüner. Sie misst seit 3.2.4 beide Richtungen.

### Neu in der Oberfläche

Die Themen-Tabelle im Reiter *Einbindung in Loxone* hat eine vierte Spalte:
**Retain**. Der Hausstandard verlangt sie — wer ein Thema anlegt, schreibt
in die Namenstabelle, ob es zurückbehalten wird. Die Angabe führte
`ws_themen()` schon vorher mit, gezeigt wurde sie nie. Dieselbe Angabe steht
jetzt auch in der Themenliste der Testseite, denn im MQTT Finder sieht man
einem Thema nicht an, ob es retained ist.

Dazu eine neue Prüfzeile im Reiter *Test*: **„Geht das Lebenszeichen ohne
Retain hinaus?"** Sie misst am Sendecode, nicht an der Absicht, und ist in
beide Richtungen geeicht — mit zurückgebautem `publish()` meldet sie „nein"
und nennt die betroffenen Themen.

### Beim Aktualisieren

Ein zurückbehaltenes Thema verschwindet nicht von selbst. Wer von einer
älteren Fassung kommt, räumt es einmal weg:

```
mosquitto_pub -h <broker> -u <benutzer> -P <kennwort> -t 'wifi_ng/status/listener' -r -n
```

Dasselbe für `wifi_ng/status/ok`, `/ts` und `/zaehler`, falls sie im Broker
stehen. Eine leere Nutzlast mit `-r` löscht das Thema. Auf dem Gerät des
Herausgebers am 14.09.2026 erledigt: von vier zurückbehaltenen Themen unter
`wifi_ng/` blieben die drei Zustände.

## Version 3.2.2 — ein Paketname, der die ganze Liste mitgerissen hätte

Betrifft nur die **Neuinstallation** auf LoxBerry 3 und auf LoxBerry 4 unter
Debian 12. Wer das Plugin bereits laufen hat, merkt von dieser Fassung nichts.

`dpkg/apt` führte bis 3.2.1 das Paket **`libnet-mqtt-simple-perl`**. Gemessen am
13.09.2026 über packages.debian.org, alle Suites:

| Suite | `libnet-mqtt-simple-perl` |
|---|---|
| bullseye (LoxBerry 3) | — |
| bookworm (LoxBerry 4) | — |
| trixie | 1.29-2 |
| forky / sid | 1.33-1 |

Auf zwei von drei Zielsystemen gibt es das Paket also gar nicht. Gebraucht wird
es ohnehin nicht: LoxBerry liefert `Net::MQTT::Simple` selbst mit, in
`libs/perllib/Net/MQTT/Simple.pm`, derzeit **Fassung 1.32** — neuer als die
1.29, die Trixie installieren würde. Es ist dieselbe Ablage, aus der beide
Skripte `LoxBerry::System` laden; wo das auflöst, löst auch
`Net::MQTT::Simple` auf.

**Der eigentliche Schaden lag woanders.** `plugininstall.pl` hängt *alle* Zeilen
aus `dpkg/apt` zu einer Zeichenkette zusammen (Z. 1240–1247) und übergibt sie in
**einem** Aufruf an `apt_install` (Z. 1259). `apt-get` bricht bei einem
unbekannten Paketnamen ab, **bevor** es irgendetwas installiert:

```
$ apt-get install -s -y <unbekannt> libjson-perl arping
E: Unable to locate package <unbekannt>
Rückgabewert 100 — kein einziges "Inst"

$ apt-get install -s -y libjson-perl arping
7 × Inst
```

Auf bullseye und bookworm wären damit auch `net-tools`, `arping`, `arp-scan`
und sämtliche Perl-Module ausgefallen. Die Installation hätte Erfolg gemeldet,
und der Scanner hätte kein einziges Werkzeug gehabt — `arp` fehlt, `arp-scan`
fehlt, und die Diagnose im Reiter *Test* hätte alles als fehlend aufgeführt.

Gefunden hat das **Dominik Holland** im Review zu
[Gagi2k/LoxBerry-Plugin-WifiScanner#13](https://github.com/Gagi2k/LoxBerry-Plugin-WifiScanner/pull/13)
am 08.08.2026. Hier ist der Befund zunächst liegen geblieben: die Nachzählung
der Paketliste am 26.08.2026 hat ihn nicht aufgegriffen, obwohl sie genau diese
Datei durchgegangen ist.

Für den Fall, dass später einmal ein Paket gebraucht wird, das es nur auf einer
Debian-Fassung gibt: `plugininstall.pl` bevorzugt `dpkg/apt<debian_version>`,
wenn diese Datei existiert (Z. 1215–1220) — also `dpkg/apt11`, `apt12`,
`apt13`. Damit lässt sich ein Paket auf eine Fassung beschränken, ohne die
übrigen zu gefährden.

Sonst nur die Fassungsnummer.

## Version 3.2.0 — Merkwort, eigener Endpunkt, Lebenszeichen

Aus einer Zeile-für-Zeile-Durchsicht am 26.08.2026. Was **gemessen** wurde,
steht dabei; was nur gelesen wurde, ist als solches gekennzeichnet.

### Neu

**Ein Merkwort für die Anlage.** Bis 3.1.11 stand im Quelltext und im Warntext
am Sicherungsknopf, die Sicherungsdatei trage „das Aktionstoken" — der
Baustein war wörtlich aus einem anderen Plugin übernommen, das Merkwort aber
nicht mitgekommen. In derselben Sprachdatei stand deshalb an einer Stelle
*„Die Datei enthält Ihre Zugangsdaten"* und an der anderen *„Das Plugin
speichert keine Zugangsdaten"*. Recht hatte die zweite. Jetzt gibt es
`BASE.TOKEN`, beim ersten Öffnen der Oberfläche einmal erzeugt.

**Ein Wachposten gegen fremde Absender.** `htmlauth/` schützt gegen den
unangemeldeten Aufruf, nicht dagegen, dass der Browser eines angemeldeten
Bedieners ein Formular abschickt, das auf einer fremden Seite steht. Bis
3.1.11 genügte ein `<img src=".../ws_test.php?restart">`, um den Dienst neu
zu starten. Jetzt trägt jedes Formular ein aus dem Merkwort abgeleitetes
Merkmal, und **eine** zentrale Prüfung vor allen Handlern entwaffnet einen
POST ohne gültiges Merkmal — damit ist jeder künftig ergänzte Handler
mitgeschützt.

**Ein eigener Endpunkt für Loxone** unter `webfrontend/html/`. Wer kein
MQTT-Gateway fährt, hatte bisher gar keinen Rückkanal. Die fertigen Adressen
stehen im Reiter *Einbindung in Loxone* zum Abschreiben:

```
/plugins/wifi_ng/index.php                      Antwortzeile, ohne Merkwort
/plugins/wifi_ng/index.php?json=1               dasselbe als JSON
...?token=<TOKEN>&aktion=scan                   Sofort-Scan
...?token=<TOKEN>&aktion=enable&wert=0|1        periodisches Suchen
...?token=<TOKEN>&aktion=interval&wert=<n>      Takt in Minuten
...?token=<TOKEN>&aktion=mode&wert=0|1|2        Suchweg
...?selftest=1&token=<TOKEN>                    Selbsttest
```

**Ein Lebenszeichen.** Das ist bei einem Anwesenheitsplugin der wichtigste
Zugewinn. Ein virtueller Eingang behält seinen letzten Wert — retained sogar
über jeden Neustart des Miniservers hinweg. Stirbt `check.pl` oder fällt der
Cron aus, steht in Loxone weiter die Anwesenheit vom Zeitpunkt des Ausfalls.
Das ist keine fehlende Auskunft, das ist eine Falschaussage, und niemand
merkt sie. Neu gehen deshalb hinaus:

| Thema | Bedeutung |
|---|---|
| `wifi_ng/status/ok` | 1 = der letzte Lauf hat wirklich gemessen |
| `wifi_ng/status/ts` | Zeitstempel des letzten Laufs (Unix-Sekunden) |
| `wifi_ng/status/zaehler` | läuft 0…999 um — erkennt einen stehenden Takt auch dann, wenn die Uhr gesprungen ist |
| `wifi_ng/status/listener` | ob der MQTT-Listener läuft, von `check.pl` **gemessen**, nicht vom Listener behauptet |

Über UDP gehen `wifi_ok:` und `wifi_ts:` mit hinaus. **Legen Sie `OK` mit auf
eine Überwachung** — ein festgefrorenes „alle zu Hause" sieht sonst genauso
aus wie ein richtiges.

**Wer gerade da ist, steht in der Oberfläche.** `check.pl` legt sein Ergebnis
als Abbild unter `data/plugins/<ordner>/zustand.json` ab; der Reiter
*Einstellungen* zeigt es als Kachelreihe, mit dem Weg, über den die Person
gefunden wurde.

**Zugangsdaten für die Fritz!Box** (`FRITZBOX_USER`, `FRITZBOX_PASS`), **ab
Werk leer** — dann verhält sich das Plugin wie bisher und fragt die Box ohne
Anmeldung. In der Anzeige (`?config`) sind Merkwort und Kennwort maskiert.

> **Am Gerät gemessen (26.08.2026), FRITZ!Box 7690 mit FRITZ!OS 8.25:** die
> Box beantwortet `GetSpecificHostEntry` **ohne Anmeldung**. `tr64desc.xml`
> kommt mit HTTP 200, der Dienst `Hosts1` wird angeboten, und für eine
> erfundene MAC antwortet die Box mit `714 NoSuchEntryInArray` — sie hat die
> Anfrage also verarbeitet. `GetHostNumberOfEntries` liefert ebenfalls
> (49 bekannte Hosts).
>
> Die Gegenprobe an derselben Box macht das erst belastbar:
> `DeviceInfo#GetInfo` und `DeviceConfig#GetPersistentData` antworten mit
> **401 Unauthorized**. Die Box *kann* abweisen — beim Hosts-Dienst tut sie
> es nur nicht.
>
> Die beiden Felder werden hier also **nicht gebraucht**. Sie bleiben
> trotzdem eingebaut: sie kosten leer nichts, und sie greifen dort, wo eine
> andere Box oder eine andere Einstellung den Zugriff doch schließt. Der
> Hinweis darauf erscheint dann im Protokoll, und zwar **einmal** und nicht
> je Gerät — sagt die Box 401, sagt sie es für alle.

**Ein Wächter für den MQTT-Listener.** `check.pl` startet ihn nach, wenn MQTT
der gewählte Weg ist und nachweislich keiner läuft. Fail safe: im Zweifel
passiert nichts.

**Eine Selbstprüfung im Reiter Test** — zehn Fragen mit drei Ausgängen (ja,
nein, *hier konnte nichts gemessen werden*). Ein Strich zählt nicht als
bestanden und wird in der Bilanz getrennt genannt.

### Behoben

**Der Sichern-Knopf lieferte keine Datei.** Der Download-Block stand hinter
`LBWeb::lbheader()`; der Kopf war damit schon geschrieben. Statt einer Datei
bekam man eine HTML-Seite mit zwei *„headers already sent"*-Warnungen und dem
JSON mittendrin. Am laufenden Webserver gemessen — und drei Prüfwerkzeuge
hatten das Plugin dafür grün gemeldet, weil sie den Bauplan prüfen und nicht
die Wirkung an einer Seite mit Rahmen.

**Befehlseinschleusung über das Adressfeld.** `check.pl` hielt alles, was
nicht wie eine MAC-Adresse aussah, für eine IP-Adresse und setzte es
unverändert in `system("sudo arping … $ip")` ein — einen String, also über
`/bin/sh`. Ein `$(befehl)` im Adressfeld wurde ausgeführt. Jeder Aufruf läuft
jetzt als Liste ohne Shell, und jede Adresse wird an beiden Enden geprüft.

**Das Zurückspielen nahm jeden Wert an.** Die Prüfung sah nur die
*Schlüssel* an. Eine Sicherung, die einen Zeilenumbruch und einen fremden
Abschnitt in den Wert von `BASE.FRITZBOX` legte, wurde übernommen und mit
„Gespeichert." quittiert; danach stand der fremde Abschnitt in der
Konfigurationsdatei. Jetzt wird jeder Wert geprüft, und eine Datei mit auch
nur einem falschen Wert ändert **gar nichts**.

**Nach dem Zurückspielen stimmte weder Meldung noch Anzeige.** Zeitplan und
Listener wurden nicht nachgezogen, während die Meldung behauptete, beides sei
geschehen; die Formularfelder zeigten weiter die alten Werte; und die eigens
gebaute Meldung „N Werte übernommen" wurde nie angezeigt.

**Die Warnung zur Sicherungsdatei hatte keinen Kasten.** Das HTML benutzte
`class="sm-warnung"`, das Stylesheet kannte nur `sm-warn`. Die einzige
Warnung des Plugins stand als nackter Fließtext da.

**Bei aktivem Scan wurde zweimal gesendet, und das erste Mal falsch.** War die
Fritz!Box-Abfrage eingeschaltet *und* der aktive Scan, und wurde dabei
mindestens eine Person gefunden, sendete das Skript zuerst das halbe Ergebnis
— alle, die die Box nicht kannte, als `0` — und gleich darauf das richtige.
In Loxone kam damit bei jedem Lauf eine 0-nach-1-Flanke an, die es nie gab.

**Die Zweitschriften überlebten die Deinstallation.**
`config/plugins/<ordner>.backup.wifi_scanner.cfg` und
`.backup.mqtt_subscriptions.cfg` blieben liegen — mit den Namen und
MAC-Adressen aller überwachten Personen, also einer Anwesenheitsliste des
Haushalts. `uninstall` überschreibt und löscht jetzt alle drei
Sicherungsdateien und zählt nach.

**`File::HomeDir` wurde geladen, ohne benutzt zu werden** — und das zugehörige
Paket stand nicht in `dpkg/apt`. Ohne das Modul wäre `check.pl` beim Start
gestorben, vor der ersten Protokollzeile. Aufgelöst nicht durch Nachtragen
des Pakets, sondern durch Streichen der `use`-Zeile; dasselbe für
`LWP::Simple`, `Cwd` und `POSIX`. Umgekehrt fehlte **`net-tools`**, obwohl
`check.pl` `arp` aufruft — auf Debian 12/13 ist es nicht mehr ab Werk dabei.

**`update_cron()` im Listener war der Rückbau dessen, was die Oberfläche
ausdrücklich anders macht**: siebenmal `unlink`, dann `ln -s` als
Zeichenkette. Beide Stellen überschreiben den gewählten Takt jetzt mit
`ln -sfn`. Ebenso `postinstall.sh`: dort fehlte das Warten auf das Ende des
alten Listeners, das `postupgrade.sh` seit 2.5.2 hat.

**`?scan` und `?restart` waren Aktionen über GET-Verweise.** Sie sitzen jetzt
als POST mit Merkmal im Reiter Test; `ws_test.php` fragt nur noch ab.

**`use strict` in `check.pl`** — 2.5.2 hatte es zurückgestellt, weil es keinen
Prüfaufbau gab. Den gibt es inzwischen (`Werkzeuge/perl_attrappe`), und die
Prüfung ist in beide Richtungen geeicht: mit `use strict` wird ein
Tippfehler in einem Variablennamen zum Compile-Fehler, ohne bleibt er eine
Warnung, und die Datei gilt als *syntax OK*.

**Weiteres:** Log-Kappung (ab 500 kB die letzten 200 Zeilen — `log/plugins`
liegt auf einer Ramdisk); nicht blockierende Sperre gegen zwei gleichzeitige
Läufe (ein übersprungener Lauf ist **kein** Fehler); `Config::Simple->new`
wird an allen Stellen auf `undef` geprüft; Zeitschranke für den
Fritz!Box-Abruf; eine gescheiterte Box-Abfrage bricht den Lauf nicht mehr ab,
sondern überlässt das Ergebnis dem aktiven Scan.

### Oberfläche

Der Hausstandard ist nachgezogen: `.sm-seite` statt `.sm-pane`, `?form=`
statt `?tab=`, die fehlenden Klassen `.sm-warnung`, `.sm-breit`,
`.sm-kacheln`, `.sm-an`/`.sm-aus`, `.sm-feld`, `.sm-hilfe`, `.sm-pre`;
Auswahlfelder mit selbst gezeichnetem Pfeil; `data-role="none"` auch an den
Verweisknöpfen; die Personentabelle in `.sm-breit`, weil sie Eingabefelder
trägt.

Die Personenzeilen tragen **ausgeschriebene Indizes und den ursprünglichen
Abschnittsnamen**; gelöscht wird über einen Haken. Bis 3.1.11 wurde eine
Zeile ohne Namen oder ohne Adresse stillschweigend verworfen — wer nur den
Namen berichtigen wollte und ihn dabei kurz leerte, verlor die ganze
Adressliste ohne eine einzige Meldung. Neu ist außerdem eine Meldung, wenn
dieselbe Adresse bei zwei Personen steht: dann gilt die zweite immer als
anwesend, sobald die erste zu Hause ist.

**Der Abo-Hinweis richtet sich nach der Gateway-Fassung.**
`Mqtt.Gatewayversion` wird aus `general.json` gelesen — bei V1 steht der
Pflichtsatz *„Ohne diesen Eintrag kommt am Miniserver nichts an"*, bei V2 der
Hinweis, dass dort nichts einzutragen ist, und wenn die Fassung nicht lesbar
ist, **beide**: einen von beiden zu behaupten wäre für die Hälfte der Anlagen
falsch.

**Das Symbol** folgt der Hausvorgabe: flache Scheibe statt Farbverlauf, keine
Schriftzüge (bei 64 px war davon ein grauer Balken übrig), Strichstärken über
14 Einheiten.

### Ort der Bibliothek

`ws_lib.php` liegt jetzt unter `webfrontend/html/`, nicht mehr unter
`webfrontend/htmlauth/`. Installiert sind das zwei getrennte Bäume, und ein
`require` über `..` trifft nur das ausgepackte Archiv; die Oberfläche holt
die Bibliothek über eine Kandidatenliste.

### Was nicht geprüft werden konnte

Die Frage nach der Fritz!Box ist inzwischen **am Gerät gemessen** (siehe
oben). Offen bleibt einer:

* **Unter welchem Benutzer der LoxBerry-Cron `check.pl` startet.** Davon
  hängt ab, wie weit die behobene Befehlseinschleusung gereicht hätte — an
  der Korrektur ändert es nichts.

## Version 2.5.2 — nachgemessen und korrigiert

Fünfzehn Punkte aus einer Durchsicht. Elf trafen zu, zwei teilweise, zwei
nicht.

### Zutreffend und behoben

**Zombie-Prozesse.** `trigger_scan()` spaltet mit `fork()` ab, ohne `waitpid`
und ohne `$SIG{CHLD}`. Nach jedem über MQTT angestoßenen Scan blieb ein
`<defunct>` stehen — bei einem Dauerläufer, den man beliebig oft anstoßen
kann, summiert sich das.

**Absturz ohne MQTT-Gateway.** `mqtt_connectiondetails()` liefert `undef`,
wenn kein Gateway eingerichtet ist; der Zugriff auf `->{brokeraddress}` war
dann ein *„Can't use an undefined value as a HASH reference"* mitten im Lauf,
ohne dass das Protokoll ordentlich geschlossen wurde.

**Logpfad ohne Anführungszeichen** in der Shell-Umleitung.

**Konfiguration nicht atomar**, auf beiden Seiten: `$cfg->save()` in
`mqtt_listener.pl` (drei Stellen) und `file_put_contents()` in
`ws_config_write()`. Fällt der Cron-Lauf von `check.pl` in dieses Fenster,
liest er eine halbe Datei und arbeitet mit Vorgabewerten weiter. Beide
schreiben jetzt in eine Nebendatei und benennen um; die Rechte werden auf der
temporären Datei gesetzt, nicht danach.

**Zwei Listener beim Upgrade.** `kill` und der Start der neuen Instanz
standen unmittelbar hintereinander. Jetzt wird bis zu fünf Sekunden gewartet,
danach `kill -9`.

**Doppelte Listener beim Booten** und **`su` ohne ausdrückliche Shell** — der
`daemon` prüft jetzt argumentweise, ob schon einer läuft, und ruft
`su loxberry -s /bin/bash` auf.

**`exec()` ohne Interpreter** an drei Stellen — `perl` davorgesetzt.

**`$dummy` wurde nicht zurückgesetzt.** `exec()` hängt an, es ersetzt nicht.
Hier folgenlos, weil nur `$rc` benutzt wird — aber es liest sich wie ein
Fehler und wäre in der nächsten Fassung einer.

**Symlink nicht atomar.** Der gewählte Takt wird jetzt mit `ln -sfn`
überschrieben statt gelöscht und neu angelegt; nur die *anderen* Takte werden
entfernt.

**Starre Werkzeugpfade** — siehe oben unter „Wie gesucht wird".

**Verwaiste Sicherung nach der Deinstallation.** Gelöscht wird beim
Deinstallieren nur das Verzeichnis `config/plugins/<ordner>/`; die Kopie
daneben blieb liegen. Sie enthält zwar keine Passwörter, aber die
MAC-Adressen und Namen aller überwachten Personen — eine Anwesenheitsliste
des Haushalts.

### Teilweise

**Der Sicherungsort beim Upgrade.** Dass `/tmp` auf dem LoxBerry flüchtig
ist, stimmt. Die Begründung nicht: `$1` sei bereits ein absoluter Pfad, es
entstünde `/tmp//tmp/uploads/xyz_upgrade`. `$1` ist eine zehnstellige
Zufallskennung (`&generate(10)` in `plugininstall.pl`), der Pfad also
`/tmp/<kennung>_upgrade` — unschön, aber gültig. Der absolute Arbeitsordner
kommt als **sechstes** Argument.

**Log-Tail über `tail`.** Der Speicherhinweis war berechtigt, `tail` ist aber
der langsamste der drei Wege — rund 1,9 ms gegen 0,05 ms beim Rückwärtslesen
mit `fseek`, bei einem Zwanzigstel des Speichers gegenüber dem bisherigen
Weg. Umgestellt auf `fseek`.

### Was nicht zutraf

**`ARCHITECTURE="raspberry,x86"` verhindere die Installation auf
64-Bit-Systemen.** Der aktuelle Installer liest `SYSTEM.ARCHITECTURE` zwar
aus (`$parch` in `plugininstall.pl`), benutzt den Wert danach an **keiner
einzigen Stelle**. Auf `false` gesetzt wurde er trotzdem — der Eintrag war
unwahr, und ältere oder künftige Fassungen könnten ihn sehr wohl auswerten.

**Fehlendes `use strict` in `check.pl`.** Hier wurde bewusst nichts geändert.
`check.pl` ist geerbter Code mit rund 430 Zeilen und durchgehend globalen
Variablen; `use strict` nachzurüsten heißt, jede davon anzufassen. Das ist
keine Korrektur, sondern eine Umschreibung — und eine, deren Fehler sich erst
im Betrieb bei jemand anderem zeigen, weil es hier keinen Prüfaufbau für
einen echten Scan gibt. Der Hinweis ist richtig, aber er gehört zu einer
Überarbeitung mit Prüfmöglichkeit, nicht in eine Fehlerbehebung.

## Lizenz

Siehe [LICENSE](LICENSE).
