# Boas práticas de performance — Power BI

Guia prático aplicado ao modelo deste projeto (star schema de vendas). São diretrizes gerais: meça sempre com o Performance Analyzer e o DAX Studio antes e depois de otimizar.

## 1. Star schema enxuto

- **Fato só com chaves e medidas.** Atributos descritivos moram nas dimensões. Nada de nome de produto ou cidade repetidos em milhões de linhas da fato.
- **Grão declarado e respeitado**: um item de venda por linha. Misturar grãos na mesma fato gera dupla contagem.
- **Relacionamentos 1:N, direção única** (dimensão → fato). Bidirecional só com motivo muito claro: custa performance e pode vazar dados (inclusive furar o RLS).
- **Dimensões conformadas**: a mesma `dim_tempo`, `dim_produto` etc. servem a todas as fatos (vendas, metas, estoque), garantindo filtros consistentes.
- Remova colunas que ninguém usa. Cada coluna importada ocupa memória (VertiPaq) e tempo de atualização.

## 2. Tipos de dados e cardinalidade

A memória do modelo é dominada por **colunas de alta cardinalidade** (muitos valores distintos), principalmente texto.

- Use o tipo mais "barato" possível: inteiro para chaves (`sk_tempo` AAAAMMDD), decimal fixo para dinheiro, data sem hora quando a hora não importa.
- Evite na fato: textos livres, IDs longos sem uso analítico, timestamps com segundos/milissegundos.
- Quebre datetime em `data` + `hora` (ou faixas) quando necessário; a dimensão tempo cuida do calendário.
- Colunas booleanas e de baixa cardinalidade (status, canal) comprimem muito bem — prefira códigos curtos a descrições longas na fato.
- Desative "Resumir por" nas chaves e colunas que não devem ser somadas, para evitar agregações acidentais.

## 3. Medidas DAX eficientes

- **`DIVIDE`** em vez de `/`: trata divisão por zero e é otimizado.
- **Variáveis (`VAR`)**: calculam uma vez, melhoram leitura e evitam repetir expressões caras.
- **Medidas, não colunas calculadas**, para qualquer agregação. Coluna calculada é materializada linha a linha e infla o modelo; use só para atributos de linha que serão filtrados/segmentados.
- Evite `FILTER` sobre a tabela fato inteira quando um filtro simples de coluna resolve: `CALCULATE([Medida], fato[status] = "concluida")` é muito mais barato que `FILTER(fato, ...)`.
- Cuidado com `DISTINCTCOUNT` e `COUNTROWS` sobre tabelas enormes em muitos visuais; avalie pré-agregar na fonte quando o grão permitir.
- Inteligência de tempo exige tabela de datas contínua e marcada como *date table*; sem isso, MTD/YTD/YoY ficam lentos ou errados.
- Formate percentuais na medida (formato), não multiplicando por 100 no DAX.

## 4. Import × DirectQuery × Composite

| Modo | Quando usar | Custos e cuidados |
|---|---|---|
| **Import** (padrão) | Maioria dos casos: rápido, DAX completo, funciona offline | Dados tão atuais quanto a última atualização; tamanho limitado pela capacidade |
| **DirectQuery** | Latência de minutos/segundos é requisito real, ou volume inviável para importar | Cada visual vira consulta na fonte: exige fonte otimizada, limita funções DAX e pode sobrecarregar o banco |
| **Composite / agregações** | Fato gigante em DirectQuery com consultas frequentes agregadas | Agregações em Import respondem o comum; o detalhe cai para DirectQuery |

Regra prática: comece em Import com atualização incremental. Só vá para DirectQuery com requisito de latência comprovado — e, nesse caso, invista em agregações e em índices/particionamento na fonte.

## 5. Atualização e volume

- **Atualização incremental** na fato (por data), com política de arquivamento do histórico frio.
- Empurre transformações para a fonte (SQL/Databricks) em vez de Power Query linha a linha: o Power Query deve ser leve e "dobrável" (*query folding*) sempre que possível.
- Filtre na origem: histórico que ninguém consulta não precisa estar no modelo.
- Agende atualizações fora do horário de pico e monitore duração/falhas no serviço.

## 6. Relatórios e visuais

- Poucos visuais por página; cada visual é uma (ou mais) consultas DAX.
- Evite segmentações com milhares de itens e tabelas sem filtro exibindo a fato inteira.
- Desative interações desnecessárias entre visuais e o cross-filter onde não ajuda.
- Use o **Performance Analyzer** para achar o visual lento e o **DAX Studio** para otimizar a consulta (Server Timings, Query Plan).

## 7. Governança que também é performance

- Modelo publicado como **modelo semântico compartilhado** (um modelo, vários relatórios finos), em vez de cada relatório com sua cópia dos dados.
- Nomes e descrições padronizados, medidas em tabela `_Medidas` com pastas de exibição.
- RLS dinâmico por tabela de segurança (ver `../dax/rls.md`); papéis demais ou filtros complexos demais custam performance.
- Versionamento com PBIP/TMDL no Git e revisão de DAX como código.

## Checklist rápido antes de publicar

- [ ] Star schema com relacionamentos 1:N de direção única
- [ ] `dim_tempo` contínua e marcada como tabela de datas
- [ ] Nenhuma coluna sem uso; tipos e cardinalidade revisados
- [ ] Medidas com `DIVIDE` e `VAR`; sem colunas calculadas de agregação
- [ ] Modo Import (ou DirectQuery justificado, com agregações)
- [ ] Atualização incremental configurada na fato
- [ ] RLS testado por papel, incluindo usuário sem mapeamento
- [ ] Performance Analyzer sem visuais lentos na página principal
