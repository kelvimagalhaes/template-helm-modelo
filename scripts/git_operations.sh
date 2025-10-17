#!/bin/bash
set -e

REPO_URL="$1"
WORKDIR="$2"
OPERATION="$3"
COMMIT_MSG="${4:-'chore: update GitOps repo'}"

# Função para exibir erro e sair
error_exit() {
  echo "rro: $1"
  exit 1
}

# Função de clone
clone_repo() {
  echo "Clonando repositório $REPO_URL no diretório $WORKDIR"
  if [ -d "$WORKDIR" ]; then
    echo "Diretório $WORKDIR já existe. Removendo..."
    rm -rf "$WORKDIR"
  fi

  git clone "$REPO_URL" "$WORKDIR" || error_exit "Falha ao clonar repositório"
}

# Função de Pull + Commit + Push
commit_and_push() {
  echo "Preparando para commit e push no repositório $REPO_URL"

  cd "$WORKDIR" || error_exit "Diretório $WORKDIR não encontrado"

  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)

  echo "Branch atual: $CURRENT_BRANCH"
  git pull origin "$CURRENT_BRANCH" || error_exit "Falha ao realizar git pull"

  echo "Adicionando mudanças"
  git add . || error_exit "Falha ao adicionar arquivos"

  if git diff-index --quiet HEAD --; then
    echo "Nenhuma mudança detectada. Nada para commitar."
  else
    echo "Commitando mudanças com a mensagem: $COMMIT_MSG"
    git commit -m "$COMMIT_MSG" || error_exit "Falha ao realizar git commit"

    echo "Enviando para o repositório remoto (branch: $CURRENT_BRANCH)"
    git push origin "$CURRENT_BRANCH" || error_exit "Falha ao realizar git push"
  fi
}

# Execução condicional
case "$OPERATION" in
  "Clone")
    clone_repo
    ;;
  "PullCommitPush")
    commit_and_push
    ;;
  *)
    error_exit "Operação inválida: $OPERATION. Use 'Clone' ou 'PullCommitPush'"
    ;;
esac
