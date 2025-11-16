#!/bin/bash

# ========================================
# SCRIPT DE FORMATAÇÃO DO NAMENODE
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Formata o NameNode do HDFS
# Uso: docker exec -it hadoop-namenode /scripts/format-namenode.sh
# ATENÇÃO: APAGA TODOS OS DADOS DO HDFS!
# ========================================

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}=========================================${NC}"
echo -e "${YELLOW}FORMATAÇÃO DO NAMENODE${NC}"
echo -e "${YELLOW}=========================================${NC}"
echo ""
echo -e "${RED}ATENÇÃO: Esta operação irá APAGAR TODOS OS DADOS do HDFS!${NC}"
echo ""
read -p "Tem certeza que deseja continuar? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo -e "${GREEN}Operação cancelada.${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}[INFO]${NC} Parando serviços Hadoop..."

# Parar serviços se estiverem rodando
$HADOOP_HOME/bin/mapred --daemon stop historyserver 2>/dev/null || true
$HADOOP_HOME/bin/yarn --daemon stop resourcemanager 2>/dev/null || true
$HADOOP_HOME/bin/hdfs --daemon stop namenode 2>/dev/null || true

sleep 3

echo -e "${YELLOW}[INFO]${NC} Removendo diretórios de dados antigos..."

# Remover diretórios de dados
rm -rf /hadoop/dfs/name/*
rm -rf /hadoop/tmp/*

echo -e "${YELLOW}[INFO]${NC} Formatando NameNode..."

# Formatar NameNode
$HADOOP_HOME/bin/hdfs namenode -format -force -clusterID hadoop-cluster

echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}NAMENODE FORMATADO COM SUCESSO!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "Para reiniciar o cluster, execute:"
echo "  docker-compose restart"
echo ""
