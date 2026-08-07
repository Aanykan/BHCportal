# Joyn + AdGuard Home (Magenta TV)

Joyn zeigt auf Magenta TV „Adblocker deaktivieren“, wenn DNS-Filter Werbe-/Mess-Domains blockieren. Joyn prüft gezielt Domains wie DoubleClick, Google Syndication, Amazon Ads — Allowlists allein reichen oft nicht dauerhaft.

## Magenta TV: zuverlässiger Fix (empfohlen)

**Filterung nur für die Magenta-TV-Box ausschalten** — Rest des Netzes bleibt gefiltert.

### Per UI

1. Joyn auf Magenta TV starten, bis die Fehlermeldung kommt  
2. AdGuard → **Abfragelog** → Client der Magenta-Box notieren (IP)  
3. **Einstellungen → Client-Einstellungen → Client hinzufügen**  
   - Name: `Magenta TV`  
   - IP (oder MAC) der Box  
   - **Globale Einstellungen verwenden: aus**  
   - **Filterung verwenden: aus**  
4. Speichern  
5. Magenta TV neu starten, Joyn erneut öffnen  

### Per Skript

```bash
cd adguard
export AGH_URL="https://adguard.velko-design.de"
export AGH_USER="admin"
export AGH_PASS='DEIN_PASSWORT'
chmod +x scripts/*.sh

./scripts/disable-filtering-for-client.sh --list
./scripts/disable-filtering-for-client.sh --ip 192.168.X.Y --name "Magenta TV"
```

## Zusätzlich: Joyn-Allowlist (für andere Geräte)

Wenn Handy/Browser Joyn nutzen sollen, ohne die Filter komplett auszuschalten:

### DNS-Freigabeliste

**Filter → DNS-Freigabelisten → hinzufügen**

```text
https://raw.githubusercontent.com/Aanykan/BHCportal/cursor/joyn-adguard-allowlist-b1de/adguard/joyn-allowlist.txt
```

v1.2 enthält Anti-Adblock-Probe-Domains (`doubleclick.net`, `googlesyndication.com`, `amazon-adsystem.com`, `yieldlab.net`, …).

### Oder API-Merge

```bash
./scripts/apply-joyn-allowlist.sh
./scripts/check-joyn-hosts.sh
```

## Schnell-Check im Abfragelog

Während die Joyn-Meldung auf Magenta TV steht, im Log nach **blockiert** filtern für diesen Client. Typische Treffer:

- `doubleclick.net` / `googlesyndication.com`
- `amazon-adsystem.com` / `flashtalking.com` / `yieldlab.net`
- `yospace.com` / `*.ad-prd.s.joyn.de` / `route71.net`
- `usercentrics.eu` / `script.ioam.de`

→ **Entsperren**, oder besser Client-Filter aus (oben).

## Grenzen

Joyn FREE braucht Werbung. DNS-Blocking dieser Domains = Sperre. Auf Magenta TV ist **Client ohne Filter** die stabile Lösung; komplett werbefreies Joyn FREE ist damit nicht realistisch.
