#!/bin/bash

# ========================================
# SCRIPT DE INICIALIZAÇÃO DO HADOOP
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Inicia serviços Hadoop de acordo com tipo de nó
# Uso: ./start-hadoop.sh [namenode|datanode]
# ========================================

# Não usar set -e para permitir erros não-críticos
# set -e  # Desabilitado para tolerar erros de permissão em containers

# Cores para output (facilita visualização)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para log colorido
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# ========================================
# VERIFICAÇÃO DE PARÂMETROS
# ========================================

if [ $# -eq 0 ]; then
    log_error "Tipo de nó não especificado!"
    echo "Uso: $0 [namenode|datanode]"
    exit 1
fi

NODE_TYPE=$1

log_info "========================================="
log_info "INICIANDO NÓ HADOOP: $NODE_TYPE"
log_info "========================================="

# ========================================
# AGUARDAR SSH ESTAR PRONTO
# ========================================

log_info "Aguardando serviço SSH iniciar..."
sleep 5

# ========================================
# VERIFICAR E CONFIGURAR JAVA_HOME
# ========================================

log_info "Verificando JAVA_HOME..."

# Detectar Java se JAVA_HOME não estiver definido ou não existir
if [ -z "$JAVA_HOME" ] || [ ! -d "$JAVA_HOME" ]; then
    log_warning "JAVA_HOME não configurado ou inválido. Detectando automaticamente..."
    export JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java))))
    log_info "JAVA_HOME detectado: $JAVA_HOME"

    # Atualizar hadoop-env.sh
    if ! grep -q "export JAVA_HOME=" $HADOOP_CONF_DIR/hadoop-env.sh 2>/dev/null; then
        echo "export JAVA_HOME=$JAVA_HOME" >> $HADOOP_CONF_DIR/hadoop-env.sh
    fi
else
    log_success "JAVA_HOME: $JAVA_HOME"
fi

# Verificar se Java está acessível
if ! command -v java &> /dev/null; then
    log_error "Java não encontrado! Verifique a instalação."
    exit 1
fi

JAVA_VERSION=$(java -version 2>&1 | head -n 1)
log_info "Java version: $JAVA_VERSION"

# ========================================
# INICIALIZAÇÃO DO NAMENODE
# ========================================

if [ "$NODE_TYPE" == "namenode" ]; then

    log_info "Configurando NameNode..."

    # Verificar se NameNode já foi formatado
    if [ ! -d "/hadoop/dfs/name/current" ]; then
        log_warning "NameNode não formatado. Formatando..."
        $HADOOP_HOME/bin/hdfs namenode -format -force -clusterID hadoop-cluster
        log_success "NameNode formatado com sucesso!"
    else
        log_info "NameNode já está formatado. Pulando formatação."
    fi

    # Iniciar HDFS NameNode
    log_info "Iniciando HDFS NameNode..."
    $HADOOP_HOME/bin/hdfs --daemon start namenode

    # Aguardar NameNode ficar disponível
    log_info "Aguardando NameNode ficar disponível..."
    sleep 10

    # Verificar se NameNode está rodando
    if jps | grep -q NameNode; then
        log_success "NameNode iniciado com sucesso!"
    else
        log_error "Falha ao iniciar NameNode!"
        exit 1
    fi

    # Aguardar DataNodes se conectarem
    log_info "Aguardando DataNodes se conectarem..."
    sleep 15

    # Verificar número de DataNodes conectados
    DATANODES_LIVE=$($HADOOP_HOME/bin/hdfs dfsadmin -report 2>/dev/null | grep "Live datanodes" | grep -o '[0-9]*' || echo "0")
    log_info "DataNodes conectados: $DATANODES_LIVE"

    # Criar diretórios básicos no HDFS
    log_info "Criando diretórios básicos no HDFS..."
    $HADOOP_HOME/bin/hdfs dfs -mkdir -p /user/root
    $HADOOP_HOME/bin/hdfs dfs -mkdir -p /tmp
    $HADOOP_HOME/bin/hdfs dfs -mkdir -p /input
    $HADOOP_HOME/bin/hdfs dfs -mkdir -p /output
    $HADOOP_HOME/bin/hdfs dfs -chmod -R 777 /tmp
    log_success "Diretórios criados!"

    # Iniciar YARN ResourceManager
    log_info "Iniciando YARN ResourceManager..."
    $HADOOP_HOME/bin/yarn --daemon start resourcemanager || log_warning "Erro ao iniciar ResourceManager (ignorando)"
    sleep 10

    if jps | grep -q ResourceManager; then
        log_success "ResourceManager iniciado com sucesso!"
    else
        log_warning "ResourceManager pode não ter iniciado, mas continuando..."
    fi

    # Iniciar MapReduce JobHistory Server
    log_info "Iniciando MapReduce JobHistory Server..."
    $HADOOP_HOME/bin/mapred --daemon start historyserver
    sleep 3

    if jps | grep -q JobHistoryServer; then
        log_success "JobHistoryServer iniciado com sucesso!"
    else
        log_warning "JobHistoryServer pode não ter iniciado corretamente"
    fi

    # Exibir processos Java rodando
    log_info "Processos Java em execução:"
    jps

    # Exibir informações de acesso
    echo ""
    log_success "========================================="
    log_success "NAMENODE INICIADO COM SUCESSO!"
    log_success "========================================="
    echo ""
    echo "Interfaces Web disponíveis:"
    echo "  - NameNode Web UI:        http://localhost:9870"
    echo "  - ResourceManager Web UI: http://localhost:8088"
    echo "  - JobHistory Server:      http://localhost:19888"
    echo ""
    echo "Comandos úteis:"
    echo "  - Status do cluster:      hdfs dfsadmin -report"
    echo "  - Listar arquivos HDFS:   hdfs dfs -ls /"
    echo "  - Verificar saúde:        hdfs dfsadmin -safemode get"
    echo ""

# ========================================
# INICIALIZAÇÃO DO DATANODE
# ========================================

elif [ "$NODE_TYPE" == "datanode" ]; then

    log_info "Configurando DataNode..."

    # Aguardar um pouco antes de começar (dar tempo ao NameNode inicializar completamente)
    log_info "Aguardando inicialização inicial (30 segundos)..."
    sleep 30

    # Aguardar NameNode estar disponível
    log_info "Aguardando NameNode estar disponível..."

    MAX_RETRIES=60
    RETRY_COUNT=0

    while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
        if nc -z namenode 9000 2>/dev/null; then
            log_success "NameNode está disponível!"
            break
        fi

        RETRY_COUNT=$((RETRY_COUNT + 1))
        log_info "Tentativa $RETRY_COUNT de $MAX_RETRIES..."
        sleep 2
    done

    if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
        log_error "NameNode não está disponível após $MAX_RETRIES tentativas!"
        exit 1
    fi

    # Iniciar HDFS DataNode
    log_info "Iniciando HDFS DataNode..."
    $HADOOP_HOME/bin/hdfs --daemon start datanode
    sleep 5

    # Verificar se DataNode está rodando
    if jps | grep -q DataNode; then
        log_success "DataNode iniciado com sucesso!"
    else
        log_error "Falha ao iniciar DataNode!"
        exit 1
    fi

    # Aguardar ResourceManager estar disponível
    log_info "Aguardando ResourceManager estar disponível..."
    sleep 10

    # Iniciar YARN NodeManager
    log_info "Iniciando YARN NodeManager..."
    $HADOOP_HOME/bin/yarn --daemon start nodemanager
    sleep 5

    # Verificar se NodeManager está rodando
    if jps | grep -q NodeManager; then
        log_success "NodeManager iniciado com sucesso!"
    else
        log_error "Falha ao iniciar NodeManager!"
        exit 1
    fi

    # Exibir processos Java rodando
    log_info "Processos Java em execução:"
    jps

    log_success "========================================="
    log_success "DATANODE INICIADO COM SUCESSO!"
    log_success "========================================="
    echo ""
    echo "Interfaces Web disponíveis:"
    echo "  - DataNode Web UI:    http://localhost:9864"
    echo "  - NodeManager Web UI: http://localhost:8042"
    echo ""

else
    log_error "Tipo de nó inválido: $NODE_TYPE"
    echo "Valores válidos: namenode, datanode"
    exit 1
fi

# ========================================
# MANTER CONTAINER ATIVO
# ========================================

log_info "Hadoop inicializado. Mantendo container ativo..."
log_info "Para verificar logs: docker logs -f [container_name]"

# Aguardar para garantir que logs sejam criados
sleep 5

# Tail nos logs do Hadoop para manter container ativo
# Se logs não existirem ainda, usar /dev/null
if ls $HADOOP_HOME/logs/*.log 1> /dev/null 2>&1; then
    log_info "Seguindo logs do Hadoop..."
    tail -f $HADOOP_HOME/logs/*.log
else
    log_info "Logs ainda não criados, mantendo container ativo..."
    tail -f /dev/null
fi
