#!/usr/bin/env bash
set -euo pipefail

# =========================
# argocd_sync.sh
# Requisitos: bash, curl, jq
# Lê ARGOCD_SERVER e ARGOCD_AUTH_TOKEN do ambiente
# Uso: ./argocd_sync.sh <application-name> [--timeout 300] [--prune=false] [--dry-run=false] [--insecure]
# =========================

APP_NAME="${1:-}"
TIMEOUT=300
PRUNE=false
DRYRUN=false
INSECURE=false

shift || true
while [[ $# -gt 0 ]]; do
  case "$1" in
    --timeout)
      TIMEOUT="${2:-300}"; shift 2;;
    --timeout=*)
      TIMEOUT="${1#*=}"; shift;;
    --prune)
      PRUNE="${2:-false}"; shift 2;;
    --prune=*)
      PRUNE="${1#*=}"; shift;;
    --dry-run|--dryrun)
      DRYRUN="${2:-false}"; shift 2;;
    --dry-run=*|--dryrun=*)
      DRYRUN="${1#*=}"; shift;;
    --insecure)
      INSECURE=true; shift;;
    --help|-h)
      echo "Uso: $0 <app> [--timeout N] [--prune true|false] [--dry-run true|false] [--insecure]"; exit 0;;
    *)
      echo "⚠️  Opção desconhecida: $1"; exit 2;;
  esac
done

# ---- validações básicas
if [[ -z "${APP_NAME}" ]]; then
  echo "❌ Uso: $0 <application-name> [--timeout 300] [--prune=false] [--dry-run=false] [--insecure]"
  exit 2
fi

if [[ -z "${ARGOCD_SERVER:-}" ]]; then
  echo "❌ VAR não definida: ARGOCD_SERVER (ex.: https://argocd.app.inovvati.corp)"
  exit 2
fi

if [[ -z "${ARGOCD_AUTH_TOKEN:-}" ]]; then
  echo "❌ VAR não definida: ARGOCD_AUTH_TOKEN (Bearer token do ArgoCD)"
  exit 2
fi

# ---- deps
for bin in curl jq; do
  command -v "$bin" >/dev/null 2>&1 || { echo "❌ Dependência ausente: $bin"; exit 2; }
end

CURL_K=""
$INSECURE && CURL_K="-k"

echo " Endpoint: ${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}/sync"
echo "  Timeout: ${TIMEOUT}s | prune=${PRUNE} | dryRun=${DRYRUN}"

# ---- teste rápido de conectividade
echo " Testando conectividade..."
if ! curl -sS $CURL_K -I "${ARGOCD_SERVER}" >/dev/null; then
  echo "❌ Não foi possível conectar em ${ARGOCD_SERVER}"
  exit 1
fi

# ---- dispara sync
echo " Disparando sync..."
HTTP_CODE=$(curl -sS $CURL_K -w "%{http_code}" -o /dev/null -X POST \
  -H "Authorization: Bearer ${ARGOCD_AUTH_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{\"revision\":\"\",\"prune\":${PRUNE},\"dryRun\":${DRYRUN}}" \
  "${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}/sync")

if [[ "$HTTP_CODE" != "200" ]]; then
  echo "❌ ArgoCD retornou HTTP ${HTTP_CODE} ao disparar sync"
  exit 1
fi
echo "✅ Sync acionado (HTTP 200). Aguardando ficar Synced/Healthy..."

# ---- polling de status
DEADLINE=$(( $(date +%s) + TIMEOUT ))
SLEEP=5

while true; do
  NOW=$(date +%s)
  if (( NOW > DEADLINE )); then
    echo "❌ Timeout de ${TIMEOUT}s aguardando Synced/Healthy."
    exit 1
  fi

  RESP=$(curl -sS $CURL_K -H "Authorization: Bearer ${ARGOCD_AUTH_TOKEN}" \
    "${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}") || RESP=""

  SYNC=$(echo "$RESP" | jq -r '.status.sync.status // empty')
  HEALTH=$(echo "$RESP" | jq -r '.status.health.status // empty')
  COND_MSG=$(echo "$RESP" | jq -r '.status.conditions[-1].message // empty')

  echo "   → Sync=${SYNC:-?} | Health=${HEALTH:-?}"
  if [[ "$SYNC" == "Synced" && "$HEALTH" == "Healthy" ]]; then
    echo " Aplicação ${APP_NAME} está Synced/Healthy."
    exit 0
  fi

  # se houver erro de condição, mostre (sem abortar imediatamente; deixa tentar até o timeout)
  if [[ -n "$COND_MSG" ]]; then
    echo "    Última condição: $COND_MSG"
  fi

  sleep "$SLEEP"
done
