#!/bin/bash
set -euo pipefail

REPO_DIR="$1"
FILES_TO_COMMIT="$2"
COMMIT_MSG="$3"

cd "$REPO_DIR"

echo "[✔] Configurando Git..."
git config user.email "infra@inovvati.com.br"
git config user.name "Azure DevOps Pipeline"

echo "[✔] Atualizando branch master..."
git fetch origin master
git checkout master
git pull origin master

echo "[✔] Adicionando arquivos: $FILES_TO_COMMIT"
git add $FILES_TO_COMMIT

if ! git diff --cached --quiet; then
  echo "[✔] Commitando alterações..."
  git commit -m "$COMMIT_MSG"
  git push origin master
else
  echo "[ℹ] Nenhuma alteração detectada, nada a commit/push."
fi
