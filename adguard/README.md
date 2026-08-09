# Streaming + AdGuard Home (Joyn & Paramount+)

Wenn AdGuard aus ist, gehen Joyn und Paramount+ — bestätigt. Ursache sind also DNS-Filter, keine Magenta-TV-Störung.

Beide Apps brauchen Werbe-/Mess-Domains (`doubleclick`, `dai.google.com`, Yospace, …). Block → Stream stirbt oder „Adblocker deaktivieren“.

## Sofort-Fix aus dem Abfragelog (Paramount+ mit Werbung)

Im Log gesperrt durch **AdGuard DNS filter**:

- `saa.paramountplus.com` (Client oft `192.168.2.105` / docker-main)

**Jetzt:** Im Abfragelog auf den gesperrten Eintrag → **Entsperren**  
oder unter **Filter → Benutzerdefinierte Filterregeln** einfügen:

```text
@@||saa.paramountplus.com^$important
@@||paramountplus.com^$important
@@||dai.google.com^$important
@@||pubads.g.doubleclick.net^$important
@@||imasdk.googleapis.com^$important
@@||doubleclick.net^$important
@@||googlesyndication.com^$important
```

Paramount+ **mit Werbung** braucht diese Ad-/DAI-Domains — sonst startet der Stream nicht.

## Magenta TV `192.168.2.135` — stabiler Fix

**Nur für diese Box Filterung aus** (Rest des Netzes bleibt geschützt):

1. AdGuard wieder **aktivieren**
2. **Einstellungen → Client-Einstellungen → Client hinzufügen**
   - Name: `Magenta TV`
   - ID/IP: `192.168.2.135`
   - Globale Einstellungen: **aus**
   - Filterung: **aus**
3. Speichern → Magenta TV neu starten
4. Joyn und Paramount+ testen

Hinweis: Paramount-Traffic kann auch über andere Clients laufen (z. B. `192.168.2.105` docker-main) — dann dort ebenfalls entsperren oder Client-Ausnahme setzen.

Oder per Skript (mit Login):

```bash
export AGH_URL="https://adguard.velko-design.de"
export AGH_USER="admin"
export AGH_PASS='...'
./scripts/disable-filtering-for-client.sh --ip 192.168.2.135 --name "Magenta TV"
```

## Allowlist für andere Geräte (optional)

Datei: [`streaming-allowlist.txt`](./streaming-allowlist.txt) (Joyn + Paramount+)

**Filter → DNS-Freigabelisten → hinzufügen:**

```text
https://raw.githubusercontent.com/Aanykan/BHCportal/cursor/joyn-adguard-allowlist-b1de/adguard/streaming-allowlist.txt
```

Enthält u. a. Paramount+ (`paramountplus.com`, `cbsi.com`, `dai.google.com`, `pubads.g.doubleclick.net`) und Joyn (Yospace, Heartbeats, Probe-Domains).

```bash
ALLOWLIST_FILE=./streaming-allowlist.txt ./scripts/apply-joyn-allowlist.sh
./scripts/check-joyn-hosts.sh
```

## Warum Allowlist allein oft scheitert

Joyn/Paramount+ wechseln Probe-Domains. Auf Magenta TV ist **Client ohne Filter** zuverlässiger als eine immer längere Whitelist.

## Check im Abfragelog

Mit AdGuard an und Stream-Fehler: Log für `192.168.2.135` nach **blockiert** filtern — Treffer mit **Entsperren**, oder Client-Filter aus.
