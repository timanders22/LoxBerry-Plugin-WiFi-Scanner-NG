<?php
/* Angaben fuer den Healthcheck (bin/healthcheck, gesund.php). */
return array(
    'name' => 'WiFi Scanner NG',
    'bibliothek' => 'html/ws_lib.php',
    'lage' => 'ws_gesund_lage',
    'takt' => array('cron.01min'),
    'konfig' => array('wifi_scanner.cfg' => '.backup.wifi_scanner.cfg'),
);
