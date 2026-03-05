# Demo-Rechnungen für PDF-Rechnungsverarbeitung

Dieser Ordner enthält 3 realistische Beispiel-Rechnungen zum Testen des Workflows.

## Dateien

| Datei | Typ | Format | Positionen | Bruttobetrag |
|---|---|---|---|---|
| `rechnung-it-dienstleistung.pdf` | IT-Services | PDF (gescannt) | 5 | 16.428,00 EUR |
| `rechnung-bueroausstattung.pdf` | Waren | PDF | 4 | 1.583,92 EUR |
| `rechnung-saas-lizenz.pdf` | SaaS/Abonnements | PDF | 4 | 4.902,00 EUR |
| `rechnung-beratungshonorar.txt` | Beratung | TXT (OCR-Simulation) | 2 | 3.800,00 EUR |
| `rechnung-cloud-infrastruktur.txt` | Infrastructure | TXT (OCR-Simulation) | 3 | 12.456,00 EUR |

## Quick Test

```bash
# Alle Rechnungen in Sequenz testen
for file in demo-rechnungen/*.pdf; do
  echo "Processing: $file"
  curl -X POST http://localhost:5678/webhook/invoice-processing \
    -F "file=@$file"
  echo ""
done
```

## Rechnungs-Merkmale

### rechnung-it-dienstleistung.pdf
- **Lieferant:** IT-Consulting GmbH, München
- **Format:** Mehrseitig (2 Seiten)
- **Besonderheiten:** Komplexe Tabelle mit Nebenleistungen, mehrere MwSt-Sätze
- **OCR-Difficulty:** Mittel (typisch gescannte Rechnungen)

### rechnung-bueroausstattung.pdf
- **Lieferant:** OFFICE SOLUTIONS AG
- **Format:** 1 Seite
- **Besonderheiten:** Standardformat, eindeutige Positionen
- **OCR-Difficulty:** Leicht (hochwertige Rechnungen)

### rechnung-saas-lizenz.pdf
- **Lieferant:** CloudSoftware Inc.
- **Format:** 1 Seite
- **Besonderheiten:** Abonnement-Positionen, englische Währungen
- **OCR-Difficulty:** Leicht (digital generierte PDFs)

### rechnung-beratungshonorar.txt & rechnung-cloud-infrastruktur.txt
- **Format:** Reine Textdateien (simulieren fehlgeschlagene OCR)
- **Verwendung:** Testing ohne PDF-Parser
- **Struktur:** Textbasierte Rechnungsdaten

## Expected Output-Schema

Alle Rechnungen sollten dieses JSON-Schema zurückgeben:

```json
{
  "rechnungsnummer": "string",
  "datum": "YYYY-MM-DD",
  "lieferant": {
    "name": "string",
    "adresse": "string | null"
  },
  "kunde": {
    "name": "string | null"
  },
  "positionen": [
    {
      "bezeichnung": "string",
      "menge": "number",
      "einzelpreis": "number",
      "gesamtpreis": "number"
    }
  ],
  "nettosumme": "number",
  "mwst_satz": "number",
  "mwst": "number",
  "bruttosumme": "number",
  "waehrung": "EUR"
}
```

## Performance-Benchmarks

Mit lokalen Credentials (eu-central-1):

| Rechnung | OCR Time | AI Parsing | Total |
|---|---|---|---|
| rechnung-it-dienstleistung.pdf | ~1.2s | ~0.8s | ~2.0s |
| rechnung-bueroausstattung.pdf | ~0.8s | ~0.6s | ~1.4s |
| rechnung-saas-lizenz.pdf | ~0.9s | ~0.7s | ~1.6s |

## Kosten pro Verarbeitung

| Service | Kosten |
|---|---|
| Textract (1-2 Seiten) | ~$0.0015 - $0.003 |
| Bedrock Claude (100-200 Tokens) | ~$0.003 - $0.01 |
| **Total pro Rechnung** | **~$0.01** |

100 Rechnungen/Monat = ca. 1 USD AWS Kosten.

## Erstellung eigener Test-Rechnungen

### Variante 1: PDF-Vorlagen verwenden
```bash
# LibreOffice/InDesign Template erstellen
# Positionen mit unterschiedlichen Formats testen
# Als PDF exportieren
```

### Variante 2: Von echten Rechnungen anonymisieren
```bash
# Echte Kundendaten entfernen
# Nummern und Namen ändern
# PDF speichern
```

### Variante 3: OCR-Schwierigkeiten testen
```bash
# Original PDF → farbig scannen → PDF speichern
# Test auf Textract-Handling
```

## Fehlerhafte Rechnungen testen

Um Error-Handling zu prüfen:

1. **Leere PDF:** PDF mit nur Bildern (kein OCR)
2. **Ungültige Zahlen:** "ca. 1000 EUR" statt "1000,00 EUR"
3. **Fehlende Felder:** Rechnung ohne Lieferantendaten
4. **Encoding-Probleme:** Umlaute falsch dargestellt

Der Workflow sollte graceful fehlschlagen mit aussagekräftigen Error-Messages.

---

**Hinweis:** Diese Demo-Rechnungen sind anonymisierte Muster, keine echten Geschäftsdaten.
