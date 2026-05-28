# Modelagem Dimensional

Este documento descreve a modelagem Kimball implementada no BigQuery para o
dataset MovieLens Beliefs.

## Processo de Negócio

| Processo | Fonte | Evento |
|---|---|---|
| Avaliação explícita | `user_rating_history.csv`, `ratings_for_additional_users.csv` | Usuário avaliou um filme assistido |
| Elicitação de crença | `belief_data.csv` | Usuário respondeu ou ignorou um prompt sobre um filme |
| Recomendação | `user_recommendation_history.csv` | Sistema registrou uma recomendação/previsão |
| Curadoria de elicitação | `movie_elicitation_set.csv` | Filme entrou em um conjunto de elicitação |
| Catálogo | `movies.csv` | Filme existe no catálogo com título e gêneros |

O processo central é **elicitação de crença**, porque o diferencial do dataset é
capturar expectativas antes do consumo: se o usuário viu o filme, qual nota
daria; se não viu, qual nota espera dar e quão certo está dessa expectativa.

## Grãos

| Tabela | Grão |
|---|---|
| `dim_movie` | Um filme por `movie_id` |
| `dim_user` | Um usuário por `user_id` |
| `bridge_movie_genre` | Um gênero por filme |
| `fact_beliefs` | Uma elicitação por usuário, filme, timestamp, `movie_idx` e `source` |
| `fact_ratings` | Um rating explícito por usuário, filme, timestamp e arquivo de origem |
| `fact_recommendations` | Uma recomendação por usuário, filme e timestamp |
| `fact_elicitation_sets` | Uma inclusão de filme por `movie_id`, `month_idx` e `source` |

## Diagrama

```mermaid
erDiagram
    DIM_MOVIE ||--o{ FACT_BELIEFS : movie_id
    DIM_USER ||--o{ FACT_BELIEFS : user_id
    DIM_MOVIE ||--o{ FACT_RATINGS : movie_id
    DIM_USER ||--o{ FACT_RATINGS : user_id
    DIM_MOVIE ||--o{ FACT_RECOMMENDATIONS : movie_id
    DIM_USER ||--o{ FACT_RECOMMENDATIONS : user_id
    DIM_MOVIE ||--o{ FACT_ELICITATION_SETS : movie_id
    DIM_MOVIE ||--o{ BRIDGE_MOVIE_GENRE : movie_id

    DIM_MOVIE {
        INT64 movie_id PK
        STRING movie_title
        STRING movie_title_clean
        INT64 release_year
        BOOL is_missing_from_movies_source
    }

    DIM_USER {
        INT64 user_id PK
        TIMESTAMP first_observed_at
        TIMESTAMP last_observed_at
        BOOL has_ratings
        BOOL has_beliefs
        BOOL has_recommendations
    }

    BRIDGE_MOVIE_GENRE {
        INT64 movie_id FK
        STRING genre
    }

    FACT_BELIEFS {
        INT64 user_id FK
        INT64 movie_id FK
        TIMESTAMP elicited_at
        DATE elicited_date
        INT64 movie_idx
        INT64 source
        INT64 is_seen
        FLOAT64 user_elicit_rating
        FLOAT64 user_predict_rating
        FLOAT64 user_certainty
        FLOAT64 system_predict_rating
        FLOAT64 prediction_delta
    }

    FACT_RATINGS {
        INT64 user_id FK
        INT64 movie_id FK
        TIMESTAMP rated_at
        DATE rating_date
        FLOAT64 rating
        STRING source_file
        INT64 duplicate_count
    }

    FACT_RECOMMENDATIONS {
        INT64 user_id FK
        INT64 movie_id FK
        TIMESTAMP recommended_at
        DATE recommended_date
        FLOAT64 predicted_rating
        INT64 duplicate_count
    }

    FACT_ELICITATION_SETS {
        INT64 movie_id FK
        INT64 month_idx
        INT64 source
        TIMESTAMP set_updated_at
        DATE set_updated_date
    }
```

## Dimensões

### `dim_movie`

Dimensão conformada de filmes. Remove o ano do título em
`movie_title_clean`, extrai `release_year` quando possível e cria placeholders
para filmes referenciados em fatos mas ausentes em `movies.csv`.

### `bridge_movie_genre`

Bridge multivalorada para análise por gênero. Um filme com múltiplos gêneros
aparece em múltiplas linhas. Essa estrutura evita duplicar atributos em
`dim_movie` e deixa explícito que métricas por gênero não são aditivas entre
gêneros.

### `dim_user`

Dimensão conformada de usuários anonimizados. Não há atributos demográficos no
dataset; por isso a dimensão registra apenas presença e datas observadas nos
processos de rating, crença e recomendação.

## Fatos

### `fact_beliefs`

Fato principal. Mantém respostas de elicitação com status `is_seen`:

- `1`: filme visto; `user_elicit_rating` é aplicável.
- `0`: filme não visto; `user_predict_rating` e `user_certainty` são
  aplicáveis.
- `-1`: filme exibido sem resposta do usuário.

`prediction_delta` compara a previsão do usuário com a previsão do sistema.

### `fact_ratings`

Fato de avaliações explícitas. Une ratings originais e ratings de usuários
adicionais, mantém apenas ratings explícitos válidos e colapsa duplicidades no
grão declarado preservando campos de auditoria.

### `fact_recommendations`

Fato de recomendações observadas. Registra a nota prevista pelo sistema para um
usuário e filme em um momento específico.

### `fact_elicitation_sets`

Fato de contexto. Mostra quais filmes estavam disponíveis para elicitação por
mês e origem.

## Views de Consumo

As views em `05_bi_views.sql` são a camada de consumo do Metabase. Elas não
substituem o modelo dimensional; apenas agregam e formatam métricas para o
dashboard.

Views atuais:

- `vw_belief_kpis`
- `vw_movie_kpis`
- `vw_top_movies`
- `vw_top_seen_movies_by_belief`
- `vw_top_non_seen_movies_by_belief`
- `vw_scatter_popularity_vs_quality`
- `vw_genre_performance`
- `vw_heatmap_ratings_over_time`
- `vw_heatmap_belief_over_time`
- `vw_ratings_monthly_evolution`
- `vw_user_activity`
- `vw_certainty_distribution`

## Regras de Modelagem

- Não somar métricas por gênero como total global, porque filmes multigênero
  aparecem mais de uma vez na bridge.
- Não interpretar `user_certainty` como percentual; a escala é de 1 a 5.
- Não comparar diretamente `user_elicit_rating` e `user_predict_rating` sem
  considerar `is_seen`, pois os campos pertencem a situações diferentes.
- `watch_date` é declarada pelo usuário e não representa um evento observado
  pelo sistema.
- CDC não se aplica porque a fonte usada é um snapshot estático.
