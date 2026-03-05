.PHONY: setup up down logs smoke import help

help:
	@echo "PDF-Rechnungsverarbeitung mit KI - Makefile"
	@echo ""
	@echo "Verfuegbare Targets:"
	@echo "  make setup       Erstelle .env aus .env.example"
	@echo "  make up          Starte n8n Container"
	@echo "  make down        Stoppe n8n Container"
	@echo "  make logs        Zeige Container Logs (live)"
	@echo "  make smoke       Health Check - pruefe ob n8n erreichbar ist"
	@echo "  make import      Oeffne n8n UI zum manuellen Workflow Import"
	@echo "  make help        Diese Hilfe"

setup:
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo "[setup] .env wurde aus .env.example erstellt."; \
		echo "[setup] Bitte AWS Credentials in .env eintragen:"; \
		echo "[setup]   - AWS_ACCESS_KEY_ID"; \
		echo "[setup]   - AWS_SECRET_ACCESS_KEY"; \
		echo "[setup]   - AWS_REGION (default: eu-central-1)"; \
	else \
		echo "[setup] .env existiert bereits. Abgebrochen."; \
	fi

up:
	@echo "[up] Starte n8n Container..."
	docker compose up -d
	@echo "[up] n8n startet. Bitte warten auf Port 5678..."
	@sleep 3
	@make smoke || true

down:
	@echo "[down] Stoppe n8n Container..."
	docker compose down
	@echo "[down] Container gestoppt."

logs:
	docker compose logs -f

smoke:
	@echo "[smoke] Pruefe n8n Health auf Port 5678..."
	@if curl -fsS http://localhost:5678/health >/dev/null 2>&1; then \
		echo "[smoke] OK - n8n UI erreichbar auf http://localhost:5678"; \
	else \
		echo "[smoke] WARNUNG - n8n antwortet noch nicht. Container starten mit 'make up'"; \
	fi

import:
	@echo "[import] Oeffne n8n UI..."
	@echo "[import] URL: http://localhost:5678"
	@echo "[import] Schritte:"
	@echo "[import]   1. Workflows -> Import from File"
	@echo "[import]   2. Waehle: workflows/pdf-invoice-processing.json"
	@echo "[import]   3. Konfiguriere AWS Credentials in den AWS-Nodes"
	@echo "[import]   4. Aktiviere den Workflow"
	@if command -v xdg-open > /dev/null; then \
		xdg-open http://localhost:5678; \
	elif command -v open > /dev/null; then \
		open http://localhost:5678; \
	else \
		echo "[import] Bitte manuell oeffnen: http://localhost:5678"; \
	fi
