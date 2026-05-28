# Contrato de Dados

## Fonte

Fonte oficial: https://grouplens.org/datasets/movielens/ml_belief_2024/

Versão usada: `ml_belief_2024_data_release_2.zip`.

O README oficial informa que a atualização de 2025-02-08 ampliou a cobertura de
`movies.csv` e adicionou ratings para usuários adicionais presentes no dataset.

Os arquivos são CSV com header único, vírgula como delimitador e encoding
UTF-8. Campos com vírgula são escapados com aspas duplas.

A fonte é um snapshot estático. CDC não se aplica nesta versão; uma nova
release deve ser publicada em novo prefixo bronze em vez de sobrescrever os
arquivos atuais.

## Arquivos Raw

As external tables raw mantêm todas as colunas como `STRING`.

### `movies.csv`

Grão: um filme por linha.

| Coluna | Tipo raw | Tipo staging | Observação |
|---|---:|---:|---|
| `movieId` | STRING | INT64 | Id do filme no MovieLens |
| `title` | STRING | STRING | Pode conter ano no final entre parênteses |
| `genres` | STRING | STRING | Lista de gêneros separada por `|` |

Gêneros oficiais incluem `Action`, `Adventure`, `Animation`, `Children's`,
`Comedy`, `Crime`, `Documentary`, `Drama`, `Fantasy`, `Film-Noir`, `Horror`,
`Musical`, `Mystery`, `Romance`, `Sci-Fi`, `Thriller`, `War`, `Western` e
`(no genres listed)`.

### `user_rating_history.csv`

Grão: um rating explícito de um usuário para um filme.

| Coluna | Tipo raw | Tipo staging | Observação |
|---|---:|---:|---|
| `userId` | STRING | INT64 | Usuário anonimizado |
| `movieId` | STRING | INT64 | Id do filme |
| `rating` | STRING | FLOAT64 | Escala de 0.5 a 5.0, com meio ponto |
| `tstamp` | STRING | TIMESTAMP | Epoch em segundos convertido para `rated_at` |

### `ratings_for_additional_users.csv`

Grão: um rating explícito de um usuário adicional para um filme.

Tem o mesmo schema de `user_rating_history.csv` e é unido a ele na construção
de `fact_ratings`.

### `belief_data.csv`

Grão: uma elicitação de crença apresentada a um usuário para um filme.

| Coluna | Tipo raw | Tipo staging | Observação |
|---|---:|---:|---|
| `userId` | STRING | INT64 | Usuário anonimizado |
| `movieId` | STRING | INT64 | Id do filme |
| `isSeen` | STRING | INT64 | `-1` sem resposta, `0` não visto, `1` visto |
| `watchDate` | STRING | DATE | Data aproximada informada pelo usuário quando `isSeen = 1` |
| `userElicitRating` | STRING | FLOAT64 | Nota para filme visto; 0.5 a 5.0 em meio ponto |
| `userPredictRating` | STRING | FLOAT64 | Nota esperada para filme não visto; 0.5 a 5.0 em meio ponto |
| `userCertainty` | STRING | FLOAT64 | Certeza da nota esperada; 1.0 a 5.0 em ponto inteiro |
| `tstamp` | STRING | TIMESTAMP | Epoch em segundos convertido para `elicited_at` |
| `movie_idx` | STRING | INT64 | Posição do filme no contexto de elicitação |
| `source` | STRING | INT64 | Bucket de origem da elicitação |
| `systemPredictRating` | STRING | FLOAT64 | Nota prevista pelo sistema |

Semântica condicional:

- `isSeen = 1`: o usuário marcou o filme como visto; `userElicitRating` e
  `watchDate` são aplicáveis.
- `isSeen = 0`: o usuário marcou o filme como não visto; `userPredictRating` e
  `userCertainty` são aplicáveis.
- `isSeen = -1`: o par usuário-filme foi exibido e o usuário não respondeu.

Códigos de `source` em `belief_data.csv`, conforme README oficial:

| Código | Significado |
|---:|---|
| `1` | broad sampling |
| `2` | elicitation with possible recommendation |
| `3` | sample new movies |

### `movie_elicitation_set.csv`

Grão: um filme incluído em um conjunto de elicitação para um mês e uma origem.

| Coluna | Tipo raw | Tipo staging | Observação |
|---|---:|---:|---|
| `movieId` | STRING | INT64 | Id do filme |
| `month_idx` | STRING | INT64 | Índice do mês da inclusão |
| `source` | STRING | INT64 | Origem do conjunto |
| `tstamp` | STRING | TIMESTAMP | Momento de atualização do conjunto |

Códigos de `source` em `movie_elicitation_set.csv`, conforme README oficial:

| Código | Significado |
|---:|---|
| `1` | Popularity |
| `2` | Rating |
| `3` | Popular recent releases |
| `4` | Trendy releases |
| `5` | Serendipity |

### `user_recommendation_history.csv`

Grão: uma recomendação observada para um usuário e filme.

| Coluna | Tipo raw | Tipo staging | Observação |
|---|---:|---:|---|
| `userId` | STRING | INT64 | Usuário anonimizado |
| `tstamp` | STRING | TIMESTAMP | Epoch em segundos convertido para `recommended_at` |
| `movieId` | STRING | INT64 | Id do filme |
| `predictedRating` | STRING | FLOAT64 | Nota prevista pelo sistema |

## Tabelas Analíticas

### `dim_movie`

Grão: uma linha por `movie_id`.

Derivada de `movies.csv` e ampliada com placeholders para ids presentes nos
fatos mas ausentes em `movies.csv`.

Colunas principais:

- `movie_id`
- `movie_title`
- `movie_title_clean`
- `release_year`
- `is_missing_from_movies_source`

### `bridge_movie_genre`

Grão: uma linha por `movie_id` e `genre`.

Usada para análises por gênero. Como filmes podem ter múltiplos gêneros,
contagens por gênero não devem ser somadas como total global.

### `dim_user`

Grão: uma linha por `user_id`.

Colunas principais:

- `user_id`
- `first_observed_at`
- `last_observed_at`
- `has_ratings`
- `has_beliefs`
- `has_recommendations`

### `fact_beliefs`

Grão: uma resposta de elicitação por `user_id`, `movie_id`, `elicited_at`,
`movie_idx` e `source`.

Medidas e atributos principais:

- `is_seen`
- `seen_status`
- `watch_date`
- `watch_date_status`
- `user_elicit_rating`
- `user_predict_rating`
- `user_certainty`
- `system_predict_rating`
- `prediction_delta`
- `has_user_prediction`
- `has_user_elicit_rating`

### `fact_ratings`

Grão: um rating explícito por `user_id`, `movie_id`, `rated_at` e
`source_file`.

O campo `rating` é a média após colapsar duplicidades físicas no grão declarado.
Campos de auditoria:

- `duplicate_count`
- `min_rating`
- `max_rating`
- `distinct_rating_count`
- `has_rating_conflict`

### `fact_recommendations`

Grão: uma recomendação por `user_id`, `movie_id` e `recommended_at`.

`predicted_rating` é tratado como score contínuo de 0.0 a 5.0.

### `fact_elicitation_sets`

Grão: um filme incluído em um conjunto de elicitação por `movie_id`,
`month_idx` e `source`.

## Regras de Qualidade

`sql/bigquery/06_quality_checks.sql` é o gate principal. O resultado esperado é
zero linhas.

Regras protegidas:

- as seis fontes raw não podem estar vazias;
- dimensões, bridge e fatos preservam os grãos declarados;
- fatos se relacionam com `dim_movie` e, quando aplicável, `dim_user`;
- ratings explícitos ficam entre 0.5 e 5.0;
- `user_elicit_rating` e `user_predict_rating` ficam entre 0.5 e 5.0 em meio
  ponto;
- `user_certainty` fica entre 1.0 e 5.0 em incrementos inteiros e só se aplica
  a filmes não vistos;
- campos condicionais de belief só são populados para o status correto de
  `is_seen`;
- `is_seen` é um dos valores `-1`, `0` ou `1`;
- `watch_date_status` é `known`, `unknown`, `not_applicable` ou `invalid`;
- placeholders de filmes seguem o padrão `Unknown movie <movie_id>`;
- `release_year` é plausível quando preenchido.
