# MovieLens Beliefs Analytics

Pipeline analítico end-to-end para o dataset **MovieLens Beliefs 2024**, com
ingestão em GCS, transformação no BigQuery, camada dimensional e dashboard no
Metabase.

## Objetivo

Construir uma base analítica para explorar ratings explícitos, crenças
elicitadas, recomendações e atividade de usuários do MovieLens. O projeto gera
tabelas analíticas e views de consumo para responder perguntas como:

- quais filmes têm maior volume e melhor avaliação;
- como as crenças de filmes vistos e não vistos se comportam;
- quais gêneros concentram mais respostas;
- como a atividade varia por tempo;
- como popularidade e qualidade se relacionam.

## Fonte de Dados

- Fonte oficial: [MovieLens Beliefs Dataset 2024](https://grouplens.org/datasets/movielens/ml_belief_2024/)
- Versão usada: `ml_belief_2024_data_release_2.zip`
- Atualização oficial considerada: 2025-02-08
- Arquivos esperados:
  - `movies.csv`
  - `user_rating_history.csv`
  - `ratings_for_additional_users.csv`
  - `belief_data.csv`
  - `movie_elicitation_set.csv`
  - `user_recommendation_history.csv`

Antes de redistribuir dados ou resultados, revise a licença no README oficial
do dataset.

## Arquitetura

```text
CSVs MovieLens
  -> GCS / camada bronze
  -> BigQuery / raw external tables
  -> BigQuery / staging tipado
  -> BigQuery / dimensões, bridge e fatos
  -> BigQuery / views para BI
  -> Metabase / dashboard
```

## Configuração

Copie `.env.example` para `.env` e preencha os valores reais localmente:

```powershell
Copy-Item .env.example .env
```

Variáveis esperadas:

```text
GCP_PROJECT_ID
GCS_MOVIELENS_PREFIX
BQ_LOCATION
BQ_RAW_DATASET
BQ_ANALYTICS_DATASET
METABASE_PORT
```

O `.env` não deve ser versionado. Valores reais de projeto, bucket, prefixo GCS
e chaves de service account devem permanecer fora do repositório.

## Execução Resumida

1. Baixe o zip oficial do GroupLens e descompacte os seis CSVs em `data/raw`.
2. Valide os arquivos locais:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\validate_raw_files.ps1 -Root .\data\raw
   ```

3. Envie os CSVs para o prefixo GCS configurado em `GCS_MOVIELENS_PREFIX`.
4. Execute os scripts BigQuery:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_bigquery_sql.ps1
   ```

5. Suba o Metabase local:

   ```powershell
   docker compose up -d
   ```

6. Acesse `http://localhost:<METABASE_PORT>` e conecte o BigQuery usando uma
   service account com permissões mínimas de leitura e execução de jobs.

## Estrutura

```text
docs/
  dashboard.md               # explicação dos gráficos do dashboard
  data-contract.md           # contrato dos dados, regras e qualidade
  kimball-modeling.md        # modelagem dimensional
  pipeline-architecture.md   # arquitetura, tecnologias e operação
  runbook.md                 # passo a passo operacional
scripts/
  run_bigquery_sql.ps1       # executa SQLs usando .env
  validate_raw_files.ps1     # valida arquivos brutos locais
sql/bigquery/
  00_create_datasets.sql
  01_external_tables.sql
  02_staging_tables.sql
  03_dimensions.sql
  04_facts.sql
  05_bi_views.sql
  06_quality_checks.sql
docker-compose.yml           # Metabase local
.env.example                 # placeholders sem segredos
```

## Documentação

- [Arquitetura e pipeline](docs/pipeline-architecture.md)
- [Contrato de dados](docs/data-contract.md)
- [Modelagem Kimball](docs/kimball-modeling.md)
- [Dashboard Metabase](docs/dashboard.md)
- [Runbook operacional](docs/runbook.md)

## Validação

O gate principal é `sql/bigquery/06_quality_checks.sql`. Ele deve retornar zero
linhas após a execução do pipeline.

O script `run_bigquery_sql.ps1` executa todos os SQLs de `00` a `06`, incluindo
o gate de qualidade. Para uma checagem manual rápida, consulte contagens das
tabelas principais e confirme que as views documentadas em `docs/dashboard.md`
existem no dataset analítico configurado no `.env`.
