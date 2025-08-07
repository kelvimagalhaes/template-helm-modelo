#!/bin/bash

# Uso:
# ./replace_block_between_markers.sh arquivo_conteudo arquivo_alvo

set -e

if [[ $# -ne 2 ]]; then
  echo "Uso: $0 <arquivo_alvo> <arquivo_conteudo>"
  exit 1
fi

ARQUIVO_CONTEUDO="$1"
ARQUIVO_ALVO="$2"

# Verifica se os arquivos existem
if [[ ! -f "$ARQUIVO_ALVO" ]]; then
  echo "Arquivo alvo '$ARQUIVO_ALVO' não encontrado."
  exit 2
fi

if [[ ! -f "$ARQUIVO_CONTEUDO" ]]; then
  echo "Arquivo de conteúdo '$ARQUIVO_CONTEUDO' não encontrado."
  exit 3
fi

# Delimitadores
INICIO="# Custom VARS"
FIM="# Close Custom"

# Usa awk para substituir o bloco entre os marcadores
awk -v inicio="$INICIO" -v fim="$FIM" -v conteudo="$ARQUIVO_CONTEUDO" '
  BEGIN { dentro=0 }
  {
    if ($0 ~ inicio) {
      print
      while ((getline linha < conteudo) > 0) print linha
      dentro=1
      next
    }
    if ($0 ~ fim) {
      dentro=0
      print
      next
    }
    if (dentro == 0) print
  }
' "$ARQUIVO_ALVO" > "${ARQUIVO_ALVO}.tmp" && mv "${ARQUIVO_ALVO}.tmp" "$ARQUIVO_ALVO"

echo "Conteúdo entre os marcadores substituído com sucesso em '$ARQUIVO_ALVO'."