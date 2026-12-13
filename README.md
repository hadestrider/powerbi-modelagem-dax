# Modelagem Dimensional e DAX para Power BI

> Projeto de portfólio de BI. Documentação, SQL e DAX — **sem arquivo .pbix** e sem nenhum dado real de cliente ou empresa. Todos os nomes e valores são exemplos.

## Problema

Relatórios de vendas costumam nascer de uma única tabela "larga" exportada de um sistema, com medidas calculadas de formas diferentes em cada página. O resultado: números que não batem entre relatórios, modelo lento, DAX difícil de manter e nenhuma governança sobre quem pode ver o quê.

## Solução

Um **modelo dimensional em star schema** pensado para o Power BI:

- **Fato de vendas** com grão bem definido (um item de venda) e medidas aditivas.
- **Dimensões** de tempo, produto, cliente e loja/região, com chaves e atributos descritivos.
- **Medidas DAX** centralizadas e comentadas (receita, ticket médio, YoY, MTD/YTD, participação, ranking, meta vs. realizado, clientes ativos), usando boas práticas como `DIVIDE` e variáveis.
- **Row-Level Security (RLS)** para restringir o acesso por região/loja.
- **Boas práticas de performance e governança** documentadas para manter o modelo rápido e confiável conforme ele cresce.

## Arquitetura do modelo

```mermaid
erDiagram
    DIM_TEMPO   ||--o{ FATO_VENDAS : "sk_tempo"
    DIM_PRODUTO ||--o{ FATO_VENDAS : "id_produto"
    DIM_CLIENTE ||--o{ FATO_VENDAS : "id_cliente"
    DIM_LOJA    ||--o{ FATO_VENDAS : "id_loja"
    DIM_META    ||--o{ FATO_VENDAS : "ano/mes + loja (exemplo)"
```

- Relacionamentos **um-para-muitos** da dimensão para a fato, direção de filtro única (dimensão → fato).
- Tabela de datas (`dim_tempo`) marcada como *date table* no Power BI para as funções de inteligência de tempo (MTD, YTD, YoY).
- Medidas em uma tabela dedicada (`_Medidas`), nunca colunas calculadas para agregações.

## Estrutura do repositório

```text
powerbi-modelagem-dax/
├── sql/
│   └── modelo_dimensional.sql        # DDL da fato e das dimensões
├── dax/
│   ├── medidas.dax                   # medidas DAX comentadas
│   └── rls.md                        # Row-Level Security: papéis e testes
└── docs/
    └── boas_praticas_performance.md  # performance, cardinalidade, Import x DirectQuery
```

## Boas práticas de performance (resumo)

Detalhes em [`docs/boas_praticas_performance.md`](docs/boas_praticas_performance.md):

- Star schema enxuto: poucas colunas, tipos corretos, sem colunas de texto de alta cardinalidade na fato.
- Medidas com `DIVIDE` (nunca `/` sem tratamento) e variáveis (`VAR`) para legibilidade e performance.
- Evitar relacionamentos bidirecionais e colunas calculadas desnecessárias.
- Import como padrão; DirectQuery só quando a latência exigir, com agregações quando fizer sentido.

## Governança

- **RLS** por região/loja (ver [`dax/rls.md`](dax/rls.md)), com tabela de segurança e testes por papel.
- Nomes padronizados (fato/dimensão, medidas em português de negócio), descrições nas medidas e pastas de exibição.
- Versionamento do modelo (PBIP/TMDL) e revisão de DAX como código, em vez de alterações direto no arquivo publicado.
- Sem dados pessoais na dimensão cliente: apenas atributos analíticos (segmento, cidade, UF).

## Como usar estes arquivos

1. Execute/adapte o DDL de `sql/modelo_dimensional.sql` na sua fonte (Databricks, SQL Server, PostgreSQL etc.) ou use-o como referência para montar as tabelas no Power Query.
2. No Power BI Desktop, importe as tabelas, crie os relacionamentos dimensão → fato e marque `dim_tempo` como tabela de datas.
3. Copie as medidas de `dax/medidas.dax` para uma tabela `_Medidas`, ajustando nomes de tabelas/colunas se necessário.
4. Configure os papéis de RLS seguindo `dax/rls.md` e teste com "Exibir como" antes de publicar.
5. Revise o checklist de `docs/boas_praticas_performance.md` antes de publicar no serviço.

## Próximos passos

- [ ] Modelo em formato PBIP/TMDL versionado no Git
- [ ] Calculation groups para inteligência de tempo (MTD, YTD, YoY reutilizáveis)
- [ ] Agregações automáticas / composite models para volumes grandes
- [ ] Testes automatizados de medidas (ex.: DAX Studio + consultas de validação)
- [ ] Documentação de métricas (dicionário de negócio) ligada às medidas

## Aviso

Projeto educacional/de portfólio com dados e estruturas de exemplo. Valide regras de negócio, metas e permissões com as áreas responsáveis antes de usar em produção.
