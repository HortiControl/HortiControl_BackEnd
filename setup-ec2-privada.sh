#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Setup Automatizado - EC2 PRIVADA (HortiControl)
# Sobe: MySQL (com seed inicial) + Redis + Backend A/B + Microsservico A/B
#
# Uso:
#   ./setup-ec2-privada.sh <IP_PUBLICO_DA_EC2_PUBLICA> [--build]
# Exemplo:
#   ./setup-ec2-privada.sh 100.31.108.31
# ==============================================================================

REPO_URL="https://github.com/HortiControl/HortiControl_BackEnd.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_DIR="${HOME}/backend"
PUBLIC_EC2_IP="${1:-}"
BUILD_LOCAL="${2:-}"

if [ -z "${PUBLIC_EC2_IP}" ]; then
  read -r -p "Informe o IP PUBLICO da EC2 Publica (ex: 100.31.108.31): " PUBLIC_EC2_IP
fi

if [ -z "${PUBLIC_EC2_IP}" ]; then
  echo "Erro: IP publico da EC2 Publica e obrigatorio (para configurar o CORS)."
  exit 1
fi

echo "==> [1/6] Verificando Git, Curl e Docker..."
if ! command -v docker >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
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

echo "==> [2/6] Preparando diretorio do projeto..."
if [ -f "${SCRIPT_DIR}/docker-compose.yml" ] && [ -f "${SCRIPT_DIR}/init-db/01-seed.sql" ]; then
  WORK_DIR="${SCRIPT_DIR}"
  echo "Usando repositorio atual: ${WORK_DIR}"
else
  WORK_DIR="${DEFAULT_DIR}"
  if [ -d "${WORK_DIR}/.git" ]; then
    git -C "${WORK_DIR}" pull --ff-only
  else
    git clone "${REPO_URL}" "${WORK_DIR}"
  fi
fi

cd "${WORK_DIR}"

echo "==> [3/6] Configurando arquivo .env com CORS para http://${PUBLIC_EC2_IP}..."
if [ ! -f .env ]; then
  cp .env.example .env
fi

if grep -q '^CORS_ALLOWED_ORIGINS=' .env; then
  sed -i "s|^CORS_ALLOWED_ORIGINS=.*|CORS_ALLOWED_ORIGINS=http://${PUBLIC_EC2_IP},http://localhost|" .env
else
  echo "CORS_ALLOWED_ORIGINS=http://${PUBLIC_EC2_IP},http://localhost" >> .env
fi

echo "==> [4/6] Preparando imagens e subindo containers na ordem correta..."
if [ "${BUILD_LOCAL}" = "--build" ]; then
  "${DOCKER_CMD[@]}" build -t brucilao/horticontrol-backend:latest .
  "${DOCKER_CMD[@]}" compose pull database redis rabbitmq microservice-a microservice-b
else
  "${DOCKER_CMD[@]}" compose pull
fi

"${DOCKER_CMD[@]}" compose up -d --force-recreate

echo "==> [5/6] Aguardando backend-a (:8080) e backend-b (:8082) ficarem prontos (ate 150s)..."
for i in $(seq 1 30); do
  A_OK=0
  B_OK=0
  curl -fsS http://localhost:8080/actuator/health >/dev/null 2>&1 && A_OK=1 || true
  curl -fsS http://localhost:8082/actuator/health >/dev/null 2>&1 && B_OK=1 || true
  if [ "${A_OK}" -eq 1 ] && [ "${B_OK}" -eq 1 ]; then
    echo "backend-a (:8080) e backend-b (:8082) estao UP!"
    break
  fi
  echo "  Aguardando Spring Boot iniciar... (${i}/30) [backend-a=${A_OK}, backend-b=${B_OK}]"
  sleep 5
done

echo "==> [6/6] Status final dos containers:"
"${DOCKER_CMD[@]}" compose ps

PRIVATE_IP="$(hostname -I | awk '{print $1}')"
echo ""
echo "======================================================================"
echo " EC2 PRIVADA PRONTA!"
echo " Diretorio ativo: ${WORK_DIR}"
echo " IP privado desta maquina (passe na EC2 Publica): ${PRIVATE_IP}"
echo " Login inicial criado automaticamente no MySQL:"
echo "   E-mail: admin@horticontrol.com"
echo "   Senha:  Horti@2026"
echo "======================================================================"
