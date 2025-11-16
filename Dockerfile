# ========================================
# Dockerfile para Cluster Hadoop
# ========================================
# Base: Ubuntu 20.04 com Java 8 e Hadoop 3.3.6
# Uso: Cria imagem customizada para namenode e datanodes
# ========================================

FROM ubuntu:20.04

# Evitar prompts durante instalação
ENV DEBIAN_FRONTEND=noninteractive

# Metadados da imagem
LABEL maintainer="PSPD Lab - Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)"
LABEL description="Hadoop 3.3.6 cluster image for distributed computing experiments"

# ========================================
# INSTALAÇÃO DE DEPENDÊNCIAS
# ========================================

RUN apt-get update && apt-get install -y \
    openjdk-8-jdk \
    wget \
    ssh \
    rsync \
    vim \
    net-tools \
    iputils-ping \
    netcat \
    && rm -rf /var/lib/apt/lists/*

# ========================================
# CONFIGURAÇÃO DE VARIÁVEIS DE AMBIENTE - JAVA
# ========================================

# Detectar JAVA_HOME automaticamente baseado no binário java instalado
# Funciona em qualquer arquitetura (AMD64, ARM64, etc)
RUN DETECTED_JAVA=$(dirname $(dirname $(readlink -f $(which java)))) && \
    ln -sf ${DETECTED_JAVA} /usr/lib/jvm/default-java && \
    echo "Arquitetura: $(dpkg --print-architecture)" && \
    echo "Java detectado em: ${DETECTED_JAVA}"

# Definir JAVA_HOME apontando para o link simbólico
ENV JAVA_HOME=/usr/lib/jvm/default-java
ENV PATH=$PATH:$JAVA_HOME/bin

# Hadoop Home - diretório base da instalação
ENV HADOOP_VERSION=3.3.6
ENV HADOOP_HOME=/opt/hadoop
ENV HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
ENV PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin

# Variáveis para HDFS
ENV HDFS_NAMENODE_USER=root
ENV HDFS_DATANODE_USER=root
ENV HDFS_SECONDARYNAMENODE_USER=root

# Variáveis para YARN
ENV YARN_RESOURCEMANAGER_USER=root
ENV YARN_NODEMANAGER_USER=root

# ========================================
# DOWNLOAD E INSTALAÇÃO DO HADOOP
# ========================================

WORKDIR /opt

# Download do Hadoop 3.3.6 (versão estável recomendada)
RUN wget https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz \
    && tar -xzf hadoop-${HADOOP_VERSION}.tar.gz \
    && mv hadoop-${HADOOP_VERSION} hadoop \
    && rm hadoop-${HADOOP_VERSION}.tar.gz

# ========================================
# CONFIGURAÇÃO SSH (necessário para comunicação entre nós)
# ========================================

# Gerar chaves SSH sem senha para permitir comunicação automática entre containers
RUN ssh-keygen -t rsa -P '' -f ~/.ssh/id_rsa \
    && cat ~/.ssh/id_rsa.pub >> ~/.ssh/authorized_keys \
    && chmod 0600 ~/.ssh/authorized_keys

# Configurar SSH para aceitar conexões sem verificação de host
RUN echo "Host *" >> ~/.ssh/config \
    && echo "   StrictHostKeyChecking no" >> ~/.ssh/config \
    && echo "   UserKnownHostsFile=/dev/null" >> ~/.ssh/config

# ========================================
# CRIAÇÃO DE DIRETÓRIOS HADOOP
# ========================================

# Diretórios para armazenamento de dados do HDFS
RUN mkdir -p /hadoop/dfs/name \
    && mkdir -p /hadoop/dfs/data \
    && mkdir -p /hadoop/logs \
    && mkdir -p /hadoop/tmp

# ========================================
# CONFIGURAÇÃO DO JAVA_HOME NO HADOOP
# ========================================

# Detectar e configurar JAVA_HOME dinamicamente no hadoop-env.sh
RUN DETECTED_JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java)))) && \
    echo "# Java Configuration" >> $HADOOP_CONF_DIR/hadoop-env.sh && \
    echo "export JAVA_HOME=${DETECTED_JAVA_HOME}" >> $HADOOP_CONF_DIR/hadoop-env.sh && \
    echo "JAVA_HOME detectado: ${DETECTED_JAVA_HOME}"

# ========================================
# EXPOSIÇÃO DE PORTAS
# ========================================

# HDFS Ports
# 9870 - NameNode Web UI (principal interface de monitoramento)
# 9000 - NameNode IPC (comunicação interna)
# 9864 - DataNode Web UI
# 9866 - DataNode data transfer

# YARN Ports
# 8088 - ResourceManager Web UI (monitoramento de jobs)
# 8042 - NodeManager Web UI

# MapReduce History Server
# 19888 - JobHistory Web UI

EXPOSE 9870 9000 9864 9866 8088 8042 19888 8030 8031 8032 8033

# ========================================
# DIRETÓRIO DE TRABALHO
# ========================================

WORKDIR $HADOOP_HOME

# ========================================
# COMANDO PADRÃO
# ========================================

# Por padrão, inicia o serviço SSH (necessário para comunicação entre nós)
# Os scripts específicos de cada nó serão executados via docker-compose
CMD service ssh start && tail -f /dev/null
