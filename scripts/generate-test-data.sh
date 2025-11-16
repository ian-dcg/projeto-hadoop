#!/bin/bash

# ========================================
# SCRIPT DE GERAÇÃO DE DADOS DE TESTE
# ========================================
# Autor: PSPD Lab
# Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
# Descrição: Gera arquivo de texto grande para teste de WordCount
# Tamanho: Configurável (padrão 500MB, ajustável até 1GB+)
# Uso: ./generate-test-data.sh [tamanho_em_MB]
# ========================================

set -e

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ========================================
# CONFIGURAÇÃO
# ========================================

# Tamanho padrão: 500 MB (se não especificado)
SIZE_MB=${1:-500}

# Arquivo de saída local
OUTPUT_FILE="/tmp/wordcount-input.txt"

# Diretório HDFS de destino
HDFS_DIR="/input"

# ========================================
# BANCO DE PALAVRAS
# ========================================

# Palavras em português (temas variados) - simulando documentos reais
WORDS=(
    # Tecnologia
    "hadoop" "mapreduce" "yarn" "hdfs" "spark" "kubernetes" "docker" "container"
    "cluster" "datanode" "namenode" "distributed" "parallel" "computing" "bigdata"
    "analytics" "cloud" "database" "nosql" "sql" "processing" "streaming" "batch"

    # Universidade / Acadêmico
    "universidade" "brasilia" "unb" "engenharia" "software" "programacao" "sistemas"
    "paralelos" "distribuidos" "pspd" "algoritmo" "estrutura" "dados" "performance"
    "experimento" "laboratorio" "pesquisa" "ciencia" "computacao" "professor" "aluno"

    # Palavras comuns português
    "sistema" "processo" "arquivo" "memoria" "disco" "rede" "servidor" "cliente"
    "aplicacao" "servico" "recurso" "tarefa" "execucao" "resultado" "analise"
    "teste" "configuracao" "otimizacao" "desempenho" "escalabilidade" "tolerancia"
    "falhas" "redundancia" "replicacao" "consistencia" "disponibilidade" "latencia"

    # Verbos e conectivos
    "processar" "executar" "analisar" "implementar" "desenvolver" "testar" "avaliar"
    "monitorar" "gerenciar" "configurar" "otimizar" "escalar" "distribuir" "paralelizar"
    "e" "ou" "para" "com" "por" "em" "de" "do" "da" "que" "quando" "como" "onde"

    # Dados e métricas
    "byte" "megabyte" "gigabyte" "terabyte" "petabyte" "tempo" "segundo" "minuto"
    "hora" "velocidade" "throughput" "bandwidth" "cpu" "ram" "storage" "network"
    "io" "input" "output" "leitura" "escrita" "transferencia" "comunicacao"

    # Palavras técnicas específicas
    "framework" "plataforma" "arquitetura" "componente" "modulo" "biblioteca" "api"
    "interface" "protocolo" "algoritmo" "funcao" "metodo" "classe" "objeto" "thread"
    "processo" "sincronizacao" "paralelismo" "concorrencia" "mutex" "semaforo"
)

NUM_WORDS=${#WORDS[@]}

# ========================================
# FUNÇÕES
# ========================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# Função para gerar uma linha aleatória
generate_random_line() {
    local words_per_line=$((10 + RANDOM % 20))  # 10-30 palavras por linha
    local line=""

    for ((i=0; i<words_per_line; i++)); do
        local random_index=$((RANDOM % NUM_WORDS))
        line="$line ${WORDS[$random_index]}"
    done

    echo "$line"
}

# ========================================
# GERAÇÃO DO ARQUIVO
# ========================================

echo -e "${YELLOW}=========================================${NC}"
echo -e "${YELLOW}GERADOR DE DADOS DE TESTE - WORDCOUNT${NC}"
echo -e "${YELLOW}=========================================${NC}"
echo ""

log_info "Tamanho alvo: ${SIZE_MB} MB"
log_info "Arquivo de saída: $OUTPUT_FILE"
echo ""

# Remover arquivo existente
if [ -f "$OUTPUT_FILE" ]; then
    log_info "Removendo arquivo anterior..."
    rm -f "$OUTPUT_FILE"
fi

log_info "Gerando arquivo de texto..."

# Converter MB para bytes
TARGET_SIZE=$((SIZE_MB * 1024 * 1024))
CURRENT_SIZE=0
LINE_COUNT=0
PROGRESS_INTERVAL=$((SIZE_MB / 10))  # Update a cada 10%

# Gerar arquivo linha por linha até atingir tamanho desejado
while [ $CURRENT_SIZE -lt $TARGET_SIZE ]; do
    generate_random_line >> "$OUTPUT_FILE"
    LINE_COUNT=$((LINE_COUNT + 1))

    # Atualizar tamanho atual a cada 1000 linhas (para performance)
    if [ $((LINE_COUNT % 1000)) -eq 0 ]; then
        CURRENT_SIZE=$(stat -f%z "$OUTPUT_FILE" 2>/dev/null || stat -c%s "$OUTPUT_FILE" 2>/dev/null || echo 0)

        # Mostrar progresso
        if [ $((LINE_COUNT % 10000)) -eq 0 ]; then
            CURRENT_MB=$((CURRENT_SIZE / 1024 / 1024))
            PERCENTAGE=$((CURRENT_MB * 100 / SIZE_MB))
            log_info "Progresso: ${CURRENT_MB}MB / ${SIZE_MB}MB (${PERCENTAGE}%)"
        fi
    fi
done

# Obter tamanho final
FINAL_SIZE=$(stat -f%z "$OUTPUT_FILE" 2>/dev/null || stat -c%s "$OUTPUT_FILE" 2>/dev/null)
FINAL_SIZE_MB=$((FINAL_SIZE / 1024 / 1024))

echo ""
log_success "Arquivo gerado com sucesso!"
echo ""
echo "Estatísticas:"
echo "  - Tamanho: ${FINAL_SIZE_MB} MB ($(numfmt --to=iec-i --suffix=B $FINAL_SIZE 2>/dev/null || echo ${FINAL_SIZE} bytes))"
echo "  - Linhas: $(wc -l < $OUTPUT_FILE)"
echo "  - Palavras: $(wc -w < $OUTPUT_FILE)"
echo "  - Arquivo: $OUTPUT_FILE"
echo ""

# ========================================
# UPLOAD PARA HDFS
# ========================================

log_info "Verificando conexão com HDFS..."

# Verificar se HDFS está acessível
if ! $HADOOP_HOME/bin/hdfs dfs -test -d / 2>/dev/null; then
    echo -e "${YELLOW}[WARNING]${NC} HDFS não está acessível."
    echo "Para fazer upload manual para HDFS, execute:"
    echo "  hdfs dfs -put $OUTPUT_FILE $HDFS_DIR/"
    exit 0
fi

log_info "HDFS acessível! Fazendo upload do arquivo..."

# Criar diretório se não existir
$HADOOP_HOME/bin/hdfs dfs -mkdir -p $HDFS_DIR

# Remover arquivo anterior se existir
$HADOOP_HOME/bin/hdfs dfs -rm -f $HDFS_DIR/wordcount-input.txt 2>/dev/null || true

# Upload para HDFS
log_info "Fazendo upload para HDFS: $HDFS_DIR/wordcount-input.txt"
$HADOOP_HOME/bin/hdfs dfs -put $OUTPUT_FILE $HDFS_DIR/wordcount-input.txt

log_success "Upload concluído!"

# Verificar arquivo no HDFS
echo ""
echo "Arquivo no HDFS:"
$HADOOP_HOME/bin/hdfs dfs -ls -h $HDFS_DIR/wordcount-input.txt

echo ""
log_success "========================================="
log_success "DADOS DE TESTE PRONTOS!"
log_success "========================================="
echo ""
echo "Próximos passos:"
echo ""
echo "1. Compilar WordCount:"
echo "   cd /wordcount"
echo "   ./compile.sh"
echo ""
echo "2. Executar WordCount:"
echo "   ./run-wordcount.sh"
echo ""
echo "3. Verificar resultado:"
echo "   hdfs dfs -cat /output/part-r-00000 | head -20"
echo ""

# ========================================
# ESTATÍSTICAS ESTIMADAS
# ========================================

# Estimar tempo de execução (baseado em experiência)
# Regra de thumb: ~1-2 minutos por 100MB em cluster pequeno
ESTIMATED_TIME=$((SIZE_MB / 100 * 90))  # segundos

echo "Estimativa de tempo de execução do WordCount:"
echo "  - Tamanho do arquivo: ${FINAL_SIZE_MB} MB"
echo "  - Tempo estimado: ~${ESTIMATED_TIME} segundos (~$((ESTIMATED_TIME / 60)) minutos)"
echo "  - Blocos HDFS esperados: ~$((FINAL_SIZE_MB / 128 + 1)) blocos (blocksize=128MB)"
echo "  - Map tasks esperados: ~$((FINAL_SIZE_MB / 128 + 1)) tasks"
echo ""
echo "NOTA: Com arquivo de ${FINAL_SIZE_MB}MB, o job deve executar por tempo"
echo "suficiente para permitir testes de tolerância a falhas (parar/iniciar DataNodes)."
echo ""
