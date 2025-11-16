# Laboratório Hadoop - PSPD

**Alunos:** Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)

## 📋 Índice

- [Visão Geral](#visão-geral)
- [Pré-requisitos](#pré-requisitos)
- [Arquitetura do Cluster](#arquitetura-do-cluster)
- [Estrutura do Projeto](#estrutura-do-projeto)
- [Instalação e Configuração](#instalação-e-configuração)
- [Executando o Cluster](#executando-o-cluster)
- [Executando WordCount](#executando-wordcount)
- [Interfaces Web](#interfaces-web)
- [Testes de Tolerância a Falhas](#testes-de-tolerância-a-falhas)
- [Experimentos de Configuração](#experimentos-de-configuração)
- [Comandos Úteis](#comandos-úteis)
- [Troubleshooting](#troubleshooting)

---

## 🎯 Visão Geral

Este projeto implementa um **cluster Hadoop completo** usando Docker para fins educacionais e experimentação com **Big Data**, **processamento distribuído** e **tolerância a falhas**.

### Objetivos do Laboratório

1. ✅ Montar cluster Hadoop funcional (1 NameNode + 2 DataNodes)
2. ✅ Implementar aplicação MapReduce (WordCount)
3. ✅ Testar comportamento com diferentes configurações
4. ✅ Avaliar tolerância a falhas
5. ✅ Analisar performance e escalabilidade

### Componentes Principais

- **HDFS** (Hadoop Distributed File System): Sistema de arquivos distribuído
- **YARN** (Yet Another Resource Negotiator): Gerenciamento de recursos
- **MapReduce**: Framework de processamento paralelo
- **Docker**: Containerização para facilitar deployment

---

## 🔧 Pré-requisitos

### Software Necessário

- **Docker Desktop**: Versão 20.10 ou superior
- **Docker Compose**: Versão 2.0 ou superior
- **Pelo menos 8 GB de RAM** disponível para os containers
- **10 GB de espaço em disco** livre

### Verificar Instalação

```bash
# Verificar Docker
docker --version
# Saída esperada: Docker version 20.10.x ou superior

# Verificar Docker Compose
docker-compose --version
# Saída esperada: Docker Compose version 2.x ou superior

# Verificar Docker está rodando
docker ps
# Deve retornar lista de containers (pode estar vazia)
```

### MacOS - Configuração do Docker Desktop

1. Abrir Docker Desktop
2. Settings → Resources
3. Configurar:
   - **CPUs**: 4 ou mais
   - **Memory**: 8 GB ou mais
   - **Swap**: 2 GB
   - **Disk image size**: 60 GB ou mais

---

## 🏗️ Arquitetura do Cluster

```
┌─────────────────────────────────────────────────────────────┐
│                    CLUSTER HADOOP                           │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │         NAMENODE (Master)                           │   │
│  │  - NameNode (HDFS)                                  │   │
│  │  - ResourceManager (YARN)                           │   │
│  │  - JobHistory Server (MapReduce)                    │   │
│  │  Portas: 9870, 8088, 19888                          │   │
│  └─────────────────────────────────────────────────────┘   │
│                          │                                  │
│           ┌──────────────┴──────────────┐                   │
│           │                             │                   │
│  ┌────────▼────────┐          ┌────────▼────────┐          │
│  │   DATANODE 1    │          │   DATANODE 2    │          │
│  │  - DataNode     │          │  - DataNode     │          │
│  │  - NodeManager  │          │  - NodeManager  │          │
│  │  Porta: 9864    │          │  Porta: 9865    │          │
│  │        8042     │          │        8043     │          │
│  └─────────────────┘          └─────────────────┘          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Distribuição de Componentes

| Container | Componentes | Função |
|-----------|-------------|--------|
| **namenode** | NameNode, ResourceManager, JobHistory | Coordenação e metadados |
| **datanode1** | DataNode, NodeManager | Armazenamento e processamento |
| **datanode2** | DataNode, NodeManager | Armazenamento e processamento |

---

## 📁 Estrutura do Projeto

```
projeto-hadoop/
├── README.md                      # Este arquivo
├── Dockerfile                     # Imagem Docker customizada do Hadoop
├── docker-compose.yml            # Orquestração dos containers
│
├── config/                       # Configurações do Hadoop
│   ├── core-site.xml            # Configurações globais
│   ├── hdfs-site.xml            # Configurações do HDFS
│   ├── yarn-site.xml            # Configurações do YARN
│   └── mapred-site.xml          # Configurações do MapReduce
│
├── scripts/                      # Scripts utilitários
│   ├── start-hadoop.sh          # Inicialização do cluster
│   ├── format-namenode.sh       # Formatar NameNode (reset)
│   ├── generate-test-data.sh    # Gerar dados de teste
│   └── check-cluster-health.sh  # Verificar saúde do cluster
│
└── wordcount/                    # Aplicação WordCount
    ├── WordCount.java           # Código fonte
    ├── compile.sh               # Compilar WordCount
    └── run-wordcount.sh         # Executar WordCount
```

---

## 🚀 Instalação e Configuração

### Passo 1: Clonar/Acessar o Projeto

```bash
# Navegar até o diretório do projeto
cd projeto-hadoop

# Verificar estrutura
ls -la
```

### Passo 2: Build da Imagem Docker

```bash
# Construir imagem Docker customizada do Hadoop
docker-compose build

# Este processo pode levar 5-10 minutos (download do Hadoop + dependências)
```

**O que acontece durante o build:**
- Download do Ubuntu 20.04
- Instalação do Java 8
- Download do Hadoop 3.3.6 (~600 MB)
- Configuração de SSH
- Criação de diretórios

---

## ▶️ Executando o Cluster

### Iniciar o Cluster

```bash
# Iniciar todos os containers em background
docker-compose up -d

# Verificar se containers estão rodando
docker-compose ps
```

**Saída esperada:**
```
NAME                 STATUS          PORTS
hadoop-namenode      Up 30 seconds   0.0.0.0:9870->9870/tcp, ...
hadoop-datanode1     Up 30 seconds   0.0.0.0:9864->9864/tcp, ...
hadoop-datanode2     Up 30 seconds   0.0.0.0:9865->9864/tcp, ...
```

### Verificar Logs de Inicialização

```bash
# Logs do NameNode
docker logs -f hadoop-namenode

# Aguarde mensagens:
# [SUCCESS] NameNode iniciado com sucesso!
# [SUCCESS] ResourceManager iniciado com sucesso!
# [SUCCESS] JobHistoryServer iniciado com sucesso!

# Ctrl+C para sair
```

```bash
# Logs dos DataNodes
docker logs -f hadoop-datanode1
docker logs -f hadoop-datanode2

# Aguarde:
# [SUCCESS] DataNode iniciado com sucesso!
# [SUCCESS] NodeManager iniciado com sucesso!
```

### Verificar Saúde do Cluster

```bash
# Executar script de health check
docker exec -it hadoop-namenode /scripts/check-cluster-health.sh
```

**Verificações realizadas:**
- ✅ Processos Java em execução
- ✅ Conectividade de portas
- ✅ Status do HDFS (SafeMode)
- ✅ DataNodes conectados
- ✅ NodeManagers ativos
- ✅ Espaço em disco disponível

---

## 📊 Executando WordCount

### Passo 1: Gerar Dados de Teste

```bash
# Acessar container do NameNode
docker exec -it hadoop-namenode bash

# Gerar arquivo de teste de 500 MB (padrão)
/scripts/generate-test-data.sh 500

# Ou especificar tamanho customizado (exemplo: 1 GB)
/scripts/generate-test-data.sh 1000
```

**O que acontece:**
- Geração de arquivo de texto com palavras aleatórias
- Upload automático para HDFS em `/input/wordcount-input.txt`
- Estatísticas do arquivo (tamanho, linhas, palavras)

**Tempo estimado:**
- 500 MB: ~1 minuto para gerar + 30s para upload
- 1 GB: ~2 minutos para gerar + 1 minuto para upload

### Passo 2: Compilar WordCount

```bash
# Dentro do container namenode
cd /wordcount

# Compilar código Java e criar JAR
./compile.sh
```

**Saída esperada:**
```
[INFO] Compilando WordCount.java...
[INFO] Criando JAR...
[SUCCESS] COMPILAÇÃO CONCLUÍDA COM SUCESSO!
```

### Passo 3: Executar WordCount

```bash
# Executar WordCount
./run-wordcount.sh

# Ou especificar caminhos customizados
./run-wordcount.sh /input/wordcount-input.txt /output
```

**Acompanhar execução:**
1. **Via terminal**: Progresso é mostrado em tempo real
2. **Via Web UI**: http://localhost:8088 (ResourceManager)

**Fases de execução:**
```
1. Submissão do job           (5-10s)
2. Inicialização do AM        (10-15s)
3. Map phase                  (60-70% do tempo)
4. Shuffle & Sort             (20-30% do tempo)
5. Reduce phase               (10-20% do tempo)
```

**Tempo esperado (arquivo 500 MB):**
- Cluster completo (2 DataNodes): **3-5 minutos**
- 1 DataNode parado: **5-8 minutos**

### Passo 4: Verificar Resultados

```bash
# Listar arquivos de saída
hdfs dfs -ls -h /output

# Ver primeiras 20 linhas
hdfs dfs -cat /output/part-r-* | head -20

# Ver top 10 palavras mais frequentes
hdfs dfs -cat /output/part-r-* | sort -k2 -nr | head -10

# Copiar resultado para máquina local
hdfs dfs -get /output ./resultado-wordcount
```

**Formato da saída:**
```
hadoop    1523
mapreduce 987
yarn      845
...
```

---

## 🌐 Interfaces Web

### NameNode Web UI
- **URL**: http://localhost:9870
- **Função**: Monitorar HDFS
- **Visualizar**:
  - Overview do cluster
  - DataNodes ativos/inativos
  - Navegador de arquivos HDFS
  - Blocos e replicação
  - Logs do NameNode

### ResourceManager Web UI
- **URL**: http://localhost:8088
- **Função**: Monitorar YARN e jobs
- **Visualizar**:
  - Jobs em execução
  - Jobs completados/falhados
  - Utilização de recursos (memória, CPU)
  - Filas de escalonamento
  - NodeManagers ativos

### JobHistory Server
- **URL**: http://localhost:19888
- **Função**: Histórico de jobs MapReduce
- **Visualizar**:
  - Jobs completados
  - Estatísticas detalhadas (tempo por fase)
  - Contadores (records processados, bytes lidos/escritos)
  - Logs de jobs antigos

### DataNode Web UI
- **DataNode 1**: http://localhost:9864
- **DataNode 2**: http://localhost:9865
- **Função**: Monitorar DataNode individual
- **Visualizar**:
  - Blocos armazenados
  - Uso de disco
  - Logs do DataNode

### NodeManager Web UI
- **NodeManager 1**: http://localhost:8042
- **NodeManager 2**: http://localhost:8043
- **Função**: Monitorar NodeManager individual
- **Visualizar**:
  - Containers em execução
  - Recursos usados
  - Logs de aplicações

---

## 🔥 Testes de Tolerância a Falhas

### Experimento 1: Parar DataNode Durante Map Phase

**Objetivo**: Verificar se Hadoop recupera de falha de DataNode durante processamento.

```bash
# Terminal 1: Iniciar WordCount
docker exec -it hadoop-namenode bash
cd /wordcount
./run-wordcount.sh

# Terminal 2: Aguardar map phase iniciar (30s-1min)
# Acessar: http://localhost:8088
# Verificar job está em "Map 50%"

# Parar datanode1
docker stop hadoop-datanode1

# Observar comportamento via interface web
```

**Resultados esperados:**
- ✅ Tasks do datanode1 falham
- ✅ ApplicationMaster re-escalona tasks para datanode2
- ✅ Job completa com sucesso (pode demorar mais)
- ⏱️ Tempo de detecção de falha: ~30 segundos
- ⏱️ Overhead de recuperação: ~20-30% de tempo adicional

**Para reiniciar DataNode:**
```bash
docker start hadoop-datanode1
```

### Experimento 2: Parar DataNode Durante Reduce Phase

```bash
# Executar WordCount
./run-wordcount.sh

# Aguardar reduce phase (70-80% de progresso)
# Parar datanode2
docker stop hadoop-datanode2

# Observar comportamento
```

**Resultados esperados:**
- Similar ao Experimento 1
- Reduce tasks re-escalonadas

### Experimento 3: Parar e Reiniciar Múltiplas Vezes

```bash
# Durante execução do job:

# Parar datanode1
docker stop hadoop-datanode1
sleep 30

# Reiniciar datanode1 e parar datanode2
docker start hadoop-datanode1
docker stop hadoop-datanode2
sleep 30

# Reiniciar datanode2
docker start hadoop-datanode2
```

**Resultados esperados:**
- ✅ Job pode tolerar falhas transitórias
- ⚠️ Se muitas falhas simultâneas: Job pode falhar
- 📊 Documentar: Número de re-tentativas, tempo total

### Experimento 4: Testar com Replicação = 1

```bash
# Editar config/hdfs-site.xml
# Alterar dfs.replication para 1

# Reiniciar cluster
docker-compose restart

# Executar WordCount
./run-wordcount.sh

# Parar datanode que contém blocos do arquivo
docker stop hadoop-datanode1

# Resultado esperado: Job FALHA (dados inacessíveis)
```

**Comparar com replication = 2:**
- Replication=1: Sem redundância, falha crítica
- Replication=2: Tolerância a 1 falha

---

## ⚙️ Experimentos de Configuração

Conforme requisito do laboratório, realizar **pelo menos 5 mudanças** de configuração.

### Experimento 1: Tamanho do Bloco HDFS

**Arquivo**: `config/hdfs-site.xml`

**Configuração A (atual):**
```xml
<property>
    <name>dfs.blocksize</name>
    <value>134217728</value> <!-- 128 MB -->
</property>
```

**Configuração B:**
```xml
<property>
    <name>dfs.blocksize</name>
    <value>67108864</value> <!-- 64 MB -->
</property>
```

**Como testar:**
1. Editar `config/hdfs-site.xml`
2. Reiniciar cluster: `docker-compose restart`
3. Gerar novo arquivo de teste: `/scripts/generate-test-data.sh 500`
4. Executar WordCount e medir tempo
5. Verificar número de map tasks no JobHistory

**Métricas a comparar:**
- Número de blocos: `hdfs fsck /input -files -blocks`
- Número de map tasks
- Tempo total de execução
- Tempo da fase map

**Resultado esperado:**
- 64 MB: Mais blocos → Mais map tasks → Mais paralelismo
- 128 MB: Menos blocos → Menos map tasks → Menos overhead

### Experimento 2: Fator de Replicação

**Arquivo**: `config/hdfs-site.xml`

**Testar valores:** 1, 2

```xml
<property>
    <name>dfs.replication</name>
    <value>1</value> <!-- ou 2 -->
</property>
```

**Métricas:**
- Espaço usado no HDFS: `hdfs dfsadmin -report`
- Tolerância a falhas (testar parar DataNode)
- Tempo de escrita (upload do arquivo)

### Experimento 3: Memória dos Containers YARN

**Arquivo**: `config/yarn-site.xml`

**Configuração A (atual):**
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>2048</value>
</property>
```

**Configuração B:**
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>4096</value>
</property>
```

**Também ajustar em `config/mapred-site.xml`:**
```xml
<property>
    <name>mapreduce.map.memory.mb</name>
    <value>256</value> <!-- ou 512, 1024 -->
</property>
```

**Cálculo de capacidade:**
```
NodeManager: 2048 MB
- ApplicationMaster: 1024 MB
- Restam: 1024 MB
- Com map.memory=512: 2 tasks paralelos

NodeManager: 4096 MB
- ApplicationMaster: 1024 MB
- Restam: 3072 MB
- Com map.memory=512: 6 tasks paralelos
```

**Métricas:**
- Tasks paralelas: Observar na interface YARN
- Tempo de execução
- Utilização de memória (via `docker stats`)

### Experimento 4: Número de Reduce Tasks

**Arquivo**: `config/mapred-site.xml`

**Testar valores:** 1, 2, 4

```xml
<property>
    <name>mapreduce.job.reduces</name>
    <value>1</value> <!-- ou 2, 4 -->
</property>
```

**Métricas:**
- Arquivos de saída: `hdfs dfs -ls /output`
- Tempo da fase reduce
- Paralelismo na interface YARN

### Experimento 5: Execução Especulativa

**Arquivo**: `config/mapred-site.xml`

**Desabilitar:**
```xml
<property>
    <name>mapreduce.map.speculative</name>
    <value>false</value>
</property>
<property>
    <name>mapreduce.reduce.speculative</name>
    <value>false</value>
</property>
```

**Testar:**
1. Com especulativa habilitada (padrão)
2. Com especulativa desabilitada
3. Simular nó lento (durante execução, usar `docker exec` para executar `stress --cpu 4`)

**Métricas:**
- Tasks duplicadas (observar interface YARN)
- Tempo total em cenário com nó lento

### Experimento 6: Buffer de Ordenação

**Arquivo**: `config/mapred-site.xml`

```xml
<property>
    <name>mapreduce.task.io.sort.mb</name>
    <value>100</value> <!-- ou 200, 300 -->
</property>
```

**Métricas:**
- Contadores "Spilled Records" no JobHistory
- Tempo da fase map

---

## 📝 Comandos Úteis

### Gerenciamento do Cluster

```bash
# Iniciar cluster
docker-compose up -d

# Parar cluster (preserva dados)
docker-compose stop

# Parar e remover containers (preserva volumes)
docker-compose down

# Parar e remover TUDO (incluindo dados HDFS)
docker-compose down -v

# Reiniciar cluster
docker-compose restart

# Ver logs em tempo real
docker-compose logs -f

# Verificar uso de recursos
docker stats
```

### HDFS Commands

```bash
# Acessar container
docker exec -it hadoop-namenode bash

# Listar arquivos
hdfs dfs -ls /
hdfs dfs -ls -h /input

# Criar diretório
hdfs dfs -mkdir /meu-diretorio

# Upload de arquivo
hdfs dfs -put arquivo-local.txt /input/

# Download de arquivo
hdfs dfs -get /output ./resultado-local

# Ver conteúdo
hdfs dfs -cat /output/part-r-00000

# Remover arquivo/diretório
hdfs dfs -rm /input/arquivo.txt
hdfs dfs -rm -r /output

# Informações do cluster
hdfs dfsadmin -report

# Verificar arquivo (blocos, replicação)
hdfs fsck /input/wordcount-input.txt -files -blocks -locations

# SafeMode (modo manutenção)
hdfs dfsadmin -safemode get
hdfs dfsadmin -safemode leave
```

### YARN Commands

```bash
# Listar NodeManagers
yarn node -list

# Listar aplicações
yarn application -list

# Listar aplicações em execução
yarn application -list -appStates RUNNING

# Matar aplicação
yarn application -kill application_XXXXX

# Ver logs de aplicação
yarn logs -applicationId application_XXXXX
```

### Análise de Performance

```bash
# Ver contadores detalhados do job
# Acessar: http://localhost:19888
# Navegar para job → Counters

# Principais contadores:
# - Map input records: Total de linhas processadas
# - Map output records: Pares (chave,valor) emitidos pelo map
# - Combine input/output: Efeito do combiner
# - Reduce input records: Pares recebidos pelo reduce
# - Spilled Records: Spills para disco (I/O overhead)
# - CPU time spent: Tempo de CPU
```

---

## 🐛 Troubleshooting

### Problema: Containers não iniciam

```bash
# Verificar logs
docker-compose logs

# Verificar recursos do Docker Desktop
# Settings → Resources → Memory deve ser >= 8 GB

# Limpar e reiniciar
docker-compose down -v
docker-compose up -d
```

### Problema: NameNode em SafeMode

```bash
docker exec -it hadoop-namenode bash

# Verificar
hdfs dfsadmin -safemode get

# Forçar saída do SafeMode (CUIDADO!)
hdfs dfsadmin -safemode leave

# Aguardar saída automática (recomendado)
# SafeMode sai automaticamente quando % de blocos replicados atinge threshold
```

### Problema: Job WordCount falha

```bash
# Verificar logs do ApplicationMaster
yarn logs -applicationId application_XXXXX

# Verificar se diretório de saída já existe
hdfs dfs -ls /output
# Se existir, remover:
hdfs dfs -rm -r /output

# Verificar se arquivo de entrada existe
hdfs dfs -ls /input/wordcount-input.txt

# Verificar recursos disponíveis
yarn node -list
```

### Problema: DataNode não se conecta

```bash
# Verificar logs
docker logs hadoop-datanode1

# Verificar rede
docker network ls
docker network inspect hadoop-cluster-network

# Verificar se NameNode está acessível
docker exec -it hadoop-datanode1 bash
nc -zv namenode 9000

# Reiniciar DataNode
docker restart hadoop-datanode1
```

### Problema: Erro "Out of Memory"

**Sintomas:**
- Container morto inesperadamente
- Job falha com "Container killed by YARN for exceeding memory limits"

**Soluções:**

1. Aumentar memória do Docker Desktop (Settings → Resources)

2. Reduzir memória dos containers em `config/yarn-site.xml`:
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>1536</value> <!-- Reduzir de 2048 -->
</property>
```

3. Reduzir memória dos map/reduce tasks em `config/mapred-site.xml`:
```xml
<property>
    <name>mapreduce.map.memory.mb</name>
    <value>256</value> <!-- Reduzir de 512 -->
</property>
```

### Resetar Cluster Completamente

```bash
# Parar e remover tudo
docker-compose down -v

# Remover imagens
docker rmi $(docker images -q 'projeto-hadoop*')

# Rebuild e restart
docker-compose build
docker-compose up -d
```

---

## 📚 Referências

### Documentação Oficial

- [Apache Hadoop Documentation](https://hadoop.apache.org/docs/r3.3.6/)
- [HDFS Architecture](https://hadoop.apache.org/docs/r3.3.6/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html)
- [YARN Architecture](https://hadoop.apache.org/docs/r3.3.6/hadoop-yarn/hadoop-yarn-site/YARN.html)
- [MapReduce Tutorial](https://hadoop.apache.org/docs/r3.3.6/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html)

### Tutoriais Úteis

- [Hadoop Cluster Setup](https://hadoop.apache.org/docs/stable/hadoop-project-dist/hadoop-common/ClusterSetup.html)
- [HDFS Commands Guide](https://hadoop.apache.org/docs/current/hadoop-project-dist/hadoop-common/FileSystemShell.html)
- [YARN Commands](https://hadoop.apache.org/docs/current/hadoop-yarn/hadoop-yarn-site/YarnCommands.html)

### Material do Curso

- Notebook Hadoop: https://colab.research.google.com/drive/160BLmEgto57pch16XLYqWeW493HYfqLh

---

## 👥 Autores

**Projeto**: Laboratório de Hadoop - PSPD
**Instituição**: UnB - Universidade de Brasília
**Curso**: Engenharia de Software
**Disciplina**: Programação para Sistemas Paralelos e Distribuídos
**Professor**: Fernando W. Cruz
**Alunos**: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)

---

## 📄 Licença

Este projeto é para fins educacionais. Desenvolvido como parte do laboratório da disciplina PSPD.

**Alunos**: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)

---


