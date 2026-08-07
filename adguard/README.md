# Joyn + AdGuard Home

Joyn erkennt aggressive DNS-Filter oft als Adblocker und bricht den Stream ab. Die Allowlist in `joyn-allowlist.txt` gibt die Domains frei, die Playback, Fortschritt und Player-Start brauchen.

## Sofort-Fix (empfohlen)

1. Öffne [adguard.velko-design.de](https://adguard.velko-design.de) und melde dich an.
2. Gehe zu **Filter → Benutzerdefinierte Filterregeln**.
3. Füge den Inhalt von [`joyn-allowlist.txt`](./joyn-allowlist.txt) ein (oder mindestens diese Zeilen):

```text
@@||joyn.de^$important
@@||yospace.com^$important
@@||heartbeats.prd.data.s.joyn.de^$important
@@||ad-client.mediafe-prd.s.joyn.de^$important
@@||hybrid-prd.ad-prd.s.joyn.de^$important
@@||route71.net^$important
@@||sqrt-5041.de^$important
@@||71i.de^$important
@@||joyn-vod-prd.akamaized.net^$important
@@||usercentrics.eu^$important
@@||script.ioam.de^$important
```

4. Speichern.
5. Optional: Gerät kurz vom WLAN/DNS trennen und neu verbinden (oder DNS-Cache leeren).
6. Joyn neu laden und Stream starten.

## Als Allowlist-URL einbinden

Unter **Filter → DNS-Freigabelisten → Freigabeliste hinzufügen** die Raw-URL dieser Datei aus dem Repo eintragen (nach Merge auf `main`).

## Wenn es weiter hakt

1. In AdGuard unter **Abfragelog** nach `joyn`, `yospace`, `route71`, `sqrt-5041` suchen.
2. Blockierte Einträge mit **Entsperren** freigeben.
3. Falls zusätzlich die **AdGuard Browser-Erweiterung** läuft: für `joyn.de` die Filterung deaktivieren (Website-Ausnahmen). DNS allein hilft nicht bei JS-Erkennung im Browser.

Hinweis: Joyn nutzt serverseitige Werbung (Yospace). Manche Ad-Domains müssen erlaubt bleiben, sonst startet der Player nicht — vollständig werbefrei streamen ist damit oft nicht möglich.
