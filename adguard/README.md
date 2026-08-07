# Joyn + AdGuard Home

Joyn erkennt aggressive DNS-Filter oft als Adblocker und bricht den Stream ab. Die Allowlist gibt Domains frei, die Player-Start, Fortschritt und Anti-Adblock-Checks brauchen.

## Was verbessert wurde (v1.1)

- Breitere Allowlist (CDN, Yospace, Conviva, IVW, Consent, SSA-Domains)
- Bevorzugter Weg: **DNS-Freigabeliste** (überschreibt keine Custom-Rules)
- API-Skripte: Regeln mergen + Host-Check
- Client-Ausnahme für TV/Fire Stick als Fallback
- Klarer Hinweis: komplett werbefrei geht bei Joyn oft nicht (serverseitige Ads)

## Option A — DNS-Freigabeliste (empfohlen)

1. [adguard.velko-design.de](https://adguard.velko-design.de) öffnen
2. **Filter → DNS-Freigabelisten → Freigabeliste hinzufügen**
3. Name: `Joyn Allowlist`
4. URL (Branch, bis Merge auf `main`):

```text
https://raw.githubusercontent.com/Aanykan/BHCportal/cursor/joyn-adguard-allowlist-b1de/adguard/joyn-allowlist.txt
```

Nach Merge auf `main` dieselbe URL mit `/main/` statt Branch-Namen verwenden.

5. Speichern / aktualisieren, Joyn neu laden

## Option B — Custom Rules manuell

**Filter → Benutzerdefinierte Filterregeln** und Inhalt von [`joyn-allowlist.txt`](./joyn-allowlist.txt) einfügen.

## Option C — per API (mit Login)

```bash
cd adguard
export AGH_URL="https://adguard.velko-design.de"
export AGH_USER="admin"
export AGH_PASS='DEIN_PASSWORT'

# Regeln mergen (bestehende Custom-Rules bleiben erhalten)
chmod +x scripts/*.sh
./scripts/apply-joyn-allowlist.sh

# Prüfen, ob kritische Hosts noch blockiert sind
./scripts/check-joyn-hosts.sh
```

Als Freigabeliste statt Merge:

```bash
AGH_MODE=allowlist ./scripts/apply-joyn-allowlist.sh
```

## Option D — nur TV / Fire Stick freigeben

Wenn nur ein Gerät Joyn nutzt und der Rest weiter hart gefiltert werden soll:

1. **Einstellungen → Client-Einstellungen** (oder Clients)
2. Client für TV/Fire Stick anlegen (IP oder MAC)
3. Globale Einstellungen aus, **Filterung deaktivieren** für diesen Client

Damit streamt Joyn zuverlässig; Ads auf dem TV bleiben ggf. sichtbar.

## Wenn es weiter hakt

1. **Abfragelog** nach `joyn`, `yospace`, `route71`, `sqrt-5041`, `71i`, `conviva` filtern → blockierte Einträge **Entsperren**
2. `./scripts/check-joyn-hosts.sh` ausführen und verbleibende Blocker freigeben
3. Browser-Erweiterung AdGuard: Ausnahme für `joyn.de` (JS-Erkennung umgeht DNS)
4. DNS-Cache leeren / Gerät neu verbinden

## Grenzen

Joyn steckt Werbung serverseitig (Yospace/SSA) in den Stream. Manche Ad-Domains **müssen** erlaubt bleiben, sonst startet der Player nicht. Ziel hier ist **Stream funktioniert**, nicht 100 % werbefrei.
