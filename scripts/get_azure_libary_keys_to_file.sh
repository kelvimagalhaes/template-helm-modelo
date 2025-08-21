#!/bin/bash

LIBRARY_NAME=$1
PERSONAL_TOKEN_AZURE_DEVOPS=$2
AZ_ORGANIZATION=$3
AZ_PROJECT=$4
SPACING="${5:-0}"

SPACING() {
  local n="${1:-0}"
  printf '%*s' "$n" ''
}

echo "📌 Parâmetros recebidos:"
echo "  - Library Name: $LIBRARY_NAME"
echo "  - Organization: $AZ_ORGANIZATION"
echo "  - Project: $AZ_PROJECT"
echo "  - Spacing: '$SPACING'"

if [[ -z "$LIBRARY_NAME"  || -z "$PERSONAL_TOKEN_AZURE_DEVOPS" || -z "$AZ_ORGANIZATION" || -z "$AZ_PROJECT" ]]; then
    echo "Erro: Todos os parâmetros obrigatórios devem ser informados."
    exit 1
fi

RED="\e[31m"
GREEN="\e[32m"
BLUE="\e[34m"
YELLOW="\e[33m"

# Busca o ID do Variable Group
LIBRARY_ID=$(curl -s -u :$PERSONAL_TOKEN_AZURE_DEVOPS \
  "https://dev.azure.com/$AZ_ORGANIZATION/$AZ_PROJECT/_apis/distributedtask/variablegroups?api-version=7.1-preview.2" \
  | jq -r --arg NAME "$LIBRARY_NAME" '.value[] | select(.name==$NAME) | .id')
echo "ID da Library: $LIBRARY_ID"

# Obtém as variáveis da biblioteca
JSON_VARS=$(curl -s -u :$PERSONAL_TOKEN_AZURE_DEVOPS \
  "https://dev.azure.com/$AZ_ORGANIZATION/$AZ_PROJECT/_apis/distributedtask/variablegroups/$LIBRARY_ID" \
  | jq -r '.variables')

OUTPUT_FILE="${LIBRARY_NAME}.vars"
OUTPUT_KEYS_FILE="${LIBRARY_NAME}.keys"

# Extrai todas as chaves do JSON e escreve no formato KEY: ${KEY} com espaçamento
echo "$JSON_VARS" | jq -r 'keys[]' | while read -r key; do
  echo "$(SPACING $SPACING)- key: ${key}" >> "$OUTPUT_FILE"
  echo "$(SPACING $SPACING)  value: \"\${${key}}\"" >> "$OUTPUT_FILE"
done
# Apenas secrets no .keys
echo "$JSON_VARS" | jq -r 'to_entries[] | select(.value.isSecret == true) | .key' >> "$OUTPUT_KEYS_FILE"


echo "Arquivo gerado : $OUTPUT_FILE"
echo "Caminho absoluto: $(realpath "$OUTPUT_FILE")"