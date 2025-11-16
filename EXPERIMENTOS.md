# Guia de Experimentos - Laboratório Hadoop

Este documento fornece um roteiro detalhado para os **5+ experimentos de configuração** solicitados no laboratório.

---

## 📋 Template para Documentação de Experimentos

Para cada experimento, documente no relatório:

### Estrutura Sugerida

```
EXPERIMENTO N: [Nome do Experimento]

1. OBJETIVO
   - O que você quer testar/descobrir

2. HIPÓTESE
   - Resultado esperado antes do teste

3. CONFIGURAÇÃO
   - Configuração A (baseline)
   - Configuração B (experimental)
   - Arquivos alterados

4. METODOLOGIA
   - Passos executados
   - Comandos utilizados
   - Massa de dados usada

5. MÉTRICAS COLETADAS
   - Tempo de execução
   - Uso de recursos
   - Contadores MapReduce
   - Screenshots das interfaces

6. RESULTADOS
   - Tabela comparativa
   - Gráficos (se possível)

7. ANÁLISE
   - Interpretação dos resultados
   - Comparação com hipótese
   - Explicação técnica do comportamento observado

8. CONCLUSÃO
   - Resposta à pergunta inicial
   - Lições aprendidas
   - Recomendações práticas
```

---

## 🧪 Experimento 1: Tamanho do Bloco HDFS

### Objetivo
Avaliar impacto do tamanho do bloco no paralelismo e performance do MapReduce.

### Hipótese
Blocos menores (64MB) geram mais map tasks, aumentando paralelismo mas também overhead de coordenação. Blocos maiores (256MB) reduzem overhead mas limitam paralelismo.

### Configurações a Testar

**Arquivo**: `config/hdfs-site.xml`

#### Configuração A - Blocos Pequenos (64MB)
```xml
<property>
    <name>dfs.blocksize</name>
    <value>67108864</value>
    <description>64 MB - Mais paralelismo</description>
</property>
```

#### Configuração B - Blocos Padrão (128MB) - BASELINE
```xml
<property>
    <name>dfs.blocksize</name>
    <value>134217728</value>
    <description>128 MB - Padrão Hadoop 3.x</description>
</property>
```

#### Configuração C - Blocos Grandes (256MB)
```xml
<property>
    <name>dfs.blocksize</name>
    <value>268435456</value>
    <description>256 MB - Menos map tasks</description>
</property>
```

### Passos para Executar

```bash
# 1. Editar config/hdfs-site.xml com Configuração A
vim config/hdfs-site.xml

# 2. Reiniciar cluster
docker-compose restart

# 3. Aguardar cluster ficar pronto (30-60s)
docker exec -it hadoop-namenode /scripts/check-cluster-health.sh

# 4. Gerar arquivo de teste NOVO (importante para aplicar novo blocksize)
docker exec -it hadoop-namenode /scripts/generate-test-data.sh 500

# 5. Verificar blocos criados
docker exec -it hadoop-namenode bash
hdfs fsck /input/wordcount-input.txt -files -blocks -locations

# 6. Compilar WordCount (se ainda não compilou)
cd /wordcount
./compile.sh

# 7. Executar WordCount e anotar tempo
time ./run-wordcount.sh

# 8. Verificar JobHistory para contadores
# Acessar: http://localhost:19888

# 9. Repetir passos 1-8 para Configurações B e C
```

### Métricas a Coletar

| Métrica | Configuração A (64MB) | Configuração B (128MB) | Configuração C (256MB) |
|---------|----------------------|------------------------|------------------------|
| Número de blocos | | | |
| Número de map tasks | | | |
| Tempo total (min:seg) | | | |
| Tempo map phase | | | |
| Tempo reduce phase | | | |
| Tempo shuffle | | | |
| Map tasks paralelos (pico) | | | |

### Como Obter as Métricas

```bash
# Número de blocos
hdfs fsck /input/wordcount-input.txt -files -blocks | grep "Total blocks"

# Número de map tasks
# JobHistory → Job → Counters → "Launched map tasks"

# Tempos
# JobHistory → Job → Overview → Tempo de cada fase

# Tasks paralelos
# Durante execução, observar YARN UI → Application → Tasks
```

---

## 🧪 Experimento 2: Fator de Replicação e Tolerância a Falhas

### Objetivo
Avaliar impacto da replicação na tolerância a falhas e uso de espaço.

### Hipótese
Replicação maior aumenta tolerância a falhas mas consome mais espaço. Com replicação=1, perda de DataNode causa falha do job.

### Configurações a Testar

**Arquivo**: `config/hdfs-site.xml`

#### Configuração A - Sem Redundância
```xml
<property>
    <name>dfs.replication</name>
    <value>1</value>
    <description>Sem redundância - teste de falha crítica</description>
</property>
```

#### Configuração B - Redundância Mínima (BASELINE)
```xml
<property>
    <name>dfs.replication</name>
    <value>2</value>
    <description>Tolerância a 1 falha</description>
</property>
```

### Passos para Executar

```bash
# TESTE COM REPLICAÇÃO = 1

# 1. Editar config/hdfs-site.xml
<dfs.replication>1</dfs.replication>

# 2. Reiniciar cluster
docker-compose restart

# 3. Upload arquivo de teste
docker exec -it hadoop-namenode /scripts/generate-test-data.sh 500

# 4. Verificar replicação
docker exec -it hadoop-namenode bash
hdfs fsck /input/wordcount-input.txt -files -blocks -locations
# Note em qual DataNode os blocos estão

# 5. Iniciar WordCount
cd /wordcount
./run-wordcount.sh &

# 6. Durante execução (após 30s), parar DataNode que contém dados
# No terminal 2:
docker stop hadoop-datanode1  # ou datanode2, dependendo de onde estão os blocos

# 7. Observar falha do job
# RESULTADO ESPERADO: Job FALHA com "Block missing" ou similar

# 8. Reiniciar DataNode
docker start hadoop-datanode1

# TESTE COM REPLICAÇÃO = 2

# 9. Editar config/hdfs-site.xml
<dfs.replication>2</dfs.replication>

# 10. Reiniciar cluster
docker-compose restart

# 11. Upload arquivo de teste
docker exec -it hadoop-namenode /scripts/generate-test-data.sh 500

# 12. Verificar que blocos estão em AMBOS DataNodes
hdfs fsck /input/wordcount-input.txt -files -blocks -locations

# 13. Iniciar WordCount
./run-wordcount.sh &

# 14. Parar 1 DataNode durante execução
docker stop hadoop-datanode1

# 15. Observar recuperação
# RESULTADO ESPERADO: Job CONTINUA, tasks re-escalonadas

# 16. Medir overhead de recuperação
```

### Métricas a Coletar

| Métrica | Replicação = 1 | Replicação = 2 |
|---------|----------------|----------------|
| Espaço usado (MB) | | |
| Comportamento ao parar 1 DataNode | FALHA / SUCESSO | FALHA / SUCESSO |
| Tempo de detecção de falha (s) | N/A | |
| Tempo de re-escalonamento (s) | N/A | |
| Overhead de tempo total (%) | N/A | |
| Tasks re-executadas | N/A | |

### Análise Esperada

**Replicação = 1:**
- ✅ Economia de 50% de espaço
- ❌ Sem tolerância a falhas
- ❌ Job falha se DataNode com blocos cair
- 🎯 Uso: Apenas para dados temporários ou não-críticos

**Replicação = 2:**
- ✅ Tolerância a 1 falha de DataNode
- ✅ Job continua mesmo com falha
- ❌ Usa 2x espaço
- ⏱️ Overhead de 20-30% em caso de falha (re-escalonamento)
- 🎯 Uso: Adequado para cluster pequeno (2 DataNodes)

---

## 🧪 Experimento 3: Memória dos Containers e Paralelismo

### Objetivo
Avaliar impacto da memória disponível no paralelismo e tempo de execução.

### Hipótese
Mais memória permite mais containers paralelos, reduzindo tempo total. Menos memória limita paralelismo mas evita contenção de recursos.

### Configurações a Testar

**Arquivos**: `config/yarn-site.xml` e `config/mapred-site.xml`

#### Configuração A - Recursos Limitados

**yarn-site.xml:**
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>1536</value>
</property>
```

**mapred-site.xml:**
```xml
<property>
    <name>mapreduce.map.memory.mb</name>
    <value>256</value>
</property>
<property>
    <name>mapreduce.map.java.opts</name>
    <value>-Xmx200m</value>
</property>
<property>
    <name>mapreduce.reduce.memory.mb</name>
    <value>256</value>
</property>
<property>
    <name>mapreduce.reduce.java.opts</name>
    <value>-Xmx200m</value>
</property>
<property>
    <name>yarn.app.mapreduce.am.resource.mb</name>
    <value>512</value>
</property>
```

**Cálculo de capacidade:**
```
NodeManager: 1536 MB
- ApplicationMaster: 512 MB
- Restam: 1024 MB
- Com 256 MB/task → 4 tasks paralelos por NodeManager
- Com 2 DataNodes → 8 tasks paralelos no cluster
```

#### Configuração B - Recursos Moderados (BASELINE)

**yarn-site.xml:**
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>2048</value>
</property>
```

**mapred-site.xml:**
```xml
<property>
    <name>mapreduce.map.memory.mb</name>
    <value>512</value>
</property>
<property>
    <name>mapreduce.map.java.opts</name>
    <value>-Xmx384m</value>
</property>
<property>
    <name>yarn.app.mapreduce.am.resource.mb</name>
    <value>1024</value>
</property>
```

**Capacidade:**
```
NodeManager: 2048 MB
- ApplicationMaster: 1024 MB
- Restam: 1024 MB
- Com 512 MB/task → 2 tasks paralelos por NodeManager
- Total: 4 tasks paralelos no cluster
```

#### Configuração C - Recursos Abundantes

**yarn-site.xml:**
```xml
<property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>4096</value>
</property>
```

**mapred-site.xml:**
```xml
<property>
    <name>mapreduce.map.memory.mb</name>
    <value>512</value>
</property>
```

**Capacidade:**
```
NodeManager: 4096 MB
- ApplicationMaster: 1024 MB
- Restam: 3072 MB
- Com 512 MB/task → 6 tasks paralelos por NodeManager
- Total: 12 tasks paralelos no cluster
```

### Passos para Executar

```bash
# 1. Editar configurações
vim config/yarn-site.xml
vim config/mapred-site.xml

# 2. Reiniciar cluster
docker-compose restart

# 3. Verificar recursos disponíveis
docker exec -it hadoop-namenode bash
yarn node -list

# 4. Executar WordCount
cd /wordcount
./run-wordcount.sh

# 5. DURANTE EXECUÇÃO, observar paralelismo
# Em outro terminal:
watch -n 2 'docker exec hadoop-namenode yarn application -list -appStates RUNNING'

# Ou via interface web: http://localhost:8088
# Applications → [seu job] → Tasks
# Observar número de tasks "Running" simultaneamente

# 6. Coletar métricas após conclusão
```

### Métricas a Coletar

| Métrica | Config A (Limitado) | Config B (Moderado) | Config C (Abundante) |
|---------|---------------------|---------------------|----------------------|
| Memória NodeManager (MB) | 1536 | 2048 | 4096 |
| Memória Map Task (MB) | 256 | 512 | 512 |
| Capacidade teórica (tasks) | 8 | 4 | 12 |
| Map tasks paralelos (pico observado) | | | |
| Tempo total (min:seg) | | | |
| Tempo map phase | | | |
| Uso de memória (docker stats) | | | |

### Análise Esperada

- **Config A**: Mais paralelismo, tasks menores, possível degradação se memória insuficiente
- **Config B**: Balanceado
- **Config C**: Máximo paralelismo, pode não melhorar se I/O é gargalo

---

## 🧪 Experimento 4: Número de Reduce Tasks

### Objetivo
Avaliar impacto do número de reduce tasks no tempo de execução e saída.

### Configurações a Testar

**Arquivo**: `config/mapred-site.xml`

```xml
<!-- Teste 1: Reduce único -->
<property>
    <name>mapreduce.job.reduces</name>
    <value>1</value>
</property>

<!-- Teste 2: 2 Reduces (baseline) -->
<property>
    <name>mapreduce.job.reduces</name>
    <value>2</value>
</property>

<!-- Teste 3: 4 Reduces -->
<property>
    <name>mapreduce.job.reduces</name>
    <value>4</value>
</property>
```

### Passos para Executar

```bash
# Para cada configuração:

# 1. Editar mapred-site.xml
# 2. Reiniciar: docker-compose restart
# 3. Executar WordCount
# 4. Verificar arquivos de saída:
hdfs dfs -ls /output

# Com 1 reduce: part-r-00000
# Com 2 reduces: part-r-00000, part-r-00001
# Com 4 reduces: part-r-00000, part-r-00001, part-r-00002, part-r-00003
```

### Métricas a Coletar

| Métrica | 1 Reduce | 2 Reduces | 4 Reduces |
|---------|----------|-----------|-----------|
| Arquivos de saída | 1 | 2 | 4 |
| Tempo reduce phase | | | |
| Tempo total | | | |
| Reduces paralelos (pico) | 1 | 2 | 4 |
| Tamanho médio por arquivo | | | |

### Análise

- **1 reduce**: Saída única, sem paralelismo na fase reduce
- **2 reduces**: Paralelismo moderado, 2 arquivos de saída
- **4 reduces**: Máximo paralelismo, mas overhead pode não compensar com dados pequenos

---

## 🧪 Experimento 5: Execução Especulativa

### Objetivo
Avaliar benefício da execução especulativa em cenários com nós lentos.

### Configurações a Testar

**Arquivo**: `config/mapred-site.xml`

#### Configuração A - Especulativa Habilitada (BASELINE)
```xml
<property>
    <name>mapreduce.map.speculative</name>
    <value>true</value>
</property>
<property>
    <name>mapreduce.reduce.speculative</name>
    <value>true</value>
</property>
```

#### Configuração B - Especulativa Desabilitada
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

### Cenários de Teste

#### Cenário 1: Cluster Normal

```bash
# Ambas configurações, cluster normal
# Medir tempo base
```

#### Cenário 2: DataNode Lento (Simulado)

```bash
# 1. Iniciar WordCount
./run-wordcount.sh &

# 2. Em outro terminal, simular DataNode lento
# Instalar stress (primeira vez):
docker exec -it hadoop-datanode1 bash
apt-get update && apt-get install -y stress

# Durante map phase (após 30s de execução):
docker exec -it hadoop-datanode1 stress --cpu 4 --timeout 120s

# 3. Observar comportamento:
# - Com especulativa=true: Tasks duplicadas devem aparecer
# - Com especulativa=false: Aguarda task lenta terminar
```

### Métricas a Coletar

| Métrica | Especulativa ON + Normal | Especulativa OFF + Normal | Especulativa ON + Lento | Especulativa OFF + Lento |
|---------|--------------------------|---------------------------|-------------------------|--------------------------|
| Tempo total | | | | |
| Tasks duplicadas | | | | |
| Tasks killed (especulação) | | | | |

---

## 🧪 Experimento 6 (BÔNUS): Combiner

### Objetivo
Avaliar impacto do combiner no tráfego de rede e performance.

### Como Testar

**Modificar WordCount.java:**

```java
// Versão SEM combiner
// Comentar linha:
// job.setCombinerClass(IntSumReducer.class);

// Versão COM combiner (atual)
job.setCombinerClass(IntSumReducer.class);
```

### Passos

```bash
# 1. Editar WordCount.java
# 2. Recompilar
./compile.sh

# 3. Executar
./run-wordcount.sh

# 4. Verificar contadores no JobHistory:
# - Combine input records
# - Combine output records
# - Reduce input records (muito maior SEM combiner)
```

### Métricas

| Métrica | SEM Combiner | COM Combiner | Redução (%) |
|---------|--------------|--------------|-------------|
| Map output records | | | |
| Combine input records | N/A | | |
| Combine output records | N/A | | |
| Reduce input records | | | |
| Tempo shuffle | | | |
| Tempo total | | | |

---

## 📊 Template de Tabela Resumo para Relatório

```
TABELA RESUMO - TODOS OS EXPERIMENTOS

| Experimento | Configuração | Tempo (s) | Observações |
|-------------|--------------|-----------|-------------|
| 1. Blocksize | 64 MB | | |
| 1. Blocksize | 128 MB (baseline) | | |
| 1. Blocksize | 256 MB | | |
| 2. Replicação | 1 | | Falha ao parar DataNode |
| 2. Replicação | 2 (baseline) | | Tolerou falha |
| 3. Memória | 1536 MB | | Mais paralelismo |
| 3. Memória | 2048 MB (baseline) | | |
| 3. Memória | 4096 MB | | |
| 4. Reduces | 1 | | 1 arquivo saída |
| 4. Reduces | 2 (baseline) | | 2 arquivos saída |
| 4. Reduces | 4 | | 4 arquivos saída |
| 5. Especulativa | ON + Normal | | |
| 5. Especulativa | OFF + Lento | | Muito mais lento |
| 5. Especulativa | ON + Lento | | Recuperou com duplicação |
```

---

## 🎯 Checklist para Cada Experimento

- [ ] Documentar objetivo e hipótese
- [ ] Anotar configuração exata (valores, arquivos)
- [ ] Tirar screenshot da configuração
- [ ] Executar experimento 2-3 vezes (validar resultados)
- [ ] Coletar métricas do JobHistory
- [ ] Tirar screenshot das interfaces (YARN, JobHistory)
- [ ] Tirar screenshot de `hdfs dfsadmin -report` (se relevante)
- [ ] Salvar logs importantes
- [ ] Calcular médias/desvios
- [ ] Analisar resultados vs. hipótese
- [ ] Explicar tecnicamente comportamento observado
- [ ] Documentar conclusões e recomendações

---

## 💡 Dicas para o Relatório

### Gráficos Úteis

1. **Tempo de Execução vs. Configuração**
   - Gráfico de barras comparando tempos

2. **Paralelismo vs. Tempo**
   - Scatter plot: Número de tasks paralelos vs. Tempo total

3. **Uso de Recursos ao Longo do Tempo**
   - Linha do tempo mostrando memória/CPU

4. **Distribuição de Tempo por Fase**
   - Gráfico de pizza: % tempo em Map, Shuffle, Reduce

### Análises Importantes

1. **Trade-offs Identificados**
   - Exemplo: Paralelismo vs. Overhead
   - Exemplo: Redundância vs. Espaço

2. **Limitações Observadas**
   - Gargalos (I/O disco, rede, CPU?)
   - Pontos de diminishing returns

3. **Recomendações Práticas**
   - Configuração ideal para este tipo de workload
   - Quando usar cada configuração

4. **Lições sobre Sistemas Distribuídos**
   - Tolerância a falhas
   - Escalabilidade
   - CAP theorem na prática

---

Boa sorte com seus experimentos! 🚀
