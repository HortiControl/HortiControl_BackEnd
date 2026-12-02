#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Setup Automatizado - EC2 PRIVADA (HortiControl)
# Sobe: MySQL (com seed inicial) + Redis + Backend A/B + Microsservico A/B
#
# Uso:
#   ./setup-ec2-privada.sh <IP_PUBLICO_DA_EC2_PUBLICA>
# Exemplo:
#   ./setup-ec2-privada.sh 3.215.146.171
# ==============================================================================

REPO_URL="https://github.com/HortiControl/HortiControl_BackEnd.git"
TARGET_DIR="${HOME}/backend"
PUBLIC_EC2_IP="${1:-}"

if [ -z "${PUBLIC_EC2_IP}" ]; then
  read -r -p "Informe o IP PUBLICO da EC2 Publica (ex: 3.215.146.171): " PUBLIC_EC2_IP
fi

if [ -z "${PUBLIC_EC2_IP}" ]; then
  echo "Erro: IP publico da EC2 Publica e obrigatorio (para configurar o CORS)."
  exit 1
fi

echo "==> [1/5] Verificando Git e Docker..."
if ! command -v docker >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
  sudo apt-get update -y
  sudo apt-get install -y git curl docker.io docker-compose-v2
fi

sudo systemctl enable --now docker
if ! id -nG "${USER}" | grep -qw docker; then
  sudo usermod -aG docker "${USER}" || true
fi

# Usa sudo automaticamente se o grupo docker ainda nao estiver ativo nesta sessao SSH
if docker info >/dev/null 2>&1; then
  DOCKER_CMD=(docker)
else
  DOCKER_CMD=(sudo docker)
fi

echo "==> [2/5] Clonando/atualizando repositorio HortiControl_BackEnd em ${TARGET_DIR}..."
if [ -d "${TARGET_DIR}/.git" ]; then
  git -C "${TARGET_DIR}" pull --ff-only
else
  git clone "${REPO_URL}" "${TARGET_DIR}"
fi

cd "${TARGET_DIR}"

echo "==> [3/5] Configurando arquivo .env..."
if [ ! -f .env ]; then
  cp .env.example .env
fi

if grep -q '^CORS_ALLOWED_ORIGINS=' .env; then
  sed -i "s|^CORS_ALLOWED_ORIGINS=.*|CORS_ALLOWED_ORIGINS=http://${PUBLIC_EC2_IP},http://localhost|" .env
else
  echo "CORS_ALLOWED_ORIGINS=http://${PUBLIC_EC2_IP},http://localhost" >> .env
fi

echo "==> [4/5] Baixando imagens e subindo containers na ordem correta..."
"${DOCKER_CMD[@]}" compose pull
"${DOCKER_CMD[@]}" compose up -d

echo "==> [5/5] Status dos containers:"
"${DOCKER_CMD[@]}" compose ps

PRIVATE_IP="$(hostname -I | awk '{print $1}')"
echo ""
echo "======================================================================"
echo " EC2 PRIVADA PRONTA!"
echo " IP privado desta maquina (use na EC2 Publica): ${PRIVATE_IP}"
echo " Login inicial criado automaticamente no MySQL:"
echo "   E-mail: admin@horticontrol.com"
echo "   Senha:  Horti@2026"
echo "======================================================================"
