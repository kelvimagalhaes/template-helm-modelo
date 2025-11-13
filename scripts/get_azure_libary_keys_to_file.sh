#!/bin/bash

LIBRARY_NAME=$1
PERSONAL_TOKEN_AZURE_DEVOPS=$2
AZ_ORGANIZATION=$3
AZ_PROJECT=$4
OUTPUT_FILENAME_OVERRIDE="$5"
SPACING_INPUT="${6:-0}"

# Função para imprimir espaçamento
SPACING() {
  local n="${1:-0}"
  printf '%*s' "$n" ''
}

echo "📌 Parâmetros recebidos:"
echo "  - Library Name(s): $LIBRARY_NAME"
echo "  - Organization: $AZ_ORGANIZATION"
echo "  - Project: $AZ_PROJECT"
echo "  - Spacing: '$SPACING_INPUT'"
echo "  - Output filename (optional): ${OUTPUT_FILENAME_OVERRIDE:-<auto>}"

if [[ -z "$LIBRARY_NAME"  || -z "$PERSONAL_TOKEN_AZURE_DEVOPS" || -z "$AZ_ORGANIZATION" || -z "$AZ_PROJECT" ]]; then
    echo "Erro: Todos os parâmetros obrigatórios devem ser informados."
    exit 1
fi

RED="\e[31m"
GREEN="\e[32m"
BLUE="\e[34m"
YELLOW="\e[33m"

# Define arquivo de saída usando apenas a primeira library ou nome customizado (se informado)
IFS=',' read -ra LIBS <<< "$LIBRARY_NAME"
FIRST_LIB_TRIMMED="${LIBS[0]//\ /}"
if [[ -n "$OUTPUT_FILENAME_OVERRIDE" ]]; then
  OUTPUT_FILE="$OUTPUT_FILENAME_OVERRIDE"
else
  OUTPUT_FILE="${FIRST_LIB_TRIMMED}.vars"
fi
: > "$OUTPUT_FILE"  # zera/garante criação do arquivo

# Percorre todas as libraries (split por vírgula)
for LIB in "${LIBS[@]}"; do
  LIB_TRIMMED="${LIB//\ /}" # remove espaços acidentais
  echo "🔎 Buscando Variable Group: $LIB_TRIMMED"

  # Busca o ID do Variable Group
  LIBRARY_ID=$(curl -s -u :$PERSONAL_TOKEN_AZURE_DEVOPS \
    "https://dev.azure.com/$AZ_ORGANIZATION/$AZ_PROJECT/_apis/distributedtask/variablegroups?api-version=7.1-preview.2" \
    | jq -r --arg NAME "$LIB_TRIMMED" '.value[] | select(.name==$NAME) | .id')

  if [[ -z "$LIBRARY_ID" || "$LIBRARY_ID" == "null" ]]; then
    echo -e "${YELLOW}Atenção:${RESET} Library não encontrada: '$LIB_TRIMMED' — ignorando."
    continue
  fi

  echo "ID da Library '$LIB_TRIMMED': $LIBRARY_ID"

  # Obtém as variáveis da biblioteca
  JSON_VARS=$(curl -s -u :$PERSONAL_TOKEN_AZURE_DEVOPS \
    "https://dev.azure.com/$AZ_ORGANIZATION/$AZ_PROJECT/_apis/distributedtask/variablegroups/$LIBRARY_ID" \
    | jq -r '.variables')

  if [[ -z "$JSON_VARS" || "$JSON_VARS" == "null" ]]; then
    echo -e "${YELLOW}Atenção:${RESET} Nenhuma variável retornada para '$LIB_TRIMMED'."
    continue
  fi

  # Comentário indicando a library atual
  printf "# Library: %s\n" "$LIB_TRIMMED" >> "$OUTPUT_FILE"

  # Extrai todas as chaves do JSON e escreve no formato KEY: ${KEY} com espaçamento (sanitizando CR)
  echo "$JSON_VARS" | jq -r 'keys[]' | while IFS= read -r key; do
    key_clean=$(printf %s "$key" | tr -d '\r')
    printf "%s- key: %s\n%s  value: '\${%s}'\n" \
      "$(SPACING $SPACING_INPUT)" "$key_clean" \
      "$(SPACING $SPACING_INPUT)" "$key_clean" >> "$OUTPUT_FILE"
  done

  # Linha em branco após o bloco da library
  echo "" >> "$OUTPUT_FILE"

done

echo "Arquivo gerado : $OUTPUT_FILE"
echo "Caminho absoluto: $(command -v realpath >/dev/null 2>&1 && realpath "$OUTPUT_FILE" || echo "$(pwd)/$OUTPUT_FILE")"