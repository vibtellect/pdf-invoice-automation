# Beitragen / Contributing

Danke für dein Interesse, diesen PoC zu verbessern!

## Arten von Beiträgen

### 1. Bug Reports
- **Öffne ein Issue** mit Titel `[BUG] <kurze Beschreibung>`
- Beschreibe Schritte zum Reproduzieren
- Logs und Screenshots helfen

### 2. Feature Requests
- **Öffne ein Issue** mit Titel `[FEATURE] <Beschreibung>`
- Erkläre den Use Case
- Beispiel: "Unterschrift-Validierung", "Multi-PDF Batch-Processing"

### 3. Improvements
- **Kleine Verbesserungen:** Pull Request direkt öffnen
- **Große Änderungen:** Erst ein Issue zur Diskussion

## Lokale Entwicklung

```bash
# Repository klonen
git clone https://github.com/vibtellect/pdf-invoice-automation.git
cd pdf-invoice-automation

# Setup
make setup
# → .env ausfüllen mit deinen AWS Credentials

# Container starten
make up

# Teste deine Änderungen
curl -X POST http://localhost:5678/webhook/invoice-processing \
  -F "file=@demo-rechnungen/rechnung-it-dienstleistung.pdf"
```

## Workflow anpassen

### Für die n8n-Workflow-Datei (`workflows/pdf-invoice-processing.json`):

1. Öffne `http://localhost:5678`
2. Importiere die Workflow-Datei
3. Bearbeite Nodes
4. Exporte die aktualisierte Datei
5. Committen mit `git add workflows/pdf-invoice-processing.json`

### Für den Prompt (`prompts/invoice-parser-prompt.txt`):

Der Prompt ist die "Seele" der KI-Strukturierung. Änderungen hier beeinflussen die JSON-Qualität.

**Vor dem Commit testen:**

```bash
# Manuell im Bedrock Playground testen
# AWS Console → Bedrock → Playgrounds → Text
# Prompt + OCR-Text einfügen, Output prüfen
```

## Git-Workflow

```bash
# Feature Branch erstellen
git checkout -b feature/my-feature

# Änderungen committen
git add .
git commit -m "feat: Beschreibung der Änderung"

# Pushen
git push origin feature/my-feature

# Pull Request auf GitHub öffnen
```

## Commit-Nachrichten

Format: `<type>: <description>`

| Type | Beispiel |
|---|---|
| `feat` | `feat: add batch processing for multiple PDFs` |
| `fix` | `fix: handle missing invoice numbers gracefully` |
| `docs` | `docs: clarify AWS setup steps` |
| `refactor` | `refactor: simplify OCR error handling` |
| `test` | `test: add invoice validation tests` |

## Regeln für Änderungen

1. **Keine Breaking Changes** ohne Issue-Diskussion
2. **Backward Compatibility** bewahren (alte Workflows sollten noch laufen)
3. **Dokumentieren** wenn Secrets/Umgebungsvariablen sich ändern
4. **Testen** gegen alle 3 Demo-Rechnungen
5. **Logs prüfen** mit `make logs`

## Code-Style

- **n8n Workflows:** Verwende interne Expressions, nicht Custom-Code wenn möglich
- **Dokumentation:** Auf Deutsch schreiben (Ausnahme: englische Fehlermeldungen)
- **Secrets:** Niemals in Code hardcoden (`.env` oder AWS Secrets Manager)

## Testing-Checkliste

Vor dem Commit:

- [ ] `make up` startet ohne Fehler
- [ ] `make smoke` zeigt OK
- [ ] Workflow mit mindestens einer Demo-Rechnung getestet
- [ ] JSON-Output validierbar
- [ ] Keine sensiblen Daten in Logs sichtbar
- [ ] README bleibt aktuell

## Fragen?

- **Öffne ein GitHub Issue** für Diskussionen
- **Kontakt:** https://bojatschkin.de

---

**Danke für deine Mitarbeit!**
