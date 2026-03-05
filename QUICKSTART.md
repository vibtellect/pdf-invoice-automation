# Quick Start (5 Minuten)

Schnellste Route vom Checkout zum ersten Test.

## 1. Repository klonen

```bash
git clone https://github.com/vibtellect/pdf-invoice-automation.git
cd pdf-invoice-automation
```

## 2. Setup

```bash
make setup
```

Dies erstellt `.env` aus `.env.example`.

## 3. AWS Credentials eintragen

```bash
# .env öffnen und folgende Werte eintragen:
nano .env

# Benötigt:
# AWS_ACCESS_KEY_ID=AKIA...
# AWS_SECRET_ACCESS_KEY=...
# AWS_REGION=eu-central-1
```

**Woher bekomme ich die Keys?**

1. AWS Console → IAM → Users → Create User (z.B. `n8n-automation`)
2. Permissions: Use policy from `iam/n8n-automation-policy.json`
3. Create access key → **Copy to `.env`**

**Optional: Bedrock aktivieren?**

- AWS Console → Bedrock → Model Access
- Enable: Claude 3.5 Sonnet v2 (eu-central-1)

## 4. Container starten

```bash
make up
```

**Wartet ~30 Sekunden bis n8n bereit ist.**

## 5. Health Check

```bash
make smoke
```

Erwartung: `OK - n8n UI erreichbar auf http://localhost:5678`

## 6. Workflow importieren

```bash
make import
```

Dies öffnet den Browser. Alternativ manuell:

- Gehe zu: http://localhost:5678
- Menu: **Workflows** → **Import from File**
- Wähle: `workflows/pdf-invoice-processing.json`
- Speichern & Aktivieren (Play-Button)

## 7. Erste Demo

```bash
curl -X POST http://localhost:5678/webhook/invoice-processing \
  -F "file=@demo-rechnungen/rechnung-it-dienstleistung.pdf"
```

Erwartung: JSON mit strukturierten Rechnungsdaten

```json
{
  "rechnungsnummer": "RE-...",
  "datum": "2026-...",
  "bruttosumme": 16428.00,
  ...
}
```

## 8. Logs ansehen

```bash
make logs
```

Strg+C zum Beenden.

## 9. Stop

```bash
make down
```

---

## Fehlerbehandlung

### Problem: Port 5678 schon in Verwendung

```bash
lsof -i :5678
kill -9 <PID>

# Oder Port wechseln:
# docker-compose.yml ändern: ports: - "5679:5678"
```

### Problem: "AWS credentials invalid"

- Prüfe `.env`: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY richtig?
- Keys in AWS Console prüfen (not deleted/suspended)
- Region `eu-central-1` gesetzt?

### Problem: Bedrock Model not found

- AWS Console → Bedrock → Model Access
- "Claude 3.5 Sonnet v2" aktivieren (in eu-central-1)

### Problem: Textract timeout

```bash
# Workflow-Log prüfen
make logs | grep -i textract

# S3 Bucket prüfen
aws s3 ls --region eu-central-1 | grep pdf-invoice
```

---

## Weitere Kommandos

```bash
# Alle Targets anzeigen
make help

# nur n8n Logs
make logs | grep n8n

# Container Status
docker compose ps

# Container neustarten
docker compose restart n8n

# Volume löschen (⚠️ Daten weg!)
docker volume rm pdf-invoice-automation_n8n_data
```

---

## Nächste Schritte

1. **Customisieren:** Prompt in `prompts/invoice-parser-prompt.txt` anpassen
2. **Erweitern:** Eigene Positionen-Felder hinzufügen
3. **Integrieren:** Webhook an dein ERP/FiBu-System
4. **Production:** DEPLOYMENT.md lesen

---

## Support

- Fehler? Siehe README.md → "Logs & Debugging"
- Fragen? https://bojatschkin.de
- Blog: https://bojatschkin.de/blog/pdf-rechnungen-automatisieren

---

**⏱️ Gesamtdauer:** ~10 Minuten (inkl. Download + Setup)
