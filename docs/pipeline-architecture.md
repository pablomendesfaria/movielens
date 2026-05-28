# Arquitetura e Pipeline

## Visão Geral

O projeto implementa um pipeline analítico em camadas para o dataset MovieLens
Beliefs. A fonte é um snapshot estático de CSVs, portanto CDC não se aplica
nesta versão.

```text
data/raw
  -> validação local
  -> GCS bronze
  -> BigQuery raw external tables
  -> BigQuery staging tipado
  -> BigQuery marts dimensionais
  -> BigQuery views de BI
  -> Metabase
```

## Tecnologias

| Tecnologia | Uso |
|---|---|
| PowerShell | Validação local e execução dos SQLs |
| GCS | Armazenamento bronze dos CSVs |
| BigQuery | External tables, staging, marts e views de consumo |
| SQL BigQuery | Tipagem, limpeza, modelagem e métricas |
| Docker Compose | Execução local do Metabase |
| Metabase | Visualização e dashboard |

## Configuração

Os valores reais de ambiente ficam em `.env`, que não deve ser versionado. O
arquivo `.env.example` documenta as variáveis esperadas:

```text
GCP_PROJECT_ID
GCS_MOVIELENS_PREFIX
BQ_LOCATION
BQ_RAW_DATASET
BQ_ANALYTICS_DATASET
METABASE_PORT
```

O script `scripts/run_bigquery_sql.ps1` carrega o `.env`, valida as variáveis
obrigatórias e passa os valores ao BigQuery como parâmetros nomeados. Os SQLs
não devem conter project id, bucket ou prefixo real.

## Camadas

### Raw

External tables no BigQuery sobre os CSVs no GCS. Todas as colunas permanecem
como `STRING` para preservar o arquivo original e adiar decisões de tipagem.

Arquivos esperados:

- `movies.csv`
- `user_rating_history.csv`
- `ratings_for_additional_users.csv`
- `belief_data.csv`
- `movie_elicitation_set.csv`
- `user_recommendation_history.csv`

### Staging

Tabelas tipadas no BigQuery. Esta camada:

- renomeia colunas para `snake_case`;
- converte ids, datas e timestamps;
- classifica sentinelas como `NA` e `-1`;
- preserva campos de status para auditoria;
- não aplica agregações de negócio.

### Marts Dimensionais

Modelo analítico em estilo Kimball:

- dimensões conformadas: `dim_movie`, `dim_user`;
- bridge multivalorada: `bridge_movie_genre`;
- fatos: `fact_beliefs`, `fact_ratings`, `fact_recommendations`,
  `fact_elicitation_sets`.

### Views de BI

Views de consumo simplificam o uso no Metabase e evitam repetir SQL complexo no
dashboard. Elas cobrem KPIs, rankings, gêneros, heatmaps, evolução temporal, distribuição de
confiança e dispersão popularidade vs qualidade.

## Fluxo Operacional

1. Baixar o zip oficial do GroupLens.
2. Extrair os seis CSVs em `data/raw`.
3. Rodar `scripts/validate_raw_files.ps1`.
4. Publicar os CSVs no prefixo GCS configurado no `.env`.
5. Rodar `scripts/run_bigquery_sql.ps1`.
6. Confirmar que `06_quality_checks.sql` retorna zero linhas.
7. Subir o Metabase via Docker Compose.
8. Conectar o BigQuery ao Metabase e criar/atualizar o dashboard.

## Metabase e Permissões

O Metabase deve usar uma service account dedicada. As permissões usadas no
projeto são:

- `BigQuery Data Viewer`
- `BigQuery Job User`
- `BigQuery Metadata Viewer`

Recomendações:

- limitar a conexão ao dataset analítico;
- manter o JSON da service account fora do repositório;
- evitar papéis amplos como `Owner`, `Editor` ou `BigQuery Admin`;
- evitar auto-refresh agressivo no dashboard;
- revisar sincronizações e refingerprinting para controlar custo.

## Qualidade

O gate operacional é `sql/bigquery/06_quality_checks.sql`. Ele valida:

- fontes raw não vazias;
- unicidade dos grãos declarados;
- integridade entre fatos e dimensões;
- faixas válidas para ratings, predições e certeza;
- aplicabilidade condicional dos campos de belief;
- consistência de placeholders de filmes;
- plausibilidade de `release_year`.

O resultado esperado é zero linhas. Qualquer linha retornada deve ser tratada
antes de usar o dashboard como fonte confiável.
