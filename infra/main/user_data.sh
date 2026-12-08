#!/bin/bash
set -euo pipefail

# ==============================================================================
# Script de inicio (User Data) para instancias Amazon Linux 2023
# Instala Docker, Docker Compose, CodeDeploy y CloudWatch Agent
# ==============================================================================

echo "=== [1/7] Actualizando el sistema e instalando dependencias base ==="
dnf update -y
dnf install -y docker ruby wget unzip

echo "=== [2/7] Verificando e instalando AWS CLI v2 si es necesario ==="
if ! command -v aws &> /dev/null; then
  curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install
  rm -rf /tmp/aws /tmp/awscliv2.zip
fi

echo "=== [3/7] Configurando el servicio Docker ==="
systemctl enable docker
systemctl start docker
usermod -a -G docker ec2-user

# Instalar Docker Compose v2
DOCKER_CONFIG_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$DOCKER_CONFIG_DIR" /usr/libexec/docker/cli-plugins /usr/local/bin
DOCKER_COMPOSE_URL="https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)"
curl -sSL "$DOCKER_COMPOSE_URL" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
ln -sf /usr/local/bin/docker-compose "$DOCKER_CONFIG_DIR/docker-compose"
ln -sf /usr/local/bin/docker-compose /usr/libexec/docker/cli-plugins/docker-compose
ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose

echo "=== [4/7] Preparando el archivo de logs de los contenedores ==="

LOG_DIR="$(dirname "${app_log_file_path}")"
mkdir -p "$LOG_DIR"
chmod 777 "$LOG_DIR"
touch "${app_log_file_path}"
chmod 666 "${app_log_file_path}"

echo "=== [5/7] Instalando y habilitando el Agente de AWS CodeDeploy ==="
cd /tmp
CODE_DEPLOY_INSTALLER="install"
wget -q "https://aws-codedeploy-${aws_region}.s3.${aws_region}.amazonaws.com/latest/$CODE_DEPLOY_INSTALLER"
chmod +x "$CODE_DEPLOY_INSTALLER"
./"$CODE_DEPLOY_INSTALLER" auto
rm -f "$CODE_DEPLOY_INSTALLER"

systemctl enable codedeploy-agent
systemctl start codedeploy-agent

echo "=== [6/7] Creando directorio de trabajo de la aplicacion ==="
mkdir -p /opt/mi-app
chown -R ec2-user:ec2-user /opt/mi-app

echo "=== [7/7] Instalando el Agente de CloudWatch ==="
dnf install -y amazon-cloudwatch-agent

# Obtener la configuracion desde SSM e iniciar el agente
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 -s \
  -c "ssm:${cw_agent_ssm_param}"

systemctl enable amazon-cloudwatch-agent

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -m ec2 -a status || true

echo "=== Inicializacion de instancia completada con exito ==="
