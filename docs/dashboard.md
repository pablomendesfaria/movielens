# Dashboard Metabase

Este documento explica o dashboard **MovieLens Dashboard** no Metabase. Ele usa
as visualizações atuais exportadas em imagens e descreve a leitura de cada
cartão, a fonte usada e a conclusão analítica.

## Visão Geral

O dashboard resume a atividade do dataset MovieLens Beliefs em quatro blocos:

- volume geral de respostas e usuários;
- cobertura e participação no processo de elicitação de crença;
- rankings e distribuição por filmes, gêneros e confiança;
- padrões temporais e relação entre popularidade e qualidade.

## Views de Apoio

| View | Uso no dashboard |
|---|---|
| `vw_belief_kpis` | KPIs de respostas, usuários, filmes e status de crença |
| `vw_movie_kpis` | KPIs gerais do catálogo, ratings, beliefs e recomendações |
| `vw_top_movies` | Top filmes por ratings explícitos |
| `vw_top_seen_movies_by_belief` | Top filmes vistos por crença/nota elicitada |
| `vw_top_non_seen_movies_by_belief` | Top filmes não vistos por nota prevista |
| `vw_scatter_popularity_vs_quality` | Popularidade vs qualidade |
| `vw_genre_performance` | Volume e métricas por gênero |
| `vw_heatmap_ratings_over_time` | Heatmap de ratings por dia e período |
| `vw_heatmap_belief_over_time` | Heatmap de beliefs por dia e período |
| `vw_ratings_monthly_evolution` | Evolução mensal de ratings explícitos |
| `vw_user_activity` | Atividade de usuários por processo |
| `vw_certainty_distribution` | Distribuição da confiança em previsões de filmes não vistos |

## Gráficos

### Respostas a Elicitação de Crença

![Respostas a elicitação de crença](assets/dashboard/kpi-respostas-elicitacao-crenca.png)

**View/consulta usada:** `vw_belief_kpis`.

**O que mostra:** total de registros no processo de belief elicitation.

**Insight:** o volume de `3.004.084` respostas mostra que o dataset tem massa
suficiente para análises robustas de crenças, inclusive por filme, gênero,
período e status `is_seen`.

**Conclusão:** belief elicitation é o principal processo analítico do projeto e
tem escala muito maior do que uma amostra exploratória simples.

### Usuários Que Responderam a Elicitação de Crença

![Usuários que responderam a elicitação de crença](assets/dashboard/kpi-usuarios-elicitacao-crenca.png)

**View/consulta usada:** `vw_belief_kpis`.

**O que mostra:** quantidade de usuários distintos presentes em
`fact_beliefs`.

**Insight:** `22.382` usuários participaram do processo de crença. Isso permite
analisar comportamento agregado sem depender de atributos demográficos, que não
existem no dataset.

**Conclusão:** o dashboard deve priorizar análises comportamentais e de
interação, não segmentações demográficas.

### Cobertura de Crença no Catálogo

![Cobertura de crença no catálogo](assets/dashboard/cobertura-crenca-catalogo.png)

**View/consulta usada:** consulta sobre `vw_belief_kpis` e `vw_movie_kpis`.

**O que mostra:** filmes do catálogo com e sem avaliação por crença.

**Insight:** há `39.579` filmes com avaliação por crença e `76.139` sem
avaliação por crença. A cobertura existe em volume relevante, mas ainda não
atinge a maior parte do catálogo.

**Conclusão:** as análises baseadas em crença são fortes para o subconjunto
coberto, mas não devem ser interpretadas como representativas de todo o
catálogo.

### Distribuição de Participação nas Elicitações de Crença

![Distribuição de participação nas elicitações de crença](assets/dashboard/distribuicao-participacao-elicitacoes-crenca.png)

**View/consulta usada:** consulta sobre `vw_user_activity`.

**O que mostra:** usuários agrupados por quantidade de filmes com avaliação por
crença.

**Insight:** a maior faixa é `6 a 20`, com `8.569` usuários. Também existe uma
base relevante de usuários muito ativos (`101+`, com `4.804` usuários).

**Conclusão:** o processo de elicitação tem uma distribuição saudável: muitos
usuários respondem algumas crenças, enquanto um grupo menor gera grande volume
de dados.

### Evolução Mensal de Avaliações

![Evolução mensal de avaliações](assets/dashboard/evolucao-mensal-avaliacoes.png)

**View/consulta usada:** `vw_ratings_monthly_evolution`.

**O que mostra:** quantidade mensal de ratings explícitos ao longo do tempo.

**Insight:** o volume cresce de forma forte nos anos mais recentes, com picos
acima de `100.000` avaliações mensais. O último ponto cai bastante, o que pode
indicar mês parcial ou limite do recorte temporal.

**Conclusão:** análises temporais precisam considerar maturidade e cobertura do
período. Comparações entre meses recentes e antigos devem ser feitas com
cuidado.

### Top Filmes por Elicitação de Crença

![Top filmes por elicitação de crença](assets/dashboard/top-filmes-elicitacao-crenca.png)

**View/consulta usada:** `vw_top_non_seen_movies_by_belief`.

**O que mostra:** filmes não vistos com maior volume de crenças, exibidos pela
nota média prevista.

**Insight:** clássicos reconhecidos como `Schindler's List`, `One Flew Over the
Cuckoo's Nest`, `Godfather, The` e `Seven Samurai` aparecem com notas previstas
altas, próximas de `4`.

**Conclusão:** usuários tendem a esperar gostar de filmes consagrados mesmo
antes de assisti-los. Esse gráfico é útil para identificar oportunidade de
recomendação baseada em expectativa.

### Top Filmes por Avaliações

![Top filmes por avaliações](assets/dashboard/top-filmes-avaliacoes.png)

**View/consulta usada:** `vw_top_movies`.

**O que mostra:** filmes com alto volume de ratings explícitos, exibidos pela
nota média.

**Insight:** filmes como `Shawshank Redemption, The`, `Fight Club`,
`Pulp Fiction`, `Matrix, The` e `Dark Knight, The` têm notas médias acima de
`4` e grande volume de avaliações.

**Conclusão:** esses títulos combinam popularidade observada e avaliação alta.
Eles funcionam como referência de preferência real, diferente da expectativa
medida no gráfico de beliefs.

### Gêneros com Mais Respostas de Elicitação de Crença

![Gêneros com mais respostas de elicitação de crença](assets/dashboard/generos-respostas-elicitacao-crenca.png)

**View/consulta usada:** `vw_genre_performance`.

**O que mostra:** volume de respostas de crença por gênero.

**Insight:** `Drama` lidera com cerca de `1M` respostas, seguido por
`Comedy`, `Action` e `Thriller`. Gêneros mais específicos, como
`Documentary`, `Children` e `War`, aparecem com volumes menores.

**Conclusão:** o processo de elicitação é fortemente influenciado pela
composição do catálogo e por gêneros amplos. Como filmes multigênero entram em
mais de um gênero, os valores não devem ser somados como total global.

### Atividade de Usuários por Processo

![Atividade de usuários por processo](assets/dashboard/atividade-usuarios-processo.png)

**View/consulta usada:** `vw_user_activity`, com agregação por flags de
atividade.

**O que mostra:** usuários ativos em ratings, crenças e recomendações.

**Insight:** crenças têm a maior cobertura (`22k` usuários), seguidas por
avaliações (`17k`) e recomendações (`4k`).

**Conclusão:** a camada de beliefs é a mais abrangente para análise de usuários
neste projeto. Recomendações observadas têm cobertura menor e devem ser usadas
como contexto complementar.

### Heatmap de Beliefs por Dia e Hora

![Heatmap de beliefs por dia e hora](assets/dashboard/heatmap-beliefs-dia-hora.png)

**View/consulta usada:** `vw_heatmap_belief_over_time`.

**O que mostra:** quantidade de respostas de belief por dia da semana e período
do dia.

**Insight:** domingo e sábado concentram os maiores volumes, especialmente à
noite e no fim do dia. Domingo à noite aparece com `117.958` respostas e sábado
à noite com `117.518`.

**Conclusão:** a elicitação de crença parece ter maior força em momentos de uso
mais relaxado, como fim de semana e noite. Isso é útil para pensar em
experimentos de interface ou horários de coleta.

### Heatmap de Ratings por Dia e Hora

![Heatmap de ratings por dia e hora](assets/dashboard/heatmap-ratings-dia-hora.png)

**View/consulta usada:** `vw_heatmap_ratings_over_time`.

**O que mostra:** quantidade de ratings explícitos por dia da semana e período
do dia.

**Insight:** ratings se concentram principalmente à tarde e no fim do dia.
Domingo à tarde tem `216.089` avaliações e sábado no fim do dia tem `202.519`.

**Conclusão:** ratings explícitos e beliefs têm padrões temporais parecidos,
mas ratings têm volume muito forte à tarde. O comportamento sugere que a
atividade geral no MovieLens cresce no fim de semana e após a manhã.

### Distribuição da Confiança dos Usuários

![Distribuição da confiança dos usuários](assets/dashboard/distribuicao-confianca-usuarios.png)

**View/consulta usada:** `vw_certainty_distribution`.

**O que mostra:** distribuição de `user_certainty` para filmes não vistos.

**Insight:** a maior concentração está em `Moderada`, seguida por `Muita`.
Também há respostas em `Nenhuma` e `Total`, mas em menor volume.

**Conclusão:** a maioria das previsões de nota não é feita com certeza extrema.
Ao interpretar notas previstas, vale considerar que muitas expectativas são
acompanhadas de confiança intermediária.

### Popularidade vs Qualidade

![Popularidade vs qualidade](assets/dashboard/popularidade-vs-qualidade.png)

**View/consulta usada:** `vw_scatter_popularity_vs_quality`.

**O que mostra:** relação entre quantidade de ratings (`rating_count`) e nota
média (`avg_rating`) por filme.

**Insight:** filmes com grande volume de avaliações tendem a se concentrar em
notas altas, principalmente entre `3.5` e `4.5`. Filmes com baixo volume têm
maior dispersão de qualidade percebida.

**Conclusão:** popularidade e qualidade observada estão positivamente
relacionadas nos filmes mais avaliados, mas a dispersão em filmes menos
populares mostra que volume baixo torna a nota média menos estável.

## Observações de Leitura

- Ratings explícitos medem consumo observado.
- Beliefs de filmes vistos usam `user_elicit_rating`.
- Beliefs de filmes não vistos usam `user_predict_rating` e podem ter
  `user_certainty`.
- `user_certainty` não deve ser analisado como percentual; a escala é `1` a
  `5`.
- Métricas por gênero usam uma bridge multivalorada e não devem ser somadas
  como totais do catálogo.

## Dashboard MovieLens

![Dashboard MovieLens Página 1](assets/dashboard/dashboard_page_1.jpg)

![Dashboard MovieLens Página 2](assets/dashboard/dashboard_page_2.jpg)
