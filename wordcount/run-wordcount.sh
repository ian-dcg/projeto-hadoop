#!/bin/bash

# ========================================
# SCRIPT DE EXECUÇÃO DO WORDCOUNT
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Executa job WordCount no cluster Hadoop
# Uso: ./run-wordcount.sh [input_path] [output_path]
# ========================================

set -e

# Cores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# ========================================
# CONFIGURAÇÃO
# ========================================

# Caminhos padrão
DEFAULT_INPUT="/input/wordcount-input.txt"
DEFAULT_OUTPUT="/output"

INPUT_PATH=${1:-$DEFAULT_INPUT}
OUTPUT_PATH=${2:-$DEFAULT_OUTPUT}

WORK_DIR="/wordcount"

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}EXECUTANDO WORDCOUNT${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""

# ========================================
# VERIFICAÇÕES PRÉ-EXECUÇÃO
# ========================================

echo -e "${BLUE}[INFO]${NC} Verificando JAR..."
if [ ! -f "$WORK_DIR/wordcount.jar" ]; then
    echo -e "${RED}[ERROR]${NC} wordcount.jar não encontrado!"
    echo "Execute primeiro: ./compile.sh"
    exit 1
fi

echo -e "${BLUE}[INFO]${NC} Verificando arquivo de entrada no HDFS..."
if ! hdfs dfs -test -e $INPUT_PATH; then
    echo -e "${YELLOW}[WARNING]${NC} Arquivo de entrada não encontrado: $INPUT_PATH"
    echo ""
    echo "Para gerar dados de teste, execute:"
    echo "  /scripts/generate-test-data.sh 500"
    echo ""
    exit 1
fi

# Exibir informações sobre input
echo -e "${GREEN}[OK]${NC} Arquivo de entrada encontrado!"
echo ""
echo "Informações do arquivo de entrada:"
hdfs dfs -ls -h $INPUT_PATH
echo ""

# ========================================
# LIMPAR OUTPUT ANTERIOR
# ========================================

echo -e "${BLUE}[INFO]${NC} Verificando diretório de saída..."
if hdfs dfs -test -d $OUTPUT_PATH; then
    echo -e "${YELLOW}[WARNING]${NC} Diretório de saída já existe: $OUTPUT_PATH"
    echo -e "${YELLOW}[INFO]${NC} Removendo diretório anterior..."
    hdfs dfs -rm -r $OUTPUT_PATH
fi

# ========================================
# EXECUTAR JOB WORDCOUNT
# ========================================

echo ""
echo -e "${GREEN}=========================================${NC}"
echo -e "${GREEN}INICIANDO JOB WORDCOUNT${NC}"
echo -e "${GREEN}=========================================${NC}"
echo ""
echo "Input:  $INPUT_PATH"
echo "Output: $OUTPUT_PATH"
echo ""
echo "ATENÇÃO: Este job pode levar alguns minutos para completar."
echo "         Acompanhe o progresso na interface web do YARN:"
echo "         http://localhost:8088"
echo ""
echo -e "${BLUE}[INFO]${NC} Submetendo job ao cluster..."
echo ""

# Executar WordCount
hadoop jar $WORK_DIR/wordcount.jar WordCount $INPUT_PATH $OUTPUT_PATH

JOB_STATUS=$?

echo ""

# ========================================
# VERIFICAR RESULTADO
# ========================================

if [ $JOB_STATUS -eq 0 ]; then
    echo -e "${GREEN}=========================================${NC}"
    echo -e "${GREEN}JOB CONCLUÍDO COM SUCESSO!${NC}"
    echo -e "${GREEN}=========================================${NC}"
    echo ""

    # Listar arquivos de saída
    echo "Arquivos de saída:"
    hdfs dfs -ls -h $OUTPUT_PATH
    echo ""

    # Exibir primeiras 20 linhas do resultado
    echo "Amostra do resultado (top 20 palavras):"
    echo "----------------------------------------"
    hdfs dfs -cat $OUTPUT_PATH/part-r-* | head -20
    echo "----------------------------------------"
    echo ""

    # Estatísticas
    TOTAL_WORDS=$(hdfs dfs -cat $OUTPUT_PATH/part-r-* | wc -l)
    echo "Total de palavras únicas: $TOTAL_WORDS"
    echo ""

    echo "Para ver resultado completo:"
    echo "  hdfs dfs -cat $OUTPUT_PATH/part-r-* | less"
    echo ""
    echo "Para ver palavras mais frequentes (top 10):"
    echo "  hdfs dfs -cat $OUTPUT_PATH/part-r-* | sort -k2 -nr | head -10"
    echo ""
    echo "Para copiar resultado para local:"
    echo "  hdfs dfs -get $OUTPUT_PATH ./resultado-wordcount"
    echo ""

else
    echo -e "${RED}=========================================${NC}"
    echo -e "${RED}JOB FALHOU!${NC}"
    echo -e "${RED}=========================================${NC}"
    echo ""
    echo "Verifique os logs para mais informações:"
    echo "  - YARN ResourceManager: http://localhost:8088"
    echo "  - JobHistory Server: http://localhost:19888"
    echo ""
    exit 1
fi
