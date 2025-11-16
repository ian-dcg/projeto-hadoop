#!/bin/bash

# ========================================
# SCRIPT DE COMPILAÇÃO DO WORDCOUNT
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Compila WordCount.java e cria JAR
# Uso: ./compile.sh
# ========================================

set -e

# Cores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}COMPILANDO WORDCOUNT${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

# Diretório de trabalho
WORK_DIR="/wordcount"
cd $WORK_DIR

echo -e "${BLUE}[INFO]${NC} Limpando compilação anterior..."
rm -rf classes wordcount.jar

echo -e "${BLUE}[INFO]${NC} Criando diretório de classes..."
mkdir -p classes

echo -e "${BLUE}[INFO]${NC} Compilando WordCount.java..."

# Compilar com classpath do Hadoop
javac -classpath $(hadoop classpath) -d classes WordCount.java

if [ $? -ne 0 ]; then
    echo -e "${RED}[ERROR]${NC} Falha na compilação!"
    exit 1
fi

echo -e "${BLUE}[INFO]${NC} Criando JAR..."

# Criar JAR
jar -cvf wordcount.jar -C classes/ .

if [ $? -ne 0 ]; then
    echo -e "${RED}[ERROR]${NC} Falha ao criar JAR!"
    exit 1
fi

echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}COMPILAÇÃO CONCLUÍDA COM SUCESSO!${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "Arquivo JAR criado: wordcount.jar"
echo ""
echo "Para executar:"
echo "  ./run-wordcount.sh"
echo ""
