# Análise de Tendências COVID-19 nos Países BRICS

Este repositório contém a análise de tendências da pandemia de COVID-19 nos países do BRICS (Brasil, Rússia, Índia, China e África do Sul) utilizando dados da [Our World in Data (OWID)](https://ourworldindata.org/coronavirus).

## Objetivo

O objetivo principal deste projeto é identificar mudanças significativas nas tendências de novos casos e novas mortes diárias por COVID-19 ao longo do tempo em cada país do BRICS. Isso é feito através de uma análise de regressão segmentada (joinpoint analysis), calculando a *Average Annual Percent Change* (AAPC) para diferentes períodos identificados pelo modelo.

## Estrutura do Projeto

```
BRICS-COVID-Trends/
├── data/                 # Dados brutos e processados
│   └── owid-covid-data.csv (fonte externa)
│   └── brics_covid_processed.csv (gerado por 01_data_loading.R)
├── scripts/              # Scripts R organizados
│   ├── 01_data_loading.R    # Carrega e pré-processa os dados
│   ├── 02_eda.R             # Análise exploratória (estatísticas, gráficos)
│   ├── 03_modeling_segmented.R # Modelagem com regressão segmentada e cálculo de AAPC
│   └── 04_visualization.R   # Funções auxiliares para visualizações
├── outputs/              # Resultados (tabelas, modelos, métricas)
│   ├── summary_statistics.csv
│   ├── modeling_results_aapc.csv
│   └── modeling_results_aapc_validated.csv
├── figures/              # Figuras geradas
│   ├── ts_all_new_cases.png
│   ├── ts_brazil_new_cases.png
│   └── ...
└── README.md             # Documentação principal 
```

## Requisitos

- R (versão 4.0 ou superior)
- Pacotes R: `tidyverse`, `lubridate`, `here`, `segmented`, `writexl`, `viridis`, `rlang`

Para instalar os pacotes necessários:

```R
install.packages(c("tidyverse", "lubridate", "here", "segmented", "writexl", "viridis", "rlang"))
```

## Guia de Execução

Para reproduzir a análise, siga os passos abaixo em ordem:

1.  **Obtenção dos Dados:** Baixe o arquivo `owid-covid-data.csv` do site da Our World in Data e coloque-o na pasta `data/`.
2.  **Carregamento e Pré-processamento:** Execute `scripts/01_data_loading.R`. Este script irá carregar os dados completos, filtrar para os países BRICS, selecionar as variáveis de interesse (novos casos, mortes, etc., por dia e por milhão), adicionar uma coluna de semana epidemiológica, tratar valores faltantes e salvar o dataset processado em `data/brics_covid_processed.csv`.
3.  **Análise Exploratória (EDA):** Execute `scripts/02_eda.R`. Este script carrega o dataset processado e gera estatísticas descritivas por país (salvas em `outputs/summary_statistics.csv`) e gráficos de séries temporais básicos para novos casos e mortes (salvos em `figures/`).
4.  **Modelagem:** Execute `scripts/03_modeling_segmented.R`. Este script aplica um modelo de regressão segmentada para novos casos e mortes em cada país BRICS, calcula o AAPC para cada combinação e salva os resultados em `outputs/modeling_results_aapc.csv`. Também inclui uma validação básica baseada no R-quadrado ajustado, cujos resultados são salvos em `outputs/modeling_results_aapc_validated.csv`.
5.  **Visualização:** Os scripts `02_eda.R` e `03_modeling_segmented.R` chamam funções do `04_visualization.R` para gerar os gráficos padronizados.

## Análise Exploratória (EDA)

A EDA envolveu:

*   **Carregamento e Filtragem:** Dados da OWID para os países BRICS (BRA, RUS, IND, CHN, ZAF).
*   **Seleção de Variáveis:** Foco em `new_cases`, `new_deaths`, e suas versões por milhão de habitantes.
*   **Pré-processamento:** Conversão de datas, criação de variável de semana epidemiológica (`epiWeek`), substituição de valores `NA` em `new_cases` e `new_deaths` por 0.
*   **Estatísticas Descritivas:** Cálculo de média, mediana e desvio padrão de novos casos e mortes por país, apresentados na tabela abaixo.
*   **Visualização:** Geração de gráficos de linha para visualizar a evolução temporal de novos casos e mortes para todos os países e individualmente.

### Estatísticas Descritivas

| País       | Média Novos Casos | Mediana Novos Casos | DP Novos Casos | Média Novas Mortes | Mediana Novas Mortes | DP Novas Mortes |
| :--------- | :---------------- | :------------------ | :------------- | :----------------- | :------------------- | :-------------- |
| Brazil     | 35173.0           | 26969.0             | 35066.0        | 161.0              | 121.0                | 165.0           |
| China      | 1058.0            | 62.0                | 3603.0         | 0.0                | 0.0                  | 0.0             |
| India      | 44002.0           | 16764.0             | 74593.0        | 432.0              | 315.0                | 394.0           |
| Russia     | 20880.0           | 12931.0             | 28418.0        | 312.0              | 231.0                | 269.0           |
| South Africa | 3985.0          | 1742.0              | 5212.0         | 38.0               | 25.0                 | 44.0            |

*(Fonte: `outputs/summary_statistics.csv`)*

## Modelagem: Regressão Segmentada e AAPC

### Método

A regressão segmentada é uma técnica estatística usada para identificar pontos de inflexão ("breakpoints") em uma série temporal onde a tendência (a inclinação da reta) muda significativamente. O modelo assume que a série é composta por segmentos lineares conectados nos breakpoints estimados. O pacote `segmented` em R foi utilizado para este propósito.

### Average Annual Percent Change (AAPC)

O AAPC é uma medida derivada da regressão segmentada que resume a mudança percentual média anual ao longo de um período inteiro, levando em consideração as diferentes taxas de crescimento em cada segmento identificado. É uma forma robusta de comparar tendências de longo prazo entre grupos.

### Resultados da Modelagem

Os resultados da modelagem segmentada e do cálculo do AAPC estão disponíveis em `outputs/modeling_results_aapc.csv`. O modelo foi ajustado com sucesso para todas as 10 combinações de País x Variável (novos casos e mortes). O AAPC e os intervalos de confiança de 95% foram calculados com base na saída numérica da função `aapc()`.

### Tabela de Resultados Resumidos (AAPC)

| País       | Variável    | AAPC (%) | Limite Inferior CI 95% | Limite Superior CI 95% | Modelo Ajustado |
| :--------- | :---------- | :------- | :--------------------- | :--------------------- | :-------------- |
| Brazil     | new_cases   | -16.16   | 3.97                   | -24.00                 | TRUE            |
| Brazil     | new_deaths  | -0.34    | 0.06                   | -0.45                  | TRUE            |
| China      | new_cases   | -4.79    | 0.80                   | -6.35                  | TRUE            |
| China      | new_deaths  | -0.08    | 0.00                   | -0.08                  | TRUE            |
| India      | new_cases   | -5.20    | 5.42                   | -15.83                 | TRUE            |
| India      | new_deaths  | -0.32    | 0.05                   | -0.41                  | TRUE            |
| Russia     | new_cases   | -3.36    | 5.18                   | -13.50                 | TRUE            |
| Russia     | new_deaths  | 0.10     | 0.02                   | 0.07                   | TRUE            |
| South Africa | new_cases | -0.46    | 1.01                   | -2.44                  | TRUE            |
| South Africa | new_deaths | 0.02    | 0.02                   | -0.01                  | TRUE            |

*(Fonte: `outputs/modeling_results_aapc.csv`)*

### Interpretação Preliminar

*   **AAPCs Negativos Dominantes:** Para a maioria das combinações de país e variável (especialmente `new_cases`), o AAPC é negativo, sugerindo uma tendência geral de declínio anual nos novos casos e mortes ao longo do período analisado, considerando as mudanças de tendência identificadas pelos breakpoints.
*   **Intervalos de Confiança:** Os intervalos de confiança (IC 95%) são amplas em alguns casos (especialmente para `new_cases`), indicando incerteza na estimativa do AAPC. Em alguns casos, o IC inclui zero, o que significa que a mudança média anual pode não ser estatisticamente diferente de zero para aquele período/combinacão específica.
*   **Casos Positivos:** Rússia (`new_deaths`) e África do Sul (`new_deaths`) apresentaram AAPCs levemente positivos, embora com ICs que incluam valores negativos ou próximos de zero.
