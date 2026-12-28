#!/usr/bin/perl
##########################################################################
# Script zur Anwesenheitserkennung von WLAN-Geräten                      #
# an einer Fritz!Box in Verbindung mit einem Loxone Miniserver           #
##########################################################################

# Copyright 2018 Dominik Holland, dominik.holland@googlemail.com
#
# DIESE DATEI WURDE GEAENDERT (Apache License 2.0, Abschnitt 4 b).
# Sie stammt aus dem Plugin LoxBerry-Plugin-WifiScanner von Dominik Holland
# und ist fuer diese Fortfuehrung ueberarbeitet worden: MQTT-Ausgabe,
# Suche nach arping/arp/arp-scan in mehreren Verzeichnissen, Anpassungen an
# LoxBerry 3 und 4. Seit 3.0.0 lautet das MQTT-Thema wifi_ng/... statt
# wifiscanner/... - die vollstaendige Liste der Aenderungen steht in NOTICE.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

##########################################################################
# WAS SICH IN 3.1.12 GEAENDERT HAT - und warum
#
# 1. KEINE SHELL MEHR. Bis 3.1.11 stand hier
#
#        system("sudo $ARPING -W 0.2 -c 20 -C1 $ip $log_cmd")
#
#    mit EINEM String, also ueber /bin/sh. Und $ip war alles, was nicht wie
#    eine MAC-Adresse aussah - geprueft wurde es nirgends. Ein "$(befehl)"
#    im Adressfeld der Oberflaeche wurde von der Shell ausgefuehrt; ueber
#    eine zurueckgespielte Sicherungsdatei ging sogar das Semikolon durch.
#    Jeder Aufruf laeuft jetzt als LISTE (system(@cmd), kein sh), und jede
#    Adresse wird an BEIDEN Enden geprueft - beim Speichern in der
#    Oberflaeche und hier noch einmal, weil die Konfigurationsdatei auch von
#    Hand kommen kann.
#
# 2. use strict. Bis 3.1.11 stand nur -w im Shebang. Zurueckgestellt worden
#    war es 2.5.2 mit der Begruendung, es gebe keinen Pruefaufbau - den gibt
#    es inzwischen (Werkzeuge/perl_attrappe, "perl -I... -c").
#
# 3. EINMAL senden statt zweimal. Bis 3.1.11 sendete das Skript bei
#    eingeschalteter Fritz!Box-Abfrage UND aktivem Scan zuerst das halbe
#    Ergebnis (alle, die die Box nicht kannte, als 0) und gleich darauf das
#    richtige. In Loxone kam damit bei jedem Lauf eine 0-nach-1-Flanke an,
#    die es nie gab.
#
# 4. LEBENSZEICHEN. Ein virtueller Eingang behaelt seinen letzten Wert -
#    retained sogar ueber jeden Neustart des Miniservers hinweg. Stirbt
#    dieses Skript oder faellt der Cron aus, steht in Loxone weiter die
#    Anwesenheit vom Zeitpunkt des Ausfalls. Das ist keine fehlende
#    Auskunft, das ist eine Falschaussage. Deshalb gehen jetzt
#    wifi_ng/status/ts, /ok und /zaehler mit hinaus, und das Ergebnis wird
#    zusaetzlich als Abbild abgelegt, damit die Oberflaeche es zeigen kann.
#
# 5. SPERRE. Ein Lauf, der bei zwanzig Geraeten in arping haengt, kann den
#    naechsten ueberholen. Ein uebersprungener Lauf ist ausdruecklich KEIN
#    Fehler und wird nicht als Stoerung gemeldet.
#
# 3.2.15 (Gruppe 14, Entwurf entwurf_gruppe14_ws.txt): der eigene MQTT-Listener
# ist entfallen - Befehle nimmt die gemeinsame Befehlsbruecke an (bin/
# befehlsbruecke.php), Auftraege kommen ueber bin/ws_auftrag.sh mit --auftrag
# [--mode]. Dieses Skript sendet seither auch status/mode, /interval und
# /enabled (retained, je Lauf), eine Person ohne Aussage bekommt -1 retained,
# und es gibt das Weckpaket an 5353/udp (WECKPAKET, ab Werk aus).
##########################################################################

use strict;
use warnings;

use LoxBerry::System;
use LoxBerry::Log;
use LoxBerry::IO;

use LWP::UserAgent;
use XML::Simple;
use JSON;
use Getopt::Long;
use Config::Simple;
use Fcntl qw(:flock);
use open qw(:std :utf8);
use IO::Socket;
use Net::MQTT::Simple;
use Data::Validate::IP;
use Capture::Tiny qw/capture/;
# C3 (Durchgang 02.10.2026): die Namen der Personen werden dekodiert, siehe unten.
use Encode qw(decode);

# Entfallen sind LWP::Simple, File::HomeDir, Cwd und POSIX: keiner der vier
# Namen kam ausserhalb seiner use-Zeile im Skript vor. File::HomeDir war der
# gefaehrliche davon - das zugehoerige Paket libfile-homedir-perl stand nicht
# in dpkg/apt, und ohne das Modul waere das Skript beim Start gestorben, vor
# LOGSTART, also ohne eine einzige Protokollzeile.

# ---------------------------------------------------------------------------
# Wo liegen arp, arping und arp-scan?
#
# Fest eingetragen war /usr/sbin. Seit dem usr-merge in Debian 12/13 koennen
# die Programme auch unter /usr/bin liegen, und auf manchen Aufsetzungen ist
# /sbin nur ein Verweis. Gesucht wird deshalb der Reihe nach; gefunden wird
# der erste ausfuehrbare Treffer.
#
# WICHTIG: die sudoers-Zeilen des Plugins nennen nur die Pfade unter
# /usr/sbin. Liegt ein Werkzeug anderswo, laesst sudo den Aufruf nicht zu,
# und der Reiter Test meldet P_WZ_ANDERS. /usr/bin/arping waere
# iputils-arping mit anderen Schaltern (-C1, -W 0.2 sind Habets-Syntax) -
# bewusst nicht in den sudoers (W5, Gruppe 14; bis 3.2.14 stand hier, 
# postinstall.sh lege einen Verweis an - das tut es seit I7 nicht mehr).
sub werkzeug
{
    my ($name) = @_;
    for my $d ('/usr/sbin', '/sbin', '/usr/bin', '/bin') {
        my $p = "$d/$name";
        return $p if -x $p;
    }
    return "/usr/sbin/$name";   # Rueckfall: die Meldung von sudo ist aussagekraeftiger als nichts
}
our $ARP      = werkzeug('arp');
our $ARPING   = werkzeug('arping');
our $ARPSCAN  = werkzeug('arp-scan');

# ---------------------------------------------------------------------------
# Ein LWP-Benutzeragent, der die Zugangsdaten der Fritz!Box mitbringt.
#
# Neu in 3.1.12 und ab Werk WIRKUNGSLOS: stehen keine Zugangsdaten in der
# Konfiguration, verhaelt sich der Agent genau wie bisher - ohne Anmeldung.
#
# Der Umweg ueber eine Unterklasse statt $ua->credentials($netloc, $realm, ...)
# hat einen Grund: credentials() verlangt den REALM, und der ist bei AVM
# nicht ueber die Firmware-Staende hinweg gleich. get_basic_credentials wird
# fuer jeden Realm gefragt.
{
    package WS::UA;
    our @ISA = ('LWP::UserAgent');
    our $BENUTZER = '';
    our $KENNWORT = '';
    sub get_basic_credentials
    {
        my ($self, $realm, $uri, $isproxy) = @_;
        return (undef, undef) if ($BENUTZER eq '' && $KENNWORT eq '');
        return ($BENUTZER, $KENNWORT);
    }
}

##########################################################################
# Einstellungen lesen
##########################################################################

our $version = LoxBerry::System::pluginversion();

my $log = LoxBerry::Log->new(name => 'wifi_scanner', addtime => 1);

my %miniservers = LoxBerry::System::get_miniservers();

my $pcfg = Config::Simple->new("$lbpconfigdir/wifi_scanner.cfg");
if (!$pcfg) {
    # Ohne Konfiguration gibt es nichts zu tun, und Vorgabewerte waeren hier
    # eine Erfindung: das Skript wuesste nicht, wen es suchen soll.
    LOGSTART "Starting $0 Version $version";
    LOGCRIT "Konfiguration nicht lesbar: $lbpconfigdir/wifi_scanner.cfg";
    LOGEND "Abgebrochen.";
    exit 1;
}

my $udpport      = $pcfg->param("BASE.PORT")            // 7007;
my $fritz_enable = $pcfg->param("BASE.FRITZBOX_ENABLE") // 0;
my $fritz_host   = $pcfg->param("BASE.FRITZBOX")        // 'fritz.box';
my $fritz_port   = $pcfg->param("BASE.FRITZBOX_PORT")   // 49443;
my $fritz_user   = $pcfg->param("BASE.FRITZBOX_USER")   // '';
my $fritz_pass   = $pcfg->param("BASE.FRITZBOX_PASS")   // '';
my $active_scan  = $pcfg->param("BASE.ACTIVE_SCAN")     // 0;
our $ping_cmd    = $pcfg->param("BASE.PING_CMD")        // 0;
our $use_cache   = $pcfg->param("BASE.USE_CACHE")       // 1;
my $user_count   = $pcfg->param("BASE.USERS")           // 0;
my $udp_enable   = $pcfg->param("BASE.UDP_ENABLE")      // 0;
my $logmax       = $pcfg->param("BASE.LOGMAX")          // 500;
my $enabled      = $pcfg->param("BASE.ENABLED")         // 0;
# Gruppe 14: der Takt fuer status/interval und V1 (Weckpaket, ab Werk aus).
my $cron_takt    = $pcfg->param("BASE.CRON")            // '';
my $weckpaket    = $pcfg->param("BASE.WECKPAKET")       // 0;

# Config::Simple gibt bei einem Wert mit Komma ein Feld zurueck. Hier kommt
# das nicht vor, aber ein Feld in einer Zahlenrechnung waere ein stiller
# Fehler - deshalb wird jeder Skalar auch als solcher behandelt.
for my $r (\$udpport, \$fritz_enable, \$fritz_host, \$fritz_port, \$fritz_user,
           \$fritz_pass, \$active_scan, \$ping_cmd, \$use_cache, \$user_count,
           \$udp_enable, \$logmax, \$enabled, \$cron_takt, \$weckpaket) {
    $$r = ref($$r) eq 'ARRAY' ? join(',', @{$$r}) : $$r;
}
# E7 (Gruppe 14): status/mode richtet sich nach der KONFIGURATION, nicht nach
# dem Lauf - $fritz_enable wird bei --mode und bei einer Stoerung unten
# veraendert.
my $cfg_fritz = $fritz_enable;
my $cfg_aktiv = $active_scan;

# Commandline options
my $verbose = '';
my $mode = '';
my $auftrag = 0;
GetOptions('verbose' => \$verbose,
           'mode=s'  => \$mode,
           'auftrag' => \$auftrag,
           'quiet'   => sub { $verbose = 0 });

LOGSTART "Starting $0 Version $version";

##########################################################################
# Regelmaessiges Suchen ausgeschaltet? (C13, Durchgang 02.10.2026)
#
# BASE.ENABLED wurde bis 3.2.9 nirgends gelesen; der Zeitplan hing allein an
# der Cron-Verknuepfung. Eine liegengebliebene Verknuepfung (Deinstallation
# ohne Aufraeumen, dann Neuinstallation mit ENABLED=0) liess dieses Skript im
# alten Takt weitersuchen, waehrend die Oberflaeche "aus" zeigte - gemessen im
# Installer-Pruefstand (Fall N2).
#
# Ein Lauf aus dem Zeitplan sucht deshalb nur bei ENABLED=1. Ein Auftrag -
# Endpunkt aktion=scan, Befehlsbruecke scan, Knopf im Reiter Test, V3 - traegt
# --auftrag (ueber bin/ws_auftrag.sh, bei der Bruecke dazu --mode) und sucht immer.
##########################################################################

if ("$enabled" ne "1" && !$auftrag && $mode eq '') {
    LOGINF "Regelmaessiges Suchen ist ausgeschaltet (ENABLED=$enabled) - ein Lauf aus dem "
         . "Zeitplan sucht nicht. Auftraege (Endpunkt, Befehlsbruecke, Reiter Test) suchen weiter.";
    LOGEND "Nicht gesucht.";
    exit 0;
}

##########################################################################
# Sperre - zwei Laeufe auf denselben Dateien vertragen sich nicht
#
# Nicht blockierend: ein uebersprungener Lauf ist KEIN Fehler. Wer ihn als
# Stoerung meldete, liesse einen gestreckten Takt wie einen Ausfall aussehen.
##########################################################################

my $sperrdatei = "$lbpdatadir/check.lock";
mkdir($lbpdatadir) if (!-d $lbpdatadir);
my $sperre;
if (open($sperre, '>', $sperrdatei)) {
    if (!flock($sperre, LOCK_EX | LOCK_NB)) {
        LOGINF "Ein Suchlauf laeuft noch - dieser wird uebersprungen.";
        LOGEND "Uebersprungen.";
        exit 0;
    }
} else {
    LOGWARN "Sperrdatei nicht anlegbar ($sperrdatei) - es wird ohne Sperre gearbeitet.";
}

# Erst die Sperre, dann die Marke: preupgrade.sh legt zuerst die Marke und wartet danach auf die Sperre.
if (upgrade_laeuft()) {
    LOGINF "Eine Aktualisierung laeuft - dieser Suchlauf wird uebersprungen.";
    LOGEND "Uebersprungen.";
    exit 0;
}

# Mode override via commandline (used by ws_auftrag.sh for the command bridge):
# 0|both = Fritzbox + active scan, 1|fritzbox = Fritzbox only, 2|ping = active scan only
if ($mode ne '') {
    if ($mode =~ /^(0|both|all|full)$/i) {
        $fritz_enable = 1; $active_scan = 1;
    } elsif ($mode =~ /^(1|fritz|fritzbox)$/i) {
        $fritz_enable = 1; $active_scan = 0;
    } elsif ($mode =~ /^(2|ping|scan|active)$/i) {
        $fritz_enable = 0; $active_scan = 1;
    } else {
        LOGERR "Unknown mode '$mode' - using configured defaults";
    }
    LOGINF "Mode override: FRITZBOX_ENABLE=$fritz_enable ACTIVE_SCAN=$active_scan";
}

# W2 (Gruppe 14): Miniserver braucht nur der UDP-Weg. Bis 3.2.14 brach der
# Lauf auch im MQTT-Betrieb ab - ohne Abbild, ohne MQTT.
if ($udp_enable && !%miniservers) {
    lox_die("No Miniservers configured - UDP needs one");
} elsif (!%miniservers) {
    LOGINF "Kein Miniserver eingetragen - ueber MQTT wird trotzdem gesendet.";
}

##########################################################################
# Personen und Adressen
#
# Die Adressen werden HIER geprueft, nicht nur in der Oberflaeche. Eine
# Konfigurationsdatei kann von Hand geschrieben, aus einer Sicherung
# zurueckgespielt oder aus einer aelteren Fassung uebernommen sein.
##########################################################################

LOGDEB "Reading configuration file";
my @users = ();
my $abgewiesen = 0;
for (my $i = 1; $i <= $user_count; $i++) {
    my %user;
    $user{NAME} = $pcfg->param("USER$i.NAME");
    $user{NAME} = '' if (!defined $user{NAME});
    $user{NAME} = join(',', @{$user{NAME}}) if (ref($user{NAME}) eq 'ARRAY');
    # C3 (Durchgang 02.10.2026): Config::Simple liefert den Namen als BYTES der
    # UTF-8-Datei. Die Umlautersetzung in mqtt_topic_name() traf darauf nie - aus
    # "Jürgen" wurde wifi_ng/J_rgen, waehrend Oberflaeche, Themenliste und
    # Vorlage wifi_ng/Juergen nennen (Pruefer code Nr. 4, mqtt Nr. 3, Oberflaeche
    # Nr. 4). Fuer Thema und Abbild gilt jetzt der dekodierte Name. Protokoll und
    # UDP-Zeile behalten die Bytes: sie sahen bisher richtig aus und bleiben so.
    $user{NAME_ZEICHEN} = utf8::is_utf8($user{NAME}) ? $user{NAME} : decode('UTF-8', $user{NAME});
    LOGDEB "Found config for $user{NAME}";

    my $input = $pcfg->param("USER$i.MACS");
    $input = '' if (!defined $input);
    $input = join(';', @{$input}) if (ref($input) eq 'ARRAY');

    my @ips = ();
    my @macs = ();
    foreach my $in (split(/[;,\s]+/, $input)) {
        next if ($in eq '');
        my $art = adresse_art($in);
        if ($art eq 'mac') {
            LOGDEB "Identified $in as MAC ADDRESS";
            push(@macs, lc $in);
        } elsif ($art ne '') {
            LOGDEB "Identified $in as $art";
            push(@ips, $in);
        } else {
            # Abweisen und MELDEN. Eine Adresse, die stillschweigend
            # verschwindet, schickt den Betreiber auf die Suche nach einem
            # Fehler, den er nicht sieht.
            if (mac_mit_strich($in)) {
                # O3 (Durchgang 02.10.2026): bis 3.2.9 als Rechnername genommen und
                # nie gefunden - ohne ein Wort.
                LOGERR "Adresse abgewiesen bei $user{NAME}: '$in' ist eine MAC-Adresse mit "
                     . "Bindestrichen - bitte mit Doppelpunkten schreiben (aa:bb:cc:dd:ee:ff).";
            } else {
                LOGERR "Adresse abgewiesen bei $user{NAME}: '$in' ist weder MAC- noch "
                     . "IP-Adresse noch Rechnername - sie wird nicht gesucht.";
            }
            $abgewiesen++;
        }
    }
    $user{MACS} = \@macs;
    $user{IPS} = \@ips;
    $user{ONLINE} = 0;
    $user{WEG} = '';
    # C1: hat die Box ueber diese Person nichts Verwertbares gesagt? Und hat der
    # aktive Scan sie stattdessen gemessen?
    $user{FRITZ_STOERUNG} = 0;
    $user{GESCANNT} = 0;
    push(@users, \%user);
}
my $anzahl = scalar(@users);

my $user_online = 0;
my $stoerung = '';
# 3.2.20 (WS-2): der Grund, wenn ein Suchwerkzeug nicht laufen konnte (fehlt, sudo verweigert, Fehler statt "keine Antwort").
our $werkzeug_fehler = '';
# C2 (Durchgang 02.10.2026): ob die Fritz!Box-Abfrage EINGESCHALTET ist, steht
# hier fest - $fritz_enable wird bei einer Stoerung weiter unten auf 0 gesetzt.
# Bis 3.2.9 fragte der Hinweis "Weder ... eingeschaltet" danach und ueberschrieb
# den wahren Grund (Pruefer code Nr. 3, mqtt Nr. 7).
my $fritz_konfig = $fritz_enable;
my $fritz_gestoert = 0;

##########################################################################
# Weg 1: die Fritz!Box fragen
##########################################################################

if ($fritz_enable) {
    LOGINF "Establishing connection to the Router to check for mac addresses";
    # disable SSL checks. No signed certificate!
    $ENV{'PERL_LWP_SSL_VERIFY_HOSTNAME'} = 0;

    $WS::UA::BENUTZER = $fritz_user;
    $WS::UA::KENNWORT = $fritz_pass;
    if ($fritz_user ne '') {
        LOGINF "Anmeldung an der Fritz!Box als '$fritz_user' (Kennwort "
             . (length($fritz_pass) ? length($fritz_pass) . " Zeichen" : "LEER") . ")";
    } else {
        LOGDEB "Keine Zugangsdaten hinterlegt - Abfrage ohne Anmeldung wie bisher.";
    }

    my $ua = WS::UA->new;
    $ua->default_headers;
    $ua->ssl_opts(verify_hostname => 0, SSL_verify_mode => 0x00);
    # Ein Netzabruf ohne Zeitschranke kann den ganzen Lauf anhalten - und der
    # naechste Cron-Lauf steht dann vor der Sperre.
    $ua->timeout(15);

    my $resp_discover = $ua->get("https://$fritz_host:$fritz_port/tr64desc.xml");
    if (!$resp_discover->is_success) {
        # KEIN lox_die mehr: der aktive Scan kann die Antwort trotzdem
        # liefern, und ein Abbruch hier liesse die Anwesenheit in Loxone auf
        # dem alten Stand stehen, ohne dass jemand es merkt.
        $stoerung = 'Fritz!Box: ' . $resp_discover->status_line;
        LOGERR $stoerung;
        if ($resp_discover->code && $resp_discover->code == 401) {
            LOGERR "Die Box verlangt eine Anmeldung. Benutzername und Kennwort "
                 . "stehen in den Einstellungen unter 'Anmeldung an der Fritz!Box'.";
        }
        $fritz_enable = 0;
        $fritz_gestoert = 1;
    }

    # C1 (Durchgang 02.10.2026): XMLin steht in eval. Bis 3.2.9 brach eine
    # Antwort mit Status 200, die kein XML ist (Anmeldeseite, fremdes Geraet
    # unter fritz.box), das ganze Skript ab - ohne LOGEND, ohne Abbild, ohne
    # MQTT, und der aktive Scan im Modus "beides" lief nicht (Pruefer code
    # Nr. 11, Fall F6). Jetzt ist das eine Stoerung mit Grund wie eine
    # unerreichbare Box, und der aktive Scan laeuft weiter.
    my $discover;
    my @dienste = ();
    if ($fritz_enable) {
        # W1 + E2 (Gruppe 14): ForceArray fuer device und service, KeyAttr => []
        # (der Werk-KeyAttr name/key/id faltete Listen zu Hashes). Hosts1 kann in
        # jedem Untergeraet stehen (E2) - gesucht wird ueber alle, nicht nur im
        # ersten. Bis 3.2.14 stand hier ->{device}->[0]: ein Geraet mit EINEM
        # Untergeraet (Hash statt Liste) oder Hosts1 im zweiten ergab "control
        # URL/service type not found".
        $discover = eval { XMLin($resp_discover->decoded_content,
                                 ForceArray => ['device', 'service'], KeyAttr => []) };
        my $grund = $@;
        if (ref($discover) eq 'HASH') {
            @dienste = dienste_sammeln($discover, 0);
        } else {
            $grund = 'keine lesbare Struktur' if (!defined $grund || $grund eq '');
            $grund =~ s/\s+$//;
            $stoerung = 'Fritz!Box: tr64desc.xml ist kein lesbares XML (HTTP '
                      . ($resp_discover->code // '?') . ')';
            LOGERR "$stoerung - $grund";
            $fritz_enable = 0;
            $fritz_gestoert = 1;
        }
    }

    if ($fritz_enable) {
        # Mit ForceArray ist {device} eine Liste - der Name steht im Wurzelgeraet.
        my $wurzel = (ref($discover->{device}) eq 'ARRAY') ? $discover->{device}->[0] : $discover->{device};
        my $modell = (ref($wurzel) eq 'HASH') ? $wurzel->{modelName} : undef;
        $modell = '?' if (!defined $modell || ref($modell));
        LOGINF "$modell detected...";

        # Parse XML service response, get needed parameters for LAN host service
        my $control_url = "not set";
        my $service_type = "not set";
        my $service_command = "GetSpecificHostEntry"; # fixed command
        foreach my $s (@dienste) {
            next if (ref($s) ne 'HASH' || !defined $s->{serviceId});
            if ("urn:LanDeviceHosts-com:serviceId:Hosts1" =~ m/.*\Q$s->{serviceId}\E.*/) {
                $control_url = $s->{controlURL};
                $service_type = $s->{serviceType};
            }
        }

        if ($control_url eq "not set" or $service_type eq "not set") {
            $stoerung = 'Fritz!Box: control URL/service type not found';
            LOGERR $stoerung;
            $fritz_gestoert = 1;
        } else {
            $ua->default_header('SOAPACTION' => "$service_type#$service_command");

            my $abbruch = 0;
            for (my $i = 0; $i < $anzahl && !$abbruch; $i++) {
                my @macs = @{$users[$i]{MACS}};
                if (scalar(@macs) == 0) {
                    LOGINF "Skipping $users[$i]{NAME}. No mac addresses provided";
                    next;
                }
                LOGINF "Checking devices from User: $users[$i]{NAME}";
                my $mac_stoerung = 0;
                foreach my $mac (@macs) {
                    my $init_request = <<"EOD";
            <?xml version="1.0" encoding="utf-8"?>
            <s:Envelope s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/" xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" >
                    <s:Header>
                    </s:Header>
                    <s:Body>
                            <u:$service_command xmlns:u="$service_type">
                                    <NewMACAddress>$mac</NewMACAddress>
                            </u:$service_command>
                    </s:Body>
            </s:Envelope>
EOD
                    my $init_url = "https://$fritz_host:$fritz_port$control_url";
                    my $resp_init = $ua->post($init_url,
                        Content_Type => 'text/xml; charset=utf-8', Content => $init_request);

                    # Der 401 kommt HIER, nicht beim ersten Abruf.
                    #
                    # Am 26.08.2026 an einer FRITZ!Box 7690 mit FRITZ!OS 8.25
                    # gemessen: tr64desc.xml antwortet ohne Anmeldung mit 200,
                    # und GetSpecificHostEntry ebenfalls - die Box verarbeitet
                    # die Anfrage und meldet 714 (NoSuchEntryInArray) fuer eine
                    # unbekannte MAC. Die Gegenprobe an derselben Box:
                    # DeviceInfo#GetInfo und DeviceConfig#GetPersistentData
                    # antworten mit 401. Die Box KANN also abweisen, sie tut es
                    # beim Hosts-Dienst nur nicht.
                    #
                    # Fuer Boxen oder Aufsetzungen, wo sie es doch tut, steht
                    # der Hinweis auf die Zugangsdaten hier. Gemeldet wird er
                    # EINMAL und nicht je Geraet: sagt die Box 401, sagt sie es
                    # fuer alle, und zwanzig gleiche Zeilen sind Laerm.
                    if ($resp_init->code && $resp_init->code == 401) {
                        $stoerung = 'Fritz!Box: 401 Unauthorized bei GetSpecificHostEntry';
                        LOGERR $stoerung;
                        # Der Ternaer gehoert in eine Variable, NICHT hinter
                        # LOGERR: LOGERR traegt den Prototyp ($), und der
                        # bindet staerker als "? :". Perl haette
                        # LOGERR($fritz_user ne '') aufgerufen und die beiden
                        # Texte in void context stehen lassen - im Protokoll
                        # staende eine 1. "perl -c" meldet das als
                        # "Useless use of a constant in void context";
                        # es ist keine Kosmetik, sondern eine Meldung, die
                        # sonst nie erschienen waere.
                        my $rat = ($fritz_user ne '')
                            ? "Die hinterlegten Zugangsdaten wurden abgewiesen. Benutzername "
                              . "und Kennwort stehen in den Einstellungen unter 'Anmeldung an "
                              . "der Fritz!Box'; in der Box selbst muss unter Heimnetz -> "
                              . "Netzwerk -> Netzwerkeinstellungen der Zugriff fuer Anwendungen "
                              . "zugelassen sein."
                            : "Diese Box verlangt fuer die Host-Liste eine Anmeldung. Tragen Sie "
                              . "in den Einstellungen unter 'Anmeldung an der Fritz!Box' einen "
                              . "Benutzernamen und das zugehoerige Kennwort ein.";
                        LOGERR $rat;
                        # C1: fuer diese und alle folgenden Personen mit Adressen
                        # hat die Box nichts gesagt.
                        for my $k ($i .. $anzahl - 1) {
                            $users[$k]{FRITZ_STOERUNG} = 1 if (@{$users[$k]{MACS}});
                        }
                        $mac_stoerung = 1;
                        $abbruch = 1;
                        last;
                    }

                    my $response = $resp_init->decoded_content;
                    $response = '' if (!defined $response);
                    my $xml_mac_resp = eval { XMLin($response) };
                    # C1 (Durchgang 02.10.2026): eine unlesbare Antwort ist eine
                    # Stoerung, keine Abwesenheit. Bis 3.2.9 blieb die Person auf 0
                    # und der Lauf auf ok=1 (Pruefer code Nr. 2, HTTP 500).
                    if (ref($xml_mac_resp) ne 'HASH') {
                        LOGERR "Antwort der Fritz!Box nicht lesbar fuer $mac (HTTP "
                             . ($resp_init->code // '?') . ")";
                        $mac_stoerung = 1;
                        $stoerung = 'Fritz!Box: Antwort nicht lesbar (HTTP '
                                  . ($resp_init->code // '?') . ')' if ($stoerung eq '');
                        next;
                    }
                    if (ref($xml_mac_resp->{'s:Body'}) ne 'HASH') {
                        LOGERR "Antwort der Fritz!Box ohne SOAP-Koerper fuer $mac";
                        $mac_stoerung = 1;
                        $stoerung = 'Fritz!Box: Antwort ohne SOAP-Koerper' if ($stoerung eq '');
                        next;
                    }

                    if ($log->loglevel() >= 7) {
                        my $sichtbar = $response;
                        $sichtbar =~ s/&/&amp;/g;
                        $sichtbar =~ s/</&lt;/g;
                        LOGDEB "FritzBox Response:\n$sichtbar";
                    }

                    if (exists $xml_mac_resp->{'s:Body'}->{'s:Fault'}) {
                        my $ec = $xml_mac_resp->{'s:Body'}->{'s:Fault'}->{detail}->{UPnPError}->{errorCode};
                        if (defined $ec && $ec eq "714") {
                            LOGERR "Mac $mac not found in FritzBox Database!";
                        } else {
                            LOGERR "Fritz!Box meldet einen Fehler fuer $mac"
                                 . (defined $ec ? " (Code $ec)" : "");
                            # C1: nur 714 heisst "unbekannt, also nicht da".
                            $mac_stoerung = 1;
                            $stoerung = 'Fritz!Box: Fehler ' . (defined $ec ? "Code $ec " : '')
                                      . 'bei GetSpecificHostEntry' if ($stoerung eq '');
                        }
                    }
                    if (!exists $xml_mac_resp->{'s:Body'}->{'s:Fault'}
                        && !exists $xml_mac_resp->{'s:Body'}->{'u:GetSpecificHostEntryResponse'}) {
                        LOGERR "Antwort der Fritz!Box ohne Ergebnis fuer $mac";
                        $mac_stoerung = 1;
                        $stoerung = 'Fritz!Box: Antwort ohne Ergebnis' if ($stoerung eq '');
                    }
                    if (exists $xml_mac_resp->{'s:Body'}->{'u:GetSpecificHostEntryResponse'}) {
                        my $r = $xml_mac_resp->{'s:Body'}->{'u:GetSpecificHostEntryResponse'};
                        my $aktiv  = defined $r->{NewActive} ? $r->{NewActive} : '0';
                        my $name   = defined $r->{NewHostName} ? $r->{NewHostName} : '?';
                        my $hostip = defined $r->{NewIPAddress} ? $r->{NewIPAddress} : '';
                        my $iftype = defined $r->{NewInterfaceType} ? $r->{NewInterfaceType} : '?';
                        if ($aktiv eq "1") {
                            LOGINF "Mac $mac ($name) is online with IP $hostip on $iftype";
                            $users[$i]{ONLINE} = 1;
                            $users[$i]{WEG} = 'fritzbox';
                            $user_online = 1;
                        } else {
                            LOGINF "Mac $mac ($name) is offline";
                        }
                        # Die von der Box gemeldete Adresse fuer den aktiven
                        # Scan merken - aber nur, wenn sie eine ist.
                        if ($hostip ne '' && adresse_art($hostip) =~ /^ip/) {
                            push(@{$users[$i]{IPS}}, $hostip);
                        }
                    }
                }
                # C1: eine Stoerung bei einer Adresse dieser Person, und keine
                # andere Adresse hat "da" gemeldet - dann hat die Box ueber diese
                # Person nichts ausgesagt.
                if ($mac_stoerung && !$users[$i]{ONLINE}) {
                    $users[$i]{FRITZ_STOERUNG} = 1;
                }
            }
        }
    }
} else {
    LOGINF "Ping devices without asking the Router first";
}

##########################################################################
# Weg 2: aktiv suchen
##########################################################################

if ($active_scan) {
    LOGDEB "Iterating over all users to do actives scans where needed";
    for (my $i = 0; $i < $anzahl; $i++) {
        if ($users[$i]{ONLINE}) {
            LOGDEB "Skipping $users[$i]{NAME}, because we already have a result";
            next;
        }
        $users[$i]{GESCANNT} = 1;
        LOGINF "Pinging Devices for user: $users[$i]{NAME}";
        my $fehler_vorher = $werkzeug_fehler;
        $werkzeug_fehler = '';

        my $gefunden = 0;
        foreach my $ip (@{$users[$i]{IPS}}) {
            weckpaket($ip);
            if (ping($ip)) {
                $gefunden = 1;
                $users[$i]{ONLINE} = 1;
                $users[$i]{WEG} = 'ping';
                $user_online = 1;
                last;
            }
        }
        if ($gefunden) { $werkzeug_fehler = $fehler_vorher; next; }

        foreach my $mac (@{$users[$i]{MACS}}) {
            LOGINF "Trying to get ip address for $mac";
            my $ip = mac2ip($mac);
            if ($ip ne "") {
                if (grep { $_ eq $ip } @{$users[$i]{IPS}}) {
                    LOGINF "Skipping $mac ($ip) as it was already scanned";
                    next;
                }
                push(@{$users[$i]{IPS}}, $ip);
            } else {
                # Keine IP-Adresse gefunden: arping kann auch eine MAC-Adresse
                # als Ziel nehmen.
                $ip = $mac;
            }
            # V1: nur an eine bekannte IPv4 - fuer eine MAC ohne IP hat mac2ip()
            # schon arp-scan geschickt.
            weckpaket($ip) if ($ip ne $mac);
            if (ping($ip)) {
                $users[$i]{ONLINE} = 1;
                $users[$i]{WEG} = 'arping';
                $user_online = 1;
                last;
            }
        }
        # 3.2.20 (WS-2): "nicht gefunden" gilt nur, wenn die Werkzeuge liefen.
        $users[$i]{WERKZEUG_STOERUNG} = 1 if ($werkzeug_fehler ne '' && !$users[$i]{ONLINE});
        $werkzeug_fehler = $fehler_vorher if ($werkzeug_fehler eq '');
    }
    if ($werkzeug_fehler ne '') {
        $stoerung = "Suchwerkzeug: $werkzeug_fehler" if ($stoerung eq '');
        LOGERR "Suchwerkzeug: $werkzeug_fehler";
    }
}

##########################################################################
# EINMAL senden - erst jetzt, wenn das Ergebnis vollstaendig ist
##########################################################################

my $lauf_ok = ($stoerung eq '' && ($fritz_konfig || $active_scan)) ? 1 : 0;
if (!$fritz_konfig && !$active_scan) {
    $stoerung = 'Weder Fritz!Box-Abfrage noch aktiver Scan ist eingeschaltet.';
    LOGWARN $stoerung;
}

##########################################################################
# Ausfall ist nicht abwesend (C1, Entscheidung 8, Durchgang 02.10.2026)
#
# Bis 3.2.9 kippte bei einer Stoerung der Suche jede Person retained auf 0 -
# Box nicht erreichbar, 401, HTTP 500, SOAP-Fault, beide Wege aus (Pruefer
# code Nr. 1, mqtt Nr. 1). Eine Loxone-Logik, die status/ok nicht mit
# auswertet, schaltete "alle weg".
#
# Jetzt: wer in diesem Lauf nicht gemessen wurde, geht ueber UDP nicht hinaus
# und ueber MQTT seit 3.2.15 als -1 retained ("keine Aussage", E5 Gruppe 14;
# Hausform wie BLE anwesend_gesamt). Im Abbild bleibt sein letzter Messwert stehen,
# und status/ok geht mit dem wahren Grund auf 0. Gemessen ist eine Person,
# wenn die Box ueber sie etwas Verwertbares gesagt hat oder der aktive Scan
# sie abgesucht hat (Modus "beides" bei gestoerter Box).
##########################################################################

my $ohne_aussage = 0;
foreach my $u (@users) {
    my $box_stumm = $u->{FRITZ_STOERUNG} || ($fritz_gestoert && @{$u->{MACS}});
    my $gemessen = ($fritz_konfig || $active_scan) && (!$box_stumm || $u->{GESCANNT} || $u->{ONLINE});
    # 3.2.20 (WS-2): bis 3.2.19 hiess ein fehlendes arping oder eine sudo-Absage "alle abwesend", retained, status/ok=1.
    # Ausfall ist nicht abwesend, wie bei der Box. Hat die Box ueber die Person etwas gesagt, bleibt das gueltig.
    $gemessen = 0 if ($u->{WERKZEUG_STOERUNG} && !$u->{ONLINE} && !($fritz_konfig && !$box_stumm));
    $u->{AUSSAGE} = $gemessen ? 1 : 0;
    $ohne_aussage++ if (!$gemessen);
}
if ($ohne_aussage) {
    LOGWARN "$ohne_aussage Person(en) ohne Aussage in diesem Lauf - ueber MQTT als -1, ueber UDP "
          . "gar nicht gesendet; im Abbild bleibt der letzte Messwert stehen, und status/ok steht auf 0.";
}

# C4: der Zaehler wird EINMAL je Lauf bestimmt. Bis 3.2.9 las sendFoundUsers()
# ihn ein zweites Mal aus dem gerade geschriebenen Abbild; MQTT und Abbild lagen
# dauerhaft um 1 auseinander (Pruefer code Nr. 12).
my $zaehler = zaehler_lesen();
zustand_schreiben($lauf_ok, $stoerung, \@users, $zaehler);
# Seit 3.2.17: nur der Ausfall des Scanners als Ansage, nie Ankunft oder Anwesenheit. Die Bruecke legt nur hin und kehrt zurueck; Flanke, Frist und Regeln rechnet sie.
# Wie im Healthcheck: ohne Person oder ausgeschaltet gibt es keine Stoerung zu melden. Ein Auftrag zaehlt nicht mit, er kann einen anderen Suchweg gehen.
if (($fritz_konfig || $active_scan) && @users && "$enabled" eq '1' && !$auftrag && $mode eq '') {
    my $takt = $cron_takt =~ /^[0-9]+$/ && $cron_takt > 0 ? $cron_takt : 3;
    system('sh', '-c', 'exec timeout -k 5 15 php "$0" "$@" >/dev/null 2>&1', "$lbpbindir/ws_ansage.php", 'ausfall', ($lauf_ok ? '0' : '1'), $lbpplugindir, '', '900', 180 * $takt);
}
sendFoundUsers(\@users, $lauf_ok, $zaehler);

if ($abgewiesen) {
    LOGWARN "$abgewiesen Adresse(n) wurden abgewiesen - siehe die Zeilen oben.";
}

# Der Waechter fuer den MQTT-Listener ist mit 3.2.15 entfallen (Gruppe 14,
# E9): den Listener gibt es nicht mehr, Befehle nimmt die Befehlsbruecke an
# (Waechter in cron/cron.01min).

LOGEND "Operation finished sucessfully.";
log_kappen($logmax);
exit 0;

##########################################################################
# Unterprogramme
##########################################################################

# Rueckgabe: 'mac', 'ip4', 'ip6', 'host' - oder '' fuer "keine Adresse".
# Dieselbe Beurteilung wie ws_adresse_art() in der Oberflaeche.
sub adresse_art
{
    my ($a) = @_;
    return '' if (!defined $a);
    $a = "$a";
    return '' if ($a eq '' || length($a) > 255);
    return 'mac' if ($a =~ /^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$/);
    # O3: eine MAC mit Bindestrichen ist nie ein Rechnername.
    return '' if (mac_mit_strich($a));
    my $v = Data::Validate::IP->new;
    return 'ip4' if ($v->is_ipv4($a));
    return 'ip6' if ($v->is_ipv6($a));
    # Rechnername nach RFC 1123, kein reiner Zahlname
    return 'host' if ($a !~ /^[0-9.]+$/
        && $a =~ /^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$/);
    return '';
}

# Ein Programm OHNE Shell aufrufen und Rueckgabewert samt Ausgabe liefern.
# Kein String, keine Metazeichen, keine Umleitung - system() mit einer Liste
# startet das Programm unmittelbar.
sub lauf
{
    my (@cmd) = @_;
    my ($out, $err, $rc) = capture { system(@cmd); };
    return ($rc, defined $out ? $out : '', defined $err ? $err : '');
}

sub mac2ip
{
    my ($mac) = @_;
    return "" if (adresse_art($mac) ne 'mac');
    my $v = Data::Validate::IP->new;
    my $ip = "";

    if ($use_cache) {
        # Bis 3.1.11: `$ARP -e -n | grep $mac | cut -f 1 -d ' '` - eine
        # Shell-Zeile mit einem Wert aus der Konfiguration darin. Jetzt wird
        # die Tabelle gelesen und in Perl durchsucht.
        my ($rc, $out, $err) = lauf($ARP, '-e', '-n');
        if ($rc == 0) {
            foreach my $zeile (split(/\n/, $out)) {
                next if ($zeile !~ /\Q$mac\E/i);
                my @sp = split(/\s+/, $zeile);
                # 3.2.20 (WS-1): statische Eintraege der Vorfassungen abraeumen, sie halten bis zum Neustart.
                if (@sp >= 4 && $v->is_ipv4($sp[0]) && $sp[3] =~ /M/) {
                    LOGINF "Removing static arp entry $sp[0] of an earlier version";
                    lauf('sudo', $ARP, '-d', $sp[0]);
                    next;
                }
                if (@sp && $v->is_ipv4($sp[0])) { $ip = $sp[0]; last; }
            }
        }
    }

    if (!$v->is_ipv4($ip)) {
        if ($use_cache) {
            LOGINF "Couldn't find mac in arp table (cache). Doing active scan";
        } else {
            LOGINF "Skipping to check arp table (cache). Doing active scan";
        }
        my ($rc, $out, $err) = lauf('sudo', $ARPSCAN, "--destaddr=$mac",
                                    '--localnet', '-N', '--ignoredups');
        werkzeug_lage('arp-scan', $rc, $err);
        $ip = "";
        foreach my $zeile (split(/\n/, $out)) {
            next if ($zeile !~ /\Q$mac\E/i);
            my @sp = split(/\s+/, $zeile);
            if (@sp && $v->is_ipv4($sp[0])) { $ip = $sp[0]; last; }
        }
        if ($v->is_ipv4($ip)) {
            # 3.2.20 (WS-1): kein "arp -s" mehr. Der statische Eintrag hielt bis zum Neustart des LoxBerry die alte IP fest:
            # Handy mit neuer IP abwesend, obwohl da; ein anderes Geraet auf der alten IP liess die Person anwesend
            # erscheinen und war vom LoxBerry aus nicht mehr erreichbar, weil aller Verkehr an die falsche MAC ging.
            # Die Tabelle pflegt der Kernel selbst und laesst alte Eintraege verfallen.
            LOGDEB "Found $ip";
        } else {
            my $grund = ($err ne '') ? $err : "arp-scan lieferte keinen Treffer";
            chomp($grund);
            LOGINF "Couldn't determine the ip address: $grund";
            $ip = "";
        }
    } else {
        LOGDEB "Found $ip";
    }
    return $ip;
}

# 3.2.20 (WS-2): konnte das Werkzeug laufen? Rueckgabe von system(): -1 nicht startbar, sonst Status (Exit * 256). Exit 1
# heisst "keine Antwort", ab 2 Fehler (ping, arping); sudo meldet Absage und fehlendes Programm auf stderr mit Exit 1.
sub werkzeug_lage
{
    my ($name, $rc, $err) = @_;
    my $exit = ($rc == -1) ? 255 : ($rc >> 8);
    my $sudo = (defined $err && $err =~ /^sudo:/m) ? 1 : 0;
    return 1 if (!$sudo && $exit <= 1 && ($rc == -1 || ($rc & 127) == 0));
    my $text = (defined $err && $err ne '') ? $err : "Rueckgabe $exit";
    chomp($text);
    $text =~ s/\s+/ /g;
    $werkzeug_fehler = "$name: " . substr($text, 0, 120) if ($werkzeug_fehler eq '');
    return 0;
}

sub ping
{
    my ($ziel) = @_;
    # Zweite Wache. Die erste steht beim Einlesen; diese hier faengt den
    # Fall ab, dass eine kuenftige Aenderung eine Adresse an der ersten
    # vorbeischleust.
    if (adresse_art($ziel) eq '') {
        LOGERR "Ping abgewiesen: '" . (defined $ziel ? $ziel : '') . "' ist keine Adresse.";
        return 0;
    }
    LOGINF "Ping $ziel";

    my @cmd;
    if (adresse_art($ziel) eq 'ip6') {
        # W8 (Gruppe 14): arping kennt kein IPv6 (dort gibt es kein ARP) - eine
        # IPv6-Adresse galt bis 3.2.14 immer als offline. Eine Zone (%eth0)
        # weist adresse_art() schon ab.
        @cmd = ('/bin/ping', '-6', '-i', '0.2', '-c', '3', $ziel);
    } elsif ($ping_cmd == 0) {
        # Viele Anfragen, aber die Antwort kommt so schnell wie moeglich.
        @cmd = ('sudo', $ARPING, '-W', '0.2', '-c', '20', '-C1', $ziel);
    } elsif ($ping_cmd == 1) {
        @cmd = ('/bin/ping', '-i', '0.2', '-c', '3', $ziel);
    } else {
        LOGERR "Invalid ping cmd configuration";
        return 0;
    }

    my ($rc, $out, $err) = lauf(@cmd);
    if ($log->loglevel() >= 7) {
        chomp($out); chomp($err);
        LOGDEB "$cmd[0] $ziel -> rc=$rc\n$out$err";
    }
    if ($rc == 0) {
        LOGINF "Host $ziel is online";
        return 1;
    }
    werkzeug_lage(($cmd[0] eq 'sudo') ? $ARPING : $cmd[0], $rc, $err);
    LOGINF "Host $ziel is offline";
    return 0;
}

sub sendFoundUsers
{
    my ($users, $ok, $zaehler) = @_;
    my $jetzt = time();

    if ($udp_enable) {
        foreach my $ms (sort keys %miniservers) {
            my $sock = IO::Socket::INET->new(
                Proto    => 'udp',
                PeerPort => $udpport,
                PeerAddr => $miniservers{$ms}{IPAddress},
                Type     => SOCK_DGRAM
            );
            if (!$sock) {
                LOGERR "Could not create socket to $miniservers{$ms}{Name}: $!";
                next;
            }
            foreach my $u (@{$users}) {
                # C1: ohne Aussage keine Zeile - auch keine 0.
                next if (!$u->{AUSSAGE});
                LOGOK "Sending Data '$u->{NAME}:$u->{ONLINE}' to $miniservers{$ms}{Name} "
                    . "IP: $miniservers{$ms}{IPAddress} Port:$udpport";
                $sock->send("$u->{NAME}:$u->{ONLINE}")
                    or LOGERR "Send error: $!";
            }
            # Der Zustand geht auch ueber UDP hinaus - sonst kann der
            # Miniserver auf diesem Weg nicht unterscheiden, ob niemand da
            # ist oder ob niemand mehr misst.
            $sock->send("wifi_ok:$ok")        or LOGERR "Send error: $!";
            $sock->send("wifi_ts:$jetzt")     or LOGERR "Send error: $!";
            $sock->close();
        }
        return;
    }

    ## MQTT publish
    # Allow unencrypted connection with credentials
    $ENV{MQTT_SIMPLE_ALLOW_INSECURE_LOGIN} = 1;

    my $mqttcred = LoxBerry::IO::mqtt_connectiondetails();

    # Ist auf dem LoxBerry kein MQTT-Gateway eingerichtet, liefert die
    # Funktion undef. Der unmittelbare Zugriff auf {brokeraddress} war
    # dann ein "Can't use an undefined value as a HASH reference" - das
    # Skript starb mitten im Lauf, ohne das Protokoll ordentlich zu
    # schliessen, und niemand sah den Grund.
    if (!$mqttcred || !$mqttcred->{brokeraddress}) {
        LOGERR "Kein MQTT-Gateway eingerichtet (System -> MQTT Gateway). "
             . "Die Anwesenheit wird nicht veroeffentlicht.";
        return;
    }

    my $mqtt = Net::MQTT::Simple->new($mqttcred->{brokeraddress});
    if ($mqttcred->{brokeruser} and $mqttcred->{brokerpass}) {
        $mqtt->login($mqttcred->{brokeruser}, $mqttcred->{brokerpass});
    }

    my $gesendet = 0;
    my @umstieg = ();
    foreach my $u (@{$users}) {
        my $name_thema = mqtt_topic_name($u->{NAME_ZEICHEN});
        # C3: das Thema, das bis 3.2.9 tatsaechlich hinausging - dieselbe
        # Ersetzung auf den Bytes. Weicht es ab, bekommt es einmal "-" retained
        # (umstieg_abraeumen() unten, mit Nachlesen beim Broker).
        my $alt_thema = mqtt_topic_name($u->{NAME});
        push(@umstieg, "wifi_ng/$alt_thema") if ($alt_thema ne '' && $alt_thema ne $name_thema);
        if ($name_thema eq '') {
            LOGERR "Aus dem Namen '$u->{NAME}' entsteht kein MQTT-Thema - nicht gesendet.";
            next;
        }
        my $topic = "wifi_ng/" . $name_thema;
        if (!$u->{AUSSAGE}) {
            # E5 (Gruppe 14): -1 = "keine Aussage" statt den letzten Wert stehen zu
            # lassen. Kommt nur zusammen mit status/ok = 0; mit Aussage wieder 0/1.
            LOGINF "Keine Aussage ueber $u->{NAME} in diesem Lauf - -1 an $topic gesendet.";
            $mqtt->retain($topic, -1);
            $gesendet++;
            next;
        }
        LOGOK "Sending '$u->{ONLINE}' to $topic on MQTT broker $mqttcred->{brokeraddress}";
        $mqtt->retain($topic, $u->{ONLINE});
        $gesendet++;
    }

    # ---------------------------------------------------------------
    # DAS LEBENSZEICHEN GEHT OHNE RETAIN HINAUS - publish(), nicht retain().
    #
    # Bis 3.2.3 standen diese vier Themen auf retain(). Das ist genau die
    # Falschaussage, gegen die das Lebenszeichen gebaut wurde: ein
    # zurueckbehaltenes "status/listener 1" steht im Broker weiter, wenn der
    # Dienst laengst tot ist - und ein zurueckbehaltener Zeitstempel sagt
    # nicht, ob er fuenf Sekunden oder fuenf Tage alt ist. Am 14.09.2026 am
    # Broker gemessen: "wifi_ng/status/listener 1" lag zurueckbehalten da,
    # waehrend kein Cron lief, der es je auf 0 haette korrigieren koennen.
    #
    # Hausstandard seit 03.09.2026 (Regeln/07): Zustaende retained,
    # Messwerte mit Zeitbezug nicht, das Lebenszeichen nie. Dieselbe Regel
    # nennt den Last-Will ausdruecklich als Teil des Lebenszeichens - der
    # Fall "ultraschall/online 0" eines laengst beendeten Dienstes.
    #
    # ZUSTAENDE bleiben retained: die Anwesenheit je Person oben, und
    # status/mode, status/interval, status/enabled unten (seit 3.2.15 hier,
    # bis 3.2.14 im Listener).
    #
    # ts geht bei JEDEM Durchgang hinaus, auch unveraendert - ueber MQTT
    # gibt es kein "Alter", nur einen Zeitstempel, und der Miniserver
    # rechnet selbst: Alter = (Loxone-Zeit + 1230768000) - ts
    # ---------------------------------------------------------------
    $mqtt->publish("wifi_ng/status/ok", $ok);
    $mqtt->publish("wifi_ng/status/ts", $jetzt);
    $mqtt->publish("wifi_ng/status/zaehler", $zaehler);

    # E7 (Gruppe 14): das Lebenszeichen ist status/zaehler je Lauf. Ein Letzter
    # Wille passte nicht, weil dieses Skript ein Einmallauf ist - die
    # Verbindung endet nach jedem Lauf gewollt. status/listener ist mit dem
    # Listener entfallen.
    #
    # Die Zustaende des Zeitplans (bis 3.2.14 vom Listener gesendet) gehen je
    # Lauf retained hinaus - aus der KONFIGURATION, nicht aus dem Lauf. Nach
    # jeder Aenderung sendet sie ausserdem mqtt_abraeumen.pl --status (zweite
    # Kopie der Modusregel; der Reiter Test vergleicht beide). Ein leerer Takt
    # geht nie retained hinaus (eine leere Nutzlast mit Retain loescht).
    my $modus = modus_aus_cfg($cfg_fritz, $cfg_aktiv);
    $mqtt->retain("wifi_ng/status/mode", $modus);
    if ("$cron_takt" ne '') { $mqtt->retain("wifi_ng/status/interval", $cron_takt); }
    else                   { $mqtt->publish("wifi_ng/status/interval", $cron_takt); }
    $mqtt->retain("wifi_ng/status/enabled", ("$enabled" eq '1') ? 1 : 0);
    $gesendet += 6;

    # Net::MQTT::Simple puffert. Ein disconnect() unmittelbar nach dem
    # letzten Senden kann die Nachrichten verwerfen - deshalb erst
    # abwarten, bis der Puffer draussen ist. can() davor, weil tick() in
    # aelteren Fassungen der Bibliothek fehlt; ein "Can't locate object
    # method" waere hier ein Abbruch nach dem Senden.
    if ($mqtt->can('tick')) {
        eval { $mqtt->tick(0) for (1 .. 3); };
    }
    $mqtt->disconnect();
    LOGOK "$gesendet Themen veroeffentlicht.";
    umstieg_abraeumen(@umstieg) if (@umstieg);
}

# Ein MQTT-Thema darf weder Leerzeichen noch Umlaute enthalten. Der Name der
# Person wird deshalb umgeschrieben - dieselbe Ersetzung nutzt die Oberflaeche,
# damit dort steht, was tatsaechlich veroeffentlicht wird.
sub mqtt_topic_name
{
    my ($name) = @_;
    $name = "" if (!defined $name);
    my %umlaut = ("\x{e4}" => "ae", "\x{f6}" => "oe", "\x{fc}" => "ue",
                  "\x{c4}" => "Ae", "\x{d6}" => "Oe", "\x{dc}" => "Ue",
                  "\x{df}" => "ss");
    foreach my $u (keys %umlaut) {
        $name =~ s/\Q$u\E/$umlaut{$u}/g;
    }
    $name =~ s/[^A-Za-z0-9_-]+/_/g;
    $name =~ s/^_+|_+$//g;
    return $name;
}

# Der umlaufende Zaehler, 0..999.
#
# Er beantwortet die Frage "laeuft der Takt noch", die ein Zeitstempel nicht
# beantwortet: ein Raspberry ohne Echtzeituhr macht beim ersten
# Zeitabgleich einen Sprung, und ein Alter kann danach negativ oder
# stundenlang sein, obwohl alles in Ordnung ist. Ein Zaehler nicht.
# Marke wie im Minutentakt (cron.01min): gilt hoechstens eine Stunde und bis 300 s voraus.
sub upgrade_laeuft
{
    open(my $fh, '<:raw', "$lbpdatadir.upgrade_laeuft") or return 0;
    my $seit = <$fh>;
    close($fh);
    return 0 if (!defined $seit || $seit !~ /^\s*(\d+)\s*$/);
    my $alter = time() - $1;
    return ($alter >= -300 && $alter < 3600) ? 1 : 0;
}

sub zaehler_lesen
{
    my $alt = zustand_lesen();
    my $z = (ref($alt) eq 'HASH' && defined $alt->{zaehler}) ? int($alt->{zaehler}) : -1;
    return ($z < 0) ? 0 : (($z + 1) % 1000);
}

sub zustand_lesen
{
    my $f = "$lbpdatadir/zustand.json";
    return undef if (!-f $f);
    my $inhalt = '';
    # Ohne Kodierungsschicht lesen: decode_json erwartet Bytes. Mit dem
    # :utf8 aus 'use open' kaeme ein richtig kodiertes 'ü' als Zeichen an und
    # decode_json scheiterte daran (seit C3 steht es richtig kodiert darin).
    if (open(my $fh, '<:raw', $f)) {
        local $/;
        $inhalt = <$fh>;
        close($fh);
    }
    return undef if (!defined $inhalt || $inhalt eq '');
    my $j = eval { decode_json($inhalt) };
    return (ref($j) eq 'HASH') ? $j : undef;
}

# Das Ergebnis ablegen, damit die Oberflaeche es zeigen kann.
#
# Unteilbar: erst daneben schreiben, dann umbenennen. Die Oberflaeche liest
# dieselbe Datei, und eine halb geschriebene JSON-Datei waere fuer sie
# "noch nie gelaufen" - also genau die Aussage, die sie nicht treffen darf.
sub zustand_schreiben
{
    my ($ok, $fehler, $users, $zaehler) = @_;
    # C1: wer in diesem Lauf keine Aussage hat, behaelt seinen letzten
    # Messwert aus dem bisherigen Abbild (gefunden ueber das Thema). Gibt es
    # keinen, steht -1 da - "ohne Aussage", wie am Endpunkt.
    my %vorher = ();
    my $alt = zustand_lesen();
    if (ref($alt) eq 'HASH' && ref($alt->{personen}) eq 'ARRAY') {
        foreach my $pz (@{$alt->{personen}}) {
            next if (ref($pz) ne 'HASH' || !defined $pz->{name});
            $vorher{mqtt_topic_name($pz->{name})} = $pz;
        }
    }
    my @p = ();
    foreach my $u (@{$users}) {
        my $name = $u->{NAME_ZEICHEN};
        if ($u->{AUSSAGE}) {
            push(@p, { name => $name, online => int($u->{ONLINE}), aussage => 1,
                       weg => ($u->{WEG} ne '' ? $u->{WEG} : 'keiner') });
            next;
        }
        my $v = $vorher{mqtt_topic_name($name)};
        my $online = (ref($v) eq 'HASH' && defined $v->{online} && "$v->{online}" =~ /^-?[01]$/)
                   ? int($v->{online}) : -1;
        my $weg = (ref($v) eq 'HASH' && defined $v->{weg}) ? $v->{weg} : 'keiner';
        push(@p, { name => $name, online => $online, aussage => 0, weg => $weg });
    }
    my $daten = {
        ts       => time(),
        ok       => int($ok),
        zaehler  => int($zaehler),
        fehler   => $fehler,
        weg      => ($udp_enable ? 'udp' : 'mqtt'),
        personen => \@p,
    };
    my $js = eval { JSON->new->canonical(1)->pretty(1)->encode($daten) };
    # json_encode gibt bei ungueltigem UTF-8 nichts Brauchbares zurueck -
    # dann wuerde eine leere Datei geschrieben und Erfolg gemeldet.
    if (!defined $js || $js eq '') {
        LOGERR "Zustandsabbild liess sich nicht erzeugen.";
        return 0;
    }
    mkdir($lbpdatadir) if (!-d $lbpdatadir);
    my $ziel = "$lbpdatadir/zustand.json";
    my $tmp = "$ziel.tmp.$$";
    if (!open(my $fh, '>', $tmp)) {
        LOGERR "Zustandsabbild nicht schreibbar: $tmp";
        return 0;
    } else {
        print $fh $js;
        close($fh);
    }
    chmod(0644, $tmp);
    if (!rename($tmp, $ziel)) {
        LOGERR "Zustandsabbild liess sich nicht umbenennen: $tmp";
        unlink($tmp);
        return 0;
    }
    return 1;
}

# listener_pid() und listener_bereit() sind mit dem Listener entfallen (3.2.15,
# Gruppe 14, E9). Ob ein Rest der Vorfassung laeuft, prueft der Reiter Test.

# E7 (Gruppe 14): die Modusregel - -1 keine Suche, 0 beides, 1 nur Fritz!Box,
# 2 nur Scan. ZWEI Kopien EINER Regel: hier und in mqtt_abraeumen.pl (--status);
# der Reiter Test vergleicht beide Bloecke zwischen den Marken.
# MODUSREGEL-ANFANG
sub modus_aus_cfg
{
    my ($f, $a) = @_;
    $f = (defined $f && "$f" eq '1') ? 1 : 0;
    $a = (defined $a && "$a" eq '1') ? 1 : 0;
    return 0 if ($f && $a);
    return 1 if ($f);
    return 2 if ($a);
    return -1;
}
# MODUSREGEL-ENDE

# W1 + E2 (Gruppe 14): alle serviceList->service eines tr64desc-Baums - Wurzel,
# deviceList->device[*] und deren Kinder. Liste oder einzelner Hash, beides
# (mit ForceArray ist es immer eine Liste; ohne waere ein einzelnes Kind ein Hash).
# Tiefe begrenzt: ein fremdes Geraet unter fritz.box darf keine Endlosschleife bauen.
sub dienste_sammeln
{
    my ($k, $tiefe) = @_;
    return () if ($tiefe > 8);
    my @aus = ();
    if (ref($k) eq 'ARRAY') {
        push(@aus, dienste_sammeln($_, $tiefe + 1)) foreach (@{$k});
        return @aus;
    }
    return () if (ref($k) ne 'HASH');
    if (ref($k->{serviceList}) eq 'HASH') {
        my $s = $k->{serviceList}->{service};
        push(@aus, ref($s) eq 'ARRAY' ? @{$s} : (ref($s) eq 'HASH' ? ($s) : ()));
    }
    push(@aus, dienste_sammeln($k->{device}, $tiefe + 1)) if (exists $k->{device});
    push(@aus, dienste_sammeln($k->{deviceList}, $tiefe + 1)) if (exists $k->{deviceList});
    return @aus;
}

# V1 (Gruppe 14, E18): ein UDP-Weckpaket an 5353 (mDNS) vor arping/ping - nur
# mit WECKPAKET=1 und nur an eine bekannte IPv4. Inhalt eine gueltige
# DNS-SD-Anfrage: Kopf 12 Byte (QDCOUNT 1), Frage "_services._dns-sd._udp.local"
# PTR (12), Klasse IN mit QU-Bit (0x8001). Danach 0,3 s Zeit zum Aufwachen.
# 62078 ist TCP (iOS-Lockdown) und entfaellt (Pruefbericht). Kein sudo, kein
# neues Paket. Ob es hilft, misst geraet_messung.sh (Abschnitt weckpaket).
sub weckpaket
{
    my ($ip) = @_;
    return 0 if ("$weckpaket" ne '1');
    return 0 if (adresse_art($ip) ne 'ip4');
    my $name = '';
    foreach my $teil ('_services', '_dns-sd', '_udp', 'local') {
        $name .= chr(length($teil)) . $teil;
    }
    my $paket = pack('n6', 0, 0, 1, 0, 0, 0) . $name . chr(0) . pack('nn', 12, 0x8001);
    my $sock = IO::Socket::INET->new(Proto => 'udp', PeerAddr => $ip, PeerPort => 5353);
    if (!$sock) {
        LOGDEB "Weckpaket an $ip:5353 nicht moeglich: $!";
        return 0;
    }
    $sock->send($paket);
    $sock->close();
    LOGDEB "Weckpaket an $ip:5353";
    select(undef, undef, undef, 0.3);
    return 1;
}

# O3: eine MAC-Adresse mit Bindestrichen (Schreibweise von ipconfig /all).
sub mac_mit_strich
{
    my ($a) = @_;
    return (defined $a && $a =~ /^([0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2}$/) ? 1 : 0;
}

# C3: die bis 3.2.9 gesendeten Umlautthemen (wifi_ng/J_rgen) bekommen einmal
# "-" retained - aber nur, wenn dort noch ein anderer Wert zurueckbehalten
# liegt, und mit Nachlesen beim Broker (bin/mqtt_abraeumen.pl). Bestaetigte
# Themen werden in data/plugins/<ordner>/umstieg_erledigt.txt vorgemerkt und
# nicht wieder gefragt; nach einem Update (der Datenordner ist dann leer) wird
# einmal nachgesehen.
sub umstieg_abraeumen
{
    my (@themen) = @_;
    my $merk = "$lbpdatadir/umstieg_erledigt.txt";
    my %erledigt = ();
    if (open(my $fh, '<:raw', $merk)) {
        while (my $z = <$fh>) {
            chomp($z);
            $erledigt{$z} = 1 if ($z ne '');
        }
        close($fh);
    }
    my @offen = grep { !$erledigt{$_} } @themen;
    return if (!@offen);
    my $helfer = "$lbpbindir/mqtt_abraeumen.pl";
    if (!-f $helfer) {
        LOGWARN "Umstieg der Umlautthemen: $helfer fehlt - nichts abgeraeumt.";
        return;
    }
    my ($rc, $out, $err) = lauf($^X, $helfer, '--strich-wenn-da', @offen);
    my $code = $rc >> 8;
    foreach my $z (split(/\n/, $out)) {
        LOGINF "Umstieg Umlautthema: $z";
    }
    if ($rc == 0) {
        if (open(my $fh, '>>:raw', $merk)) {
            print $fh "$_\n" foreach (@offen);
            close($fh);
        }
        LOGOK "Umstieg der Umlautthemen beim Broker bestaetigt: " . join(', ', @offen);
    } else {
        chomp($err);
        LOGWARN "Umstieg der Umlautthemen nicht bestaetigt (Rueckgabe $code) - der naechste "
              . "Lauf versucht es erneut. $err";
    }
}

# Das Protokoll kappen.
#
# log/plugins liegt auf einer Ramdisk. Bei Loglevel 7 schreibt dieses Skript
# die vollstaendige Ausgabe jedes arping-Aufrufs mit - alle drei Minuten.
# Ueber die Grenze hinaus bleiben die letzten 200 Zeilen stehen; das genuegt,
# um den letzten Lauf nachzulesen, und ist die einzige Zahl, die nicht aus
# der Konfiguration kommt.
sub log_kappen
{
    my ($max_kb) = @_;
    $max_kb = 500 if (!defined $max_kb || $max_kb !~ /^[0-9]+$/ || $max_kb < 50);
    my $f = eval { $log->filename() };
    return if (!defined $f || $f eq '' || !-f $f);
    my $gr = -s $f;
    return if (!defined $gr || $gr <= $max_kb * 1024);

    my $fh;
    return if (!open($fh, '<', $f));
    my @zeilen = <$fh>;
    close($fh);
    return if (scalar(@zeilen) <= 200);
    my @behalten = @zeilen[-200 .. -1];

    my $tmp = "$f.tmp.$$";
    return if (!open($fh, '>', $tmp));
    print $fh "; gekuerzt am " . scalar(localtime()) . " - die Datei war "
            . int($gr / 1024) . " kB gross, die letzten 200 Zeilen sind geblieben.\n";
    print $fh @behalten;
    close($fh);
    if (!rename($tmp, $f)) { unlink($tmp); }
}

sub lox_die
{
    my ($grund) = @_;
    LOGCRIT $grund;
    LOGEND "Abgebrochen.";
    exit 1;
}
