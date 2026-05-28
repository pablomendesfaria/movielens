# Runbook Operacional

## 1. Preparar Ambiente

Copie `.env.example` para `.env` e preencha os valores reais localmente.

```powershell
Copy-Item .env.example .env
```

O `.env` deve conter:

```text
GCP_PROJECT_ID
GCS_MOVIELENS_PREFIX
BQ_LOCATION
BQ_RAW_DATASET
BQ_ANALYTICS_DATASET
METABASE_PORT
```

Não versione `.env`, chaves JSON de service account, nomes reais de bucket ou
prefixos reais de GCS.

## 2. Baixar Dataset

Baixe `ml_belief_2024_data_release_2.zip` da fonte oficial:

https://grouplens.org/datasets/movielens/ml_belief_2024/

Extraia os CSVs para `data/raw` e confirme a presença dos arquivos:

- `movies.csv`
- `user_rating_history.csv`
- `ratings_for_additional_users.csv`
- `belief_data.csv`
- `movie_elicitation_set.csv`
- `user_recommendation_history.csv`

## 3. Validar Arquivos Raw

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\validate_raw_files.ps1 -Root .\data\raw
```

A validação confere presença dos arquivos, headers esperados, quantidade mínima
de linhas e hash SHA-256 para evidência local.

## 4. Publicar CSVs no GCS

Envie os seis CSVs para o prefixo configurado em `GCS_MOVIELENS_PREFIX`.

Exemplo em PowerShell, usando o `.env` local:

```powershell
Get-Content .env | ForEach-Object {
  if ($_ -match '^\s*([^#=]+)=(.*)$') {
    Set-Item -Path "Env:$($matches[1])" -Value $matches[2].Trim('"').Trim("'")
  }
}

gcloud storage cp ".\data\raw\*.csv" "$env:GCS_MOVIELENS_PREFIX/"
```

Mantenha os arquivos raw imutáveis. Para uma nova release do dataset, use outro
prefixo bronze.

## 5. Executar BigQuery

Execute todos os SQLs com:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_bigquery_sql.ps1
```

O script carrega `.env`, passa parâmetros nomeados ao BigQuery e executa:

1. `00_create_datasets.sql`
2. `01_external_tables.sql`
3. `02_staging_tables.sql`
4. `03_dimensions.sql`
5. `04_facts.sql`
6. `05_bi_views.sql`
7. `06_quality_checks.sql`

## 6. Validar Carga

O último SQL é o gate de qualidade. O resultado esperado de
`06_quality_checks.sql` é zero linhas.

Se houver linhas retornadas, trate cada uma antes de usar o dashboard como
fonte confiável.

Evidências recomendadas:

- data e horário da execução;
- datasets configurados em `.env`;
- saída do gate com zero falhas;
- contagens de `dim_movie`, `dim_user`, `bridge_movie_genre`,
  `fact_ratings`, `fact_beliefs`, `fact_recommendations` e
  `fact_elicitation_sets`.

## 7. Subir Metabase

Abra o Docker Desktop e aguarde o Docker Engine ficar disponível. Depois rode:

```powershell
docker compose up -d
```

Acesse `http://localhost:<METABASE_PORT>`.

## 8. Conectar BigQuery no Metabase

Use uma service account dedicada ao Metabase com:

- `BigQuery Data Viewer`
- `BigQuery Job User`
- `BigQuery Metadata Viewer`

Recomendações:

- limite a conexão ao dataset analítico;
- mantenha o JSON da service account fora do repositório;
- evite papéis amplos como `Owner`, `Editor` ou `BigQuery Admin`;
- revise sincronização de schema e refingerprinting para evitar custo
  desnecessário.

## 9. Dashboard

Use `docs/dashboard.md` como documentação funcional dos cartões e métricas do
dashboard.

## Critério de Pronto

- Arquivos raw validados localmente.
- CSVs publicados no prefixo GCS configurado.
- SQLs `00` a `06` executados com sucesso.
- Gate de qualidade retornou zero linhas.
- Metabase conectado com service account dedicada.
- Dashboard revisado contra as views documentadas.
- Nenhum valor real de GCP ou chave de service account foi versionado.
