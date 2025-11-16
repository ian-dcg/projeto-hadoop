# ⚡ Quick Start - Cluster Hadoop

Guia rápido para colocar o cluster funcionando em **10 minutos**.

---

## 🚀 Passo a Passo Rápido

### 1. Build da Imagem (5-10 minutos)

```bash
cd projeto-hadoop

docker-compose build
```

⏱️ **Aguarde**: Download do Hadoop (~600MB) + build (~5-10 min)

---

### 2. Iniciar Cluster (1 minuto)

```bash
docker-compose up -d
```

✅ **Verificar containers rodando:**
```bash
docker-compose ps
```

Deve mostrar 3 containers UP:
- `hadoop-namenode`
- `hadoop-datanode1`
- `hadoop-datanode2`

---

### 3. Aguardar Inicialização (30-60 segundos)

```bash
# Acompanhar logs do NameNode
docker logs -f hadoop-namenode

# Aguardar mensagens:
# [SUCCESS] NameNode iniciado com sucesso!
# [SUCCESS] ResourceManager iniciado com sucesso!

# Ctrl+C para sair
```

---

### 4. Verificar Saúde do Cluster

```bash
docker exec -it hadoop-namenode /scripts/check-cluster-health.sh
```

✅ **Esperado**: Health Score >= 80%

---

### 5. Acessar Interfaces Web

Abrir no navegador:

- **NameNode**: http://localhost:9870
  - Overview → Deve mostrar 2 DataNodes Live

- **ResourceManager**: http://localhost:8088
  - Cluster → Nodes → Deve mostrar 2 NodeManagers

---

### 6. Gerar Dados de Teste (1-2 minutos)

```bash
# Acessar container
docker exec -it hadoop-namenode bash

# Gerar arquivo de 500 MB
/scripts/generate-test-data.sh 500

# Verificar arquivo no HDFS
hdfs dfs -ls -h /input
```

---

### 7. Compilar WordCount (30 segundos)

```bash
# Dentro do container (já acessado no passo 6)
cd /wordcount

./compile.sh
```

✅ **Esperado**: `[SUCCESS] COMPILAÇÃO CONCLUÍDA COM SUCESSO!`

---

### 8. Executar WordCount (3-5 minutos)

```bash
./run-wordcount.sh
```

**Acompanhar progresso:**
- Terminal: Mostra progresso do job
- Web UI: http://localhost:8088

⏱️ **Tempo esperado**: 3-5 minutos para arquivo de 500MB

---

### 9. Verificar Resultado

```bash
# Listar saída
hdfs dfs -ls /output

# Ver primeiras 20 palavras
hdfs dfs -cat /output/part-r-* | head -20

# Top 10 palavras mais frequentes
hdfs dfs -cat /output/part-r-* | sort -k2 -nr | head -10
```

---

## ✅ Checklist de Sucesso

- [ ] 3 containers rodando (`docker-compose ps`)
- [ ] NameNode Web UI acessível (http://localhost:9870)
- [ ] 2 DataNodes Live no NameNode UI
- [ ] ResourceManager Web UI acessível (http://localhost:8088)
- [ ] 2 NodeManagers ativos no ResourceManager UI
- [ ] Arquivo de teste no HDFS (`hdfs dfs -ls /input`)
- [ ] WordCount compilado (`wordcount.jar` existe)
- [ ] Job WordCount executado com sucesso
- [ ] Resultados em `/output`

---

## 🆘 Problemas Comuns

### ❌ Containers não iniciam

```bash
# Verificar logs
docker-compose logs

# Aumentar memória Docker Desktop
# Settings → Resources → Memory: 8 GB

# Reiniciar
docker-compose down
docker-compose up -d
```

### ❌ NameNode em SafeMode

```bash
# Verificar
docker exec -it hadoop-namenode hdfs dfsadmin -safemode get

# Aguardar sair automaticamente (30-60s)
# Ou forçar (NÃO recomendado em produção):
docker exec -it hadoop-namenode hdfs dfsadmin -safemode leave
```

### ❌ DataNode não conecta

```bash
# Verificar logs
docker logs hadoop-datanode1

# Reiniciar DataNode
docker restart hadoop-datanode1

# Aguardar 30s e verificar NameNode UI
```

### ❌ WordCount falha com "Output directory exists"

```bash
# Remover diretório de saída
docker exec -it hadoop-namenode bash
hdfs dfs -rm -r /output

# Executar novamente
./run-wordcount.sh
```

---

## 🔄 Comandos Úteis

```bash
# Parar cluster
docker-compose stop

# Iniciar cluster
docker-compose start

# Reiniciar cluster
docker-compose restart

# Ver logs em tempo real
docker-compose logs -f

# Parar e remover containers (preserva dados)
docker-compose down

# Parar e remover TUDO (incluindo dados HDFS)
docker-compose down -v

# Acessar shell do NameNode
docker exec -it hadoop-namenode bash

# Acessar shell do DataNode
docker exec -it hadoop-datanode1 bash

# Ver uso de recursos
docker stats
```

---

## 📚 Próximos Passos

Agora que o cluster está funcionando:

1. **Ler documentação completa**: `README.md`
2. **Explorar interfaces web**: NameNode, ResourceManager, JobHistory
3. **Realizar experimentos**: Seguir guia em `EXPERIMENTOS.md`
4. **Testar tolerância a falhas**: Parar DataNodes durante execução
5. **Alterar configurações**: Testar diferentes valores
6. **Documentar resultados**: Para o relatório

---

## 🎯 Fluxo de Trabalho para Experimentos

```bash
# 1. Editar configuração
vim config/hdfs-site.xml

# 2. Reiniciar cluster
docker-compose restart

# 3. Aguardar cluster pronto
docker exec -it hadoop-namenode /scripts/check-cluster-health.sh

# 4. Gerar NOVO arquivo de teste (importante!)
docker exec -it hadoop-namenode /scripts/generate-test-data.sh 500

# 5. Executar WordCount
docker exec -it hadoop-namenode bash
cd /wordcount
./run-wordcount.sh

# 6. Coletar métricas
# - JobHistory: http://localhost:19888
# - Screenshots
# - Contadores

# 7. Documentar resultados
```

---

## 💡 Dicas

- **Sempre gere arquivo de teste NOVO** após alterar `dfs.blocksize` (para aplicar novo tamanho)
- **Tire screenshots** das interfaces web para o relatório
- **Documente cada experimento** imediatamente (fácil esquecer detalhes)
- **Execute cada teste 2-3 vezes** para validar resultados
- **Use `time`** antes dos comandos para medir tempo: `time ./run-wordcount.sh`

---

## 📞 Ajuda

- **README.md**: Documentação completa
- **EXPERIMENTOS.md**: Guia detalhado de experimentos
- **Docker logs**: `docker logs [container]`
- **Hadoop logs**: `/opt/hadoop/logs/` dentro dos containers
- **Health check**: `/scripts/check-cluster-health.sh`

---

**Pronto para começar!** 🎉

Execute os comandos acima e em 10 minutos você terá um cluster Hadoop completo rodando.
