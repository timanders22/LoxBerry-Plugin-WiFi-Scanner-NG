<?php
/** Schaubild der Linie: was gezeigt und bedient wird. Zeichnen, Pruefen und Senden macht schaubild.php. */
if (!function_exists('ws_config_read')) {
    $ws_sb_dir = basename(dirname(__DIR__)) === 'plugins' ? dirname(__DIR__, 3) . '/html/plugins/' . basename(__DIR__) : dirname(__DIR__) . '/html';
    require_once $ws_sb_dir . '/ws_lib.php';
}
if (PHP_SAPI !== 'cli' && realpath((string) $_SERVER['SCRIPT_FILENAME']) === realpath(__FILE__)) { http_response_code(403); exit; }

if (!function_exists('ws_schaubild')) {

function ws_schaubild()
{
    $c = ws_config_read(false);
    $z = ws_zustand_lesen();
    $frisch = ws_zustand_frisch($c, $z);
    $je = array();
    foreach ($z['personen'] as $p) { if (is_array($p) && isset($p['name']) && is_string($p['name'])) { $je[ws_topic_name($p['name'])] = $p; } }
    $personen = array();
    $da = 0;
    foreach (ws_users($c) as $u) {
        $p = isset($je[ws_topic_name($u['name'])]) ? $je[ws_topic_name($u['name'])] : null;
        $ist = $p !== null && isset($p['online']) ? (int) $p['online'] : -1;
        $gilt = $frisch && $ist >= 0 && !empty($p['aussage']);
        $da += $gilt && $ist === 1 ? 1 : 0;
        $wort = $ist === 1 ? ws_t('BILD.DA') : ($ist === 0 ? ws_t('BILD.WEG') : '');
        $weg = $ist === 1 && isset($p['weg']) && is_string($p['weg']) ? ws_schaubild_weg($p['weg']) : '';
        list($adressen) = ws_adressen_zerlegen($u['macs']);
        $personen[] = array('name' => $u['name'], 'lage' => $gilt ? ($ist === 1 ? 'an' : 'aus') : 'weg',
            'text' => $gilt ? $wort : ($wort === '' ? ws_t('BILD.OHNE') : sprintf(ws_t('BILD.OHNE_ZULETZT'), $wort)),
            'werte' => array_merge($weg !== '' ? array(array(ws_t('BILD.GEFUNDEN'), $weg)) : array(), array(array(ws_t('BILD.ADRESSEN'), (string) count($adressen)))));
    }
    $ein = ws_cfg($c, 'BASE.ENABLED', '0') === '1';
    $modus = ws_modus(ws_cfg($c, 'BASE.FRITZBOX_ENABLE', '0'), ws_cfg($c, 'BASE.ACTIVE_SCAN', '0'));
    $wege = array(0 => 'beides', 1 => 'fritzbox', 2 => 'ping');
    $takt = (string) ws_cfg($c, 'BASE.CRON', '3');
    if ($z['ts'] <= 0) { $lage = array($ein ? 'weg' : 'aus', ws_t('BILD.NIE')); }
    elseif ($z['ok'] === 0) { $lage = array('fehler', $z['fehler'] !== '' ? $z['fehler'] : ws_t('BILD.GESTOERT')); }
    elseif (!$ein) { $lage = array('aus', ws_t('BILD.SUCHE_AUS')); }
    else { $lage = $frisch ? array('an', ws_t('BILD.SUCHE_OK')) : array('warn', sprintf(ws_t('BILD.SUCHE_ALT'), (int) (ws_frist_sekunden($c) / 60))); }
    $suche = array('name' => ws_t('BILD.SUCHE'), 'lage' => $lage[0], 'text' => $lage[1],
        'werte' => array(array(ws_t('BILD.SUCHWEG'), $modus >= 0 ? ws_t('BILD.W_' . strtoupper($wege[$modus])) : ws_t('BILD.KEIN_WEG')),
                         array(ws_t('BILD.LETZTER'), $z['ts'] > 0 ? date('d.m. H:i', $z['ts']) : '–'),
                         array(ws_t('BILD.ANZAHL'), $frisch && $personen ? sprintf(ws_t('BILD.VON'), $da, count($personen)) : '–')));
    $teile = array(
        array('art' => 'karten', 'id' => 'personen', 'titel' => ws_t('BILD.T_PERSONEN'), 'text' => ws_t('BILD.X_PERSONEN'), 'karten' => $personen, 'leer' => ws_t('BILD.LEER_PERSONEN')),
        array('art' => 'karten', 'id' => 'suche', 'titel' => ws_t('BILD.T_SUCHE'), 'text' => ws_t('BILD.X_SUCHE'), 'karten' => array($suche)));
    $minuten = array();
    foreach (ws_takte() as $m) { $minuten[$m] = sprintf(ws_t('BILD.MINUTEN'), (int) $m); }
    $regler = array(
        array('id' => 'scan', 'name' => ws_t('BILD.R_SCAN'), 'befehl' => 'scan', 'wert' => 'jetzt', 'rueckmeldung' => false, 'hilfe' => ws_t('BILD.H_SCAN'),
            'werte' => array('jetzt' => ws_t('BILD.W_EINGESTELLT'), 'beides' => ws_t('BILD.W_BEIDES'), 'fritzbox' => ws_t('BILD.W_FRITZBOX'), 'ping' => ws_t('BILD.W_PING'))),
        array('id' => 'suche', 'name' => ws_t('BILD.R_SUCHE'), 'befehl' => 'suche', 'wert' => $ein ? '1' : '0', 'frage' => ws_t($ein ? 'BILD.F_AUS' : 'BILD.F_EIN'), 'http' => ws_schaubild_adresse('enable', $c)),
        array('id' => 'takt', 'name' => ws_t('BILD.R_TAKT'), 'befehl' => 'takt', 'wert' => $takt, 'werte' => $minuten, 'http' => ws_schaubild_adresse('interval', $c), 'hilfe' => ws_t('BILD.H_TAKT')),
        array('id' => 'modus', 'name' => ws_t('BILD.SUCHWEG'), 'befehl' => 'modus', 'wert' => $modus >= 0 ? $wege[$modus] : null,
            'werte' => array('beides' => ws_t('BILD.W_BEIDES'), 'fritzbox' => ws_t('BILD.W_FRITZBOX'), 'ping' => ws_t('BILD.W_PING'))));
    return array('stand' => $z['ts'] > 0 ? $z['ts'] : null, 'alt_ab' => ws_frist_sekunden($c), 'teile' => $teile, 'regler' => $regler);
}

function ws_schaubild_weg($w)
{
    $t = array('fritzbox' => 'BILD.W_FRITZBOX', 'ping' => 'BILD.G_PING', 'arping' => 'BILD.G_ARPING');
    return isset($t[$w]) ? ws_t($t[$w]) : '';
}

function ws_schaubild_adresse($aktion, array $c)
{
    return ws_endpunkt_ein($c) && ws_token($c) !== '' ? 'http://' . ws_host() . ws_endpunkt_pfad(array('aktion' => $aktion), $c) . '&wert={w}' : '';
}

function ws_schaubild_grund($g)
{
    $t = array('AKTUALISIERUNG' => 'BILD.G_UPDATE', 'UPGRADE' => 'BILD.G_UPDATE', 'CHECK_FEHLT' => 'BILD.G_AUFTRAG', 'AUFTRAG_FEHLT' => 'BILD.G_AUFTRAG', 'SCHREIBEN' => 'BILD.F_SPEICHERN', 'KEINE_KONFIG' => 'BILD.F_SPEICHERN');
    return isset($t[$g]) ? ws_t($t[$g]) : $g;
}

function ws_schaubild_speichern($block)
{
    if (ws_upgrade_laeuft()) { return ws_t('BILD.G_UPDATE'); }
    $c = ws_config_read(false);
    if (!$c) { return ws_t('BILD.F_SPEICHERN'); }
    $c['BASE.SCHAUBILD_TAKT'] = (string) $block['takt'];
    $c['BASE.SCHAUBILD_STEUERN'] = (string) $block['steuern'];
    return ws_config_write($c) ? true : ws_t('BILD.F_SPEICHERN');
}

function ws_schaubild_linie()
{
    static $L = null;
    if ($L !== null) { return $L; }
    $L = array(
        't' => 'ws_t',
        'titel' => 'WiFi-Scanner-NG',
        'bild' => 'ws_schaubild',
        'cfg' => function () {
            $c = ws_config_read(false);
            return array('schaubild' => array('takt' => (int) ws_cfg($c, 'BASE.SCHAUBILD_TAKT', '10'), 'steuern' => (int) ws_cfg($c, 'BASE.SCHAUBILD_STEUERN', '0')));
        },
        'speichern' => 'ws_schaubild_speichern',
        'befehle' => function () {
            $f = ws_bin_datei('befehle_zuordnung.php');
            if ($f === '') { return array(); }
            $z = require $f;
            foreach ($z['befehle'] as $b => $e) {
                $tun = $e['tun'];
                $z['befehle'][$b]['tun'] = function ($w, $t) use ($tun) {
                    $r = call_user_func($tun, $w, $t);
                    return !empty($r[0]) ? $r : array(false, ws_schaubild_grund((string) $r[1]));
                };
            }
            return $z;
        },
        'sperre' => function ($befehl, $wert) { return ws_upgrade_laeuft() ? ws_t('BILD.G_UPDATE') : ''; },
    );
    return $L;
}

}
return ws_schaubild_linie();
