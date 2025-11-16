#!/bin/bash

# ========================================
# SCRIPT DE VERIFICAÇÃO DE SAÚDE DO CLUSTER
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Verifica status de todos os componentes do cluster Hadoop
# Uso: ./check-cluster-health.sh
# ========================================

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# Símbolos
CHECK="✓"
CROSS="✗"
WARNING="⚠"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}  VERIFICAÇÃO DE SAÚDE DO CLUSTER HADOOP${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

# ========================================
# FUNÇÃO AUXILIAR PARA VERIFICAÇÕES
# ========================================

check_service() {
    local service_name=$1
    local check_command=$2

    echo -n "  $service_name ... "

    if eval $check_command > /dev/null 2>&1; then
        echo -e "${GREEN}${CHECK} OK${NC}"
        return 0
    else
        echo -e "${RED}${CROSS} FALHOU${NC}"
        return 1
    fi
}

check_port() {
    local service_name=$1
    local host=$2
    local port=$3

    echo -n "  $service_name (${host}:${port}) ... "

    if nc -z $host $port 2>/dev/null; then
        echo -e "${GREEN}${CHECK} ATIVO${NC}"
        return 0
    else
        echo -e "${RED}${CROSS} INATIVO${NC}"
        return 1
    fi
}

# ========================================
# 1. VERIFICAR PROCESSOS JAVA
# ========================================

echo -e "${YELLOW}[1] PROCESSOS JAVA${NC}"
echo ""

jps -l

echo ""

# Verificar processos esperados
EXPECTED_PROCESSES=("NameNode" "DataNode" "ResourceManager" "NodeManager" "JobHistoryServer")
FOUND_COUNT=0

for process in "${EXPECTED_PROCESSES[@]}"; do
    if jps | grep -q $process; then
        echo -e "  ${GREEN}${CHECK}${NC} $process está rodando"
        FOUND_COUNT=$((FOUND_COUNT + 1))
    else
        echo -e "  ${YELLOW}${WARNING}${NC} $process NÃO encontrado"
    fi
done

echo ""
echo "  Total: $FOUND_COUNT/${#EXPECTED_PROCESSES[@]} processos ativos"
echo ""

# ========================================
# 2. VERIFICAR CONECTIVIDADE DE PORTAS
# ========================================

echo -e "${YELLOW}[2] CONECTIVIDADE DE PORTAS${NC}"
echo ""

# HDFS
check_port "NameNode IPC" "namenode" 9000
check_port "NameNode Web UI" "namenode" 9870

# YARN
check_port "ResourceManager Web UI" "namenode" 8088
check_port "ResourceManager Scheduler" "namenode" 8030

# MapReduce
check_port "JobHistory Server" "namenode" 19888

echo ""

# ========================================
# 3. STATUS DO HDFS
# ========================================

echo -e "${YELLOW}[3] STATUS DO HDFS${NC}"
echo ""

# Verificar safemode
echo -n "  SafeMode ... "
SAFEMODE_STATUS=$(hdfs dfsadmin -safemode get 2>/dev/null | grep -o "OFF\|ON" || echo "UNKNOWN")

if [ "$SAFEMODE_STATUS" == "OFF" ]; then
    echo -e "${GREEN}${CHECK} OFF (cluster operacional)${NC}"
elif [ "$SAFEMODE_STATUS" == "ON" ]; then
    echo -e "${YELLOW}${WARNING} ON (somente leitura)${NC}"
else
    echo -e "${RED}${CROSS} Não foi possível determinar status${NC}"
fi

# Relatório do HDFS
echo ""
echo "  Relatório detalhado do HDFS:"
echo "  ----------------------------------------"

hdfs dfsadmin -report 2>/dev/null | while IFS= read -r line; do
    echo "  $line"
done

echo "  ----------------------------------------"
echo ""

# ========================================
# 4. STATUS DO YARN
# ========================================

echo -e "${YELLOW}[4] STATUS DO YARN${NC}"
echo ""

# Listar NodeManagers
echo "  NodeManagers ativos:"
yarn node -list 2>/dev/null | grep -A 100 "Total Nodes" || echo "  Não foi possível obter lista de nodes"

echo ""

# ========================================
# 5. JOBS EM EXECUÇÃO
# ========================================

echo -e "${YELLOW}[5] APLICAÇÕES YARN${NC}"
echo ""

# Listar aplicações running
RUNNING_APPS=$(yarn application -list -appStates RUNNING 2>/dev/null | grep "Total number" | grep -o '[0-9]*' || echo "0")

echo "  Aplicações em execução: $RUNNING_APPS"

if [ "$RUNNING_APPS" -gt 0 ]; then
    echo ""
    echo "  Detalhes:"
    yarn application -list -appStates RUNNING 2>/dev/null | tail -n +3
fi

echo ""

# ========================================
# 6. ESPAÇO EM DISCO HDFS
# ========================================

echo -e "${YELLOW}[6] UTILIZAÇÃO DE ESPAÇO HDFS${NC}"
echo ""

# Obter estatísticas de espaço
CAPACITY=$(hdfs dfsadmin -report 2>/dev/null | grep "^DFS Used%" | head -1 | awk '{print $3}')

if [ -n "$CAPACITY" ]; then
    echo "  Uso do HDFS: $CAPACITY"

    # Parse percentual
    PERCENT=$(echo $CAPACITY | grep -o '[0-9.]*' | head -1 | cut -d. -f1)

    if [ "$PERCENT" -lt 70 ]; then
        echo -e "  Status: ${GREEN}${CHECK} Capacidade OK${NC}"
    elif [ "$PERCENT" -lt 85 ]; then
        echo -e "  Status: ${YELLOW}${WARNING} Atenção - uso moderado${NC}"
    else
        echo -e "  Status: ${RED}${CROSS} CRÍTICO - pouco espaço disponível${NC}"
    fi
else
    echo "  Não foi possível obter informações de capacidade"
fi

echo ""

# Estatísticas de uso por diretório
echo "  Top diretórios por tamanho:"
hdfs dfs -du -h / 2>/dev/null | sort -h -r | head -5 | while IFS= read -r line; do
    echo "    $line"
done

echo ""

# ========================================
# 7. VERIFICAR LOGS RECENTES DE ERROS
# ========================================

echo -e "${YELLOW}[7] LOGS RECENTES (últimos 5 minutos)${NC}"
echo ""

LOG_DIR="$HADOOP_HOME/logs"

if [ -d "$LOG_DIR" ]; then
    # Buscar por erros recentes
    ERROR_COUNT=$(find $LOG_DIR -name "*.log" -mmin -5 -exec grep -i "ERROR" {} \; 2>/dev/null | wc -l)
    WARN_COUNT=$(find $LOG_DIR -name "*.log" -mmin -5 -exec grep -i "WARN" {} \; 2>/dev/null | wc -l)

    echo "  Erros encontrados: $ERROR_COUNT"
    echo "  Warnings encontrados: $WARN_COUNT"

    if [ "$ERROR_COUNT" -gt 0 ]; then
        echo ""
        echo "  Últimos 3 erros:"
        find $LOG_DIR -name "*.log" -mmin -5 -exec grep -i "ERROR" {} \; 2>/dev/null | tail -3 | while IFS= read -r line; do
            echo "    ${RED}${CROSS}${NC} $line"
        done
    fi

    if [ "$ERROR_COUNT" -eq 0 ] && [ "$WARN_COUNT" -eq 0 ]; then
        echo -e "  ${GREEN}${CHECK} Nenhum problema detectado nos logs${NC}"
    fi
else
    echo "  Diretório de logs não encontrado: $LOG_DIR"
fi

echo ""

# ========================================
# 8. RESUMO E RECOMENDAÇÕES
# ========================================

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}  RESUMO${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

# Calcular "health score"
TOTAL_CHECKS=0
PASSED_CHECKS=0

# Check 1: Processos (5 processos esperados)
TOTAL_CHECKS=$((TOTAL_CHECKS + 5))
PASSED_CHECKS=$((PASSED_CHECKS + FOUND_COUNT))

# Check 2: SafeMode OFF
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if [ "$SAFEMODE_STATUS" == "OFF" ]; then
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
fi

# Check 3: Capacidade < 85%
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if [ -n "$PERCENT" ] && [ "$PERCENT" -lt 85 ]; then
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
fi

# Calcular percentual
HEALTH_PERCENT=$((PASSED_CHECKS * 100 / TOTAL_CHECKS))

echo "  Health Score: $PASSED_CHECKS/$TOTAL_CHECKS ($HEALTH_PERCENT%)"
echo ""

if [ "$HEALTH_PERCENT" -ge 80 ]; then
    echo -e "  Status Geral: ${GREEN}${CHECK} SAUDÁVEL${NC}"
    echo ""
    echo "  O cluster está operacional e pronto para executar jobs."
elif [ "$HEALTH_PERCENT" -ge 60 ]; then
    echo -e "  Status Geral: ${YELLOW}${WARNING} ATENÇÃO${NC}"
    echo ""
    echo "  Alguns componentes podem não estar funcionando corretamente."
    echo "  Revise as seções acima para identificar problemas."
else
    echo -e "  Status Geral: ${RED}${CROSS} CRÍTICO${NC}"
    echo ""
    echo "  Vários componentes não estão funcionando."
    echo "  Recomendações:"
    echo "    - Verificar logs: docker logs hadoop-namenode"
    echo "    - Verificar logs: docker logs hadoop-datanode1"
    echo "    - Reiniciar cluster: docker-compose restart"
fi

echo ""

# ========================================
# 9. INTERFACES WEB
# ========================================

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}  INTERFACES WEB DISPONÍVEIS${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""
echo "  NameNode:          http://localhost:9870"
echo "  ResourceManager:   http://localhost:8088"
echo "  JobHistory Server: http://localhost:19888"
echo "  DataNode 1:        http://localhost:9864"
echo "  DataNode 2:        http://localhost:9865"
echo "  NodeManager 1:     http://localhost:8042"
echo "  NodeManager 2:     http://localhost:8043"
echo ""

# ========================================
# 10. COMANDOS ÚTEIS
# ========================================

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}  COMANDOS ÚTEIS${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""
echo "  Verificar HDFS:        hdfs dfsadmin -report"
echo "  Listar arquivos:       hdfs dfs -ls /"
echo "  Listar nodes YARN:     yarn node -list"
echo "  Listar aplicações:     yarn application -list"
echo "  Logs do NameNode:      docker logs hadoop-namenode"
echo "  Logs do DataNode:      docker logs hadoop-datanode1"
echo ""
