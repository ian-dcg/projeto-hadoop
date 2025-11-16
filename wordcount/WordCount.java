/**
 * ========================================
 * WORDCOUNT - APLICAÇÃO MAPREDUCE
 * ========================================
 *
 * Descrição:
 * Aplicação clássica de MapReduce que conta ocorrências de palavras em arquivos de texto.
 *
 * Paradigma MapReduce:
 * 1. MAP: Processa cada linha, emite pares (palavra, 1)
 * 2. SHUFFLE: Framework agrupa por chave (palavra)
 * 3. REDUCE: Soma contagens para cada palavra
 *
 * Exemplo de execução:
 * Input:  "hadoop mapreduce hadoop"
 * Map:    (hadoop, 1), (mapreduce, 1), (hadoop, 1)
 * Shuffle: (hadoop, [1, 1]), (mapreduce, [1])
 * Reduce: (hadoop, 2), (mapreduce, 1)
 *
 * Autor: PSPD Lab - UnB
 * Alunos: Ian da Costa Gama (190125829) e Murilo Perazzo Barbosa Souto (190129221)
 * ========================================
 */

import java.io.IOException;
import java.util.StringTokenizer;

import org.apache.hadoop.conf.Configuration;
import org.apache.hadoop.fs.Path;
import org.apache.hadoop.io.IntWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Job;
import org.apache.hadoop.mapreduce.Mapper;
import org.apache.hadoop.mapreduce.Reducer;
import org.apache.hadoop.mapreduce.lib.input.FileInputFormat;
import org.apache.hadoop.mapreduce.lib.output.FileOutputFormat;

public class WordCount {

    /**
     * ========================================
     * CLASSE MAPPER
     * ========================================
     *
     * Responsabilidades:
     * - Recebe linhas de texto como entrada
     * - Quebra cada linha em palavras (tokens)
     * - Emite pares (palavra, 1) para cada palavra encontrada
     *
     * Genéricos:
     * - KEYIN:    Object (offset da linha no arquivo - ignorado)
     * - VALUEIN:  Text (linha de texto)
     * - KEYOUT:   Text (palavra)
     * - VALUEOUT: IntWritable (contador = 1)
     * ========================================
     */
    public static class TokenizerMapper extends Mapper<Object, Text, Text, IntWritable> {

        // Constante reutilizável para eficiência (evita criar novo objeto para cada palavra)
        private final static IntWritable one = new IntWritable(1);

        // Objeto Text reutilizável para armazenar palavra
        private Text word = new Text();

        /**
         * Método map - chamado para cada linha do arquivo de entrada
         *
         * @param key     Offset da linha (não usado)
         * @param value   Linha de texto
         * @param context Contexto para emitir pares chave-valor
         */
        public void map(Object key, Text value, Context context)
                throws IOException, InterruptedException {

            // Converter Text para String
            String line = value.toString();

            // Quebrar linha em palavras (tokens)
            // Delimitadores: espaços, tabs, newlines, pontuação
            StringTokenizer tokenizer = new StringTokenizer(line);

            // Processar cada palavra (token)
            while (tokenizer.hasMoreTokens()) {
                String token = tokenizer.nextToken();

                // Normalização:
                // 1. Converter para minúsculas (case-insensitive)
                // 2. Remover caracteres não-alfanuméricos (pontuação)
                String cleanToken = token.toLowerCase().replaceAll("[^a-z0-9]", "");

                // Ignorar tokens vazios (após limpeza)
                if (!cleanToken.isEmpty()) {
                    // Atualizar objeto Text reutilizável
                    word.set(cleanToken);

                    // Emitir par (palavra, 1)
                    // Isso significa: "encontrei esta palavra 1 vez"
                    context.write(word, one);
                }
            }
        }
    }

    /**
     * ========================================
     * CLASSE REDUCER
     * ========================================
     *
     * Responsabilidades:
     * - Recebe grupos (palavra, [lista de contagens])
     * - Soma todas as contagens para cada palavra
     * - Emite resultado final (palavra, total)
     *
     * Genéricos:
     * - KEYIN:    Text (palavra)
     * - VALUEIN:  IntWritable (lista de contagens)
     * - KEYOUT:   Text (palavra)
     * - VALUEOUT: IntWritable (contagem total)
     *
     * Exemplo:
     * Input para reduce:  ("hadoop", [1, 1, 1, 1])
     * Output do reduce:   ("hadoop", 4)
     * ========================================
     */
    public static class IntSumReducer extends Reducer<Text, IntWritable, Text, IntWritable> {

        // Objeto IntWritable reutilizável para resultado
        private IntWritable result = new IntWritable();

        /**
         * Método reduce - chamado para cada palavra única
         *
         * @param key     Palavra
         * @param values  Lista de contagens (1, 1, 1, ...)
         * @param context Contexto para emitir resultado
         */
        public void reduce(Text key, Iterable<IntWritable> values, Context context)
                throws IOException, InterruptedException {

            int sum = 0;

            // Somar todas as contagens
            // Cada valor é tipicamente 1 (do mapper)
            // Exemplo: [1, 1, 1, 1] → sum = 4
            for (IntWritable val : values) {
                sum += val.get();
            }

            // Atualizar objeto reutilizável com soma
            result.set(sum);

            // Emitir resultado final: (palavra, contagem_total)
            context.write(key, result);
        }
    }

    /**
     * ========================================
     * MÉTODO MAIN - DRIVER DO JOB
     * ========================================
     *
     * Responsabilidades:
     * - Configurar o job MapReduce
     * - Definir classes Mapper e Reducer
     * - Definir tipos de entrada/saída
     * - Especificar caminhos de input/output
     * - Submeter job ao cluster
     * ========================================
     */
    public static void main(String[] args) throws Exception {

        // Validar argumentos
        if (args.length != 2) {
            System.err.println("Uso: WordCount <input_path> <output_path>");
            System.err.println("");
            System.err.println("Exemplos:");
            System.err.println("  hadoop jar wordcount.jar WordCount /input /output");
            System.err.println("  hadoop jar wordcount.jar WordCount /input/arquivo.txt /output");
            System.exit(2);
        }

        // ========================================
        // CONFIGURAÇÃO DO JOB
        // ========================================

        // Criar configuração padrão do Hadoop
        Configuration conf = new Configuration();

        // Configurações opcionais para tunning (podem ser ajustadas para experimentos)
        // Descomentar e ajustar conforme necessário:

        // // Memória para map tasks (sobrescreve mapred-site.xml)
        // conf.set("mapreduce.map.memory.mb", "512");

        // // Memória para reduce tasks
        // conf.set("mapreduce.reduce.memory.mb", "512");

        // // Número de reduce tasks (sobrescreve mapred-site.xml)
        // conf.set("mapreduce.job.reduces", "2");

        // Criar job com nome descritivo
        Job job = Job.getInstance(conf, "WordCount - PSPD Lab");

        // Definir JAR principal (classe que contém main)
        job.setJarByClass(WordCount.class);

        // ========================================
        // DEFINIR CLASSES MAPPER E REDUCER
        // ========================================

        // Classe Mapper
        job.setMapperClass(TokenizerMapper.class);

        // Combiner (opcional, mas MUITO recomendado)
        // Combiner = "mini-reducer" que roda localmente após cada map
        // Reduz DRASTICAMENTE tráfego de rede durante shuffle
        //
        // Exemplo de benefício do Combiner:
        // Sem combiner:
        //   Map output: (hadoop,1), (hadoop,1), (hadoop,1), (hadoop,1)
        //   Network:    Transfere 4 pares pela rede
        //
        // Com combiner:
        //   Map output: (hadoop,1), (hadoop,1), (hadoop,1), (hadoop,1)
        //   Combiner:   (hadoop,4)  [executa localmente]
        //   Network:    Transfere 1 par pela rede
        //
        // IMPORTANTE: Combiner só pode ser usado se operação for ASSOCIATIVA e COMUTATIVA
        // Soma (nosso caso) é associativa e comutativa → Pode usar mesmo Reducer
        job.setCombinerClass(IntSumReducer.class);

        // Classe Reducer
        job.setReducerClass(IntSumReducer.class);

        // ========================================
        // DEFINIR TIPOS DE SAÍDA
        // ========================================

        // Tipo da chave de saída (Text = palavra)
        job.setOutputKeyClass(Text.class);

        // Tipo do valor de saída (IntWritable = contagem)
        job.setOutputValueClass(IntWritable.class);

        // ========================================
        // DEFINIR CAMINHOS DE INPUT/OUTPUT
        // ========================================

        // Diretório/arquivo de entrada (pode ser múltiplos)
        FileInputFormat.addInputPath(job, new Path(args[0]));

        // Diretório de saída (DEVE NÃO EXISTIR - será criado)
        FileOutputFormat.setOutputPath(job, new Path(args[1]));

        // ========================================
        // SUBMETER JOB E AGUARDAR CONCLUSÃO
        // ========================================

        // Submeter job ao cluster
        // waitForCompletion(true):
        //   - true = modo verbose (mostra progresso)
        //   - Retorna true se job completou com sucesso
        //   - Retorna false se job falhou
        boolean success = job.waitForCompletion(true);

        // Retornar código de saída apropriado
        // 0 = sucesso, 1 = falha
        System.exit(success ? 0 : 1);
    }

    /**
     * ========================================
     * NOTAS SOBRE TUNNING E EXPERIMENTOS
     * ========================================
     *
     * Para o relatório, você pode experimentar:
     *
     * 1. NÚMERO DE REDUCE TASKS:
     *    - Adicionar conf.set("mapreduce.job.reduces", "N")
     *    - Testar N = 1, 2, 4
     *    - Comparar tempo de execução e número de arquivos de saída
     *
     * 2. COMBINER:
     *    - Comentar linha job.setCombinerClass()
     *    - Comparar tráfego de rede (ver counters: "Combine input records")
     *    - Medir impacto no tempo total
     *
     * 3. MEMÓRIA DE TASKS:
     *    - Ajustar mapreduce.map.memory.mb e reduce.memory.mb
     *    - Observar quantos tasks paralelos executam
     *    - Verificar se há spills (ver counters)
     *
     * 4. COMPRESSÃO:
     *    - Adicionar conf.set("mapreduce.output.fileoutputformat.compress", "true")
     *    - Adicionar conf.set("mapreduce.output.fileoutputformat.compress.codec",
     *                         "org.apache.hadoop.io.compress.GzipCodec")
     *    - Comparar tamanho da saída
     *
     * 5. ANÁLISE DE COUNTERS:
     *    - Ver interface JobHistory após execução
     *    - Counters importantes:
     *      * Map input records: Quantas linhas processadas
     *      * Map output records: Quantos pares (palavra,1) emitidos
     *      * Combine input records: Quantos pares entraram no combiner
     *      * Combine output records: Quantos pares saíram do combiner
     *      * Reduce input records: Quantos pares chegaram no reduce
     *      * Spilled Records: Quantos spills para disco (I/O overhead)
     *
     * ========================================
     */
}
