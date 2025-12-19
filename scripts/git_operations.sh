#!/bin/bash
set -e

REPO_URL="$1"
WORKDIR="$2"
OPERATION="$3"
COMMIT_MSG="${4:-'chore: update GitOps repo'}"
MAX_RETRIES="${4:-'5'}"

# -----------------------------------------
# Funções auxiliares
# -----------------------------------------
error_exit() {
  echo -e "\033[0;31m Erro: $1\033[0m"
  exit 1
}

info() {
  echo -e "\033[0;36m   $1\033[0m"
}

success() {
  echo -e "\033[0;32m  $1\033[0m"
}

retry() {
  local n=1
  local delay=3
  local -a cmd=("$@")

  until [ $n -gt $MAX_RETRIES ]; do
    "${cmd[@]}" && return 0
    info "Tentativa $n falhou. Retentando em $delay segundos..."
    sleep $delay
    n=$((n+1))
    delay=$((delay * 2))
  done

  error_exit "Comando falhou após $MAX_RETRIES tentativas: ${cmd[*]}"
}

# -----------------------------------------
# Funções Git
# -----------------------------------------
clone_repo() {
  info "Clonando repositório $REPO_URL no diretório $WORKDIR"

  if [ -d "$WORKDIR" ]; then
    info "Diretório $WORKDIR já existe. Removendo..."
    rm -rf "$WORKDIR"
  fi

  git clone "$REPO_URL" "$WORKDIR" || error_exit "Falha ao clonar repositório"
  success "Clone realizado com sucesso."
}

git_pull() {
  info "Executando git pull em $WORKDIR"
  cd "$WORKDIR" || error_exit "Diretório $WORKDIR não encontrado"

  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
  info "Branch atual: $CURRENT_BRANCH"

  retry git pull origin "$CURRENT_BRANCH"
  success "Pull realizado com sucesso."
}

git_commit() {
  info "Adicionando e commitando alterações"
  cd "$WORKDIR" || error_exit "Diretório $WORKDIR não encontrado"

  git add . || error_exit "Falha ao adicionar arquivos"

  if git diff-index --quiet HEAD --; then
    info "Nenhuma mudança detectada. Nada para commitar."
  else
    retry git commit -m "$COMMIT_MSG"
    success "Commit realizado com sucesso."
  fi
}

git_push() {
  info "Enviando alterações para o repositório remoto"
  cd "$WORKDIR" || error_exit "Diretório $WORKDIR não encontrado"

  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
  retry git push origin "$CURRENT_BRANCH"
  success "Push realizado com sucesso."
}

git_pull_commit_push() {
  git_pull
  git_commit
  git_push
}

# -----------------------------------------
# Execução condicional
# -----------------------------------------
case "$OPERATION" in
  "Clone")
    clone_repo
    ;;
  "Pull")
    git_pull
    ;;
  "Commit")
    git_commit
    ;;
  "Push")
    git_push
    ;;
  "PullCommitPush")
    git_pull_commit_push
    ;;
  *)
    error_exit "Operação inválida: $OPERATION.
Use uma das opções:
  - Clone
  - Pull
  - Commit
  - Push
  - PullCommitPush"
    ;;
esac
