-- ============================================================================
-- Modelo dimensional para Power BI (star schema)
-- ----------------------------------------------------------------------------
-- Grão da fato: um item de venda (id_venda).
-- Dimensões: tempo, produto, cliente e loja/região (+ meta mensal de exemplo).
-- Dialeto: SQL padrão com comentários; adapte tipos ao seu banco
-- (Databricks/Spark SQL, SQL Server, PostgreSQL etc.).
-- Todos os nomes e valores são de exemplo; nenhum dado real é utilizado.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Dimensão tempo (marcar como "date table" no Power BI)
-- Uma linha por dia, sem buracos, cobrindo todo o histórico da fato.
-- ----------------------------------------------------------------------------
CREATE TABLE dim_tempo (
    sk_tempo       INT          NOT NULL,  -- chave substituta AAAAMMDD
    data           DATE         NOT NULL,  -- data do calendário
    ano            INT          NOT NULL,
    trimestre      INT          NOT NULL,  -- 1 a 4
    mes            INT          NOT NULL,  -- 1 a 12
    nome_mes       VARCHAR(20)  NOT NULL,  -- ordenado por "mes" no Power BI
    ano_mes        VARCHAR(7)   NOT NULL,  -- ex.: 2026-01
    dia            INT          NOT NULL,
    dia_semana     VARCHAR(20)  NOT NULL,
    fim_de_semana  BOOLEAN      NOT NULL,
    PRIMARY KEY (sk_tempo)
);

-- ----------------------------------------------------------------------------
-- Dimensão produto
-- ----------------------------------------------------------------------------
CREATE TABLE dim_produto (
    id_produto   VARCHAR(50)  NOT NULL,  -- chave natural do produto
    nome         VARCHAR(200) NOT NULL,
    categoria    VARCHAR(100),
    subcategoria VARCHAR(100),
    marca        VARCHAR(100),
    PRIMARY KEY (id_produto)
);

-- ----------------------------------------------------------------------------
-- Dimensão cliente — apenas atributos analíticos, sem dados pessoais
-- (nada de nome, documento, e-mail ou telefone neste modelo de exemplo)
-- ----------------------------------------------------------------------------
CREATE TABLE dim_cliente (
    id_cliente VARCHAR(50)  NOT NULL,  -- chave natural do cliente
    segmento   VARCHAR(50),            -- ex.: varejo, atacado
    cidade     VARCHAR(100),
    uf         CHAR(2),
    PRIMARY KEY (id_cliente)
);

-- ----------------------------------------------------------------------------
-- Dimensão loja / região (base do RLS: ver dax/rls.md)
-- ----------------------------------------------------------------------------
CREATE TABLE dim_loja (
    id_loja VARCHAR(50)  NOT NULL,  -- chave natural da loja
    nome    VARCHAR(200) NOT NULL,
    cidade  VARCHAR(100),
    uf      CHAR(2),
    regiao  VARCHAR(50),            -- ex.: Sudeste, Sul, Nordeste
    PRIMARY KEY (id_loja)
);

-- ----------------------------------------------------------------------------
-- Fato vendas
-- Medidas aditivas: quantidade, valor_bruto, valor_desconto, valor_liquido.
-- Relacionamentos no Power BI: dimensões (1) -> fato_vendas (*),
-- direção de filtro única.
-- ----------------------------------------------------------------------------
CREATE TABLE fato_vendas (
    id_venda            VARCHAR(50)   NOT NULL,  -- item de venda (grão)
    sk_tempo            INT           NOT NULL,  -- FK dim_tempo
    id_produto          VARCHAR(50)   NOT NULL,  -- FK dim_produto
    id_cliente          VARCHAR(50)   NOT NULL,  -- FK dim_cliente
    id_loja             VARCHAR(50)   NOT NULL,  -- FK dim_loja
    canal               VARCHAR(30)   NOT NULL,  -- loja_fisica|ecommerce|marketplace
    status              VARCHAR(20)   NOT NULL,  -- concluida|cancelada|devolvida
    quantidade          INT           NOT NULL,  -- > 0
    valor_unitario      DECIMAL(18,2) NOT NULL,  -- preço bruto unitário
    percentual_desconto DECIMAL(5,2)  NOT NULL,  -- 0 a 100
    valor_bruto         DECIMAL(18,2) NOT NULL,  -- quantidade * valor_unitario
    valor_desconto      DECIMAL(18,2) NOT NULL,  -- valor_bruto - valor_liquido
    valor_liquido       DECIMAL(18,2) NOT NULL,  -- receita líquida do item
    PRIMARY KEY (id_venda),
    FOREIGN KEY (sk_tempo)   REFERENCES dim_tempo (sk_tempo),
    FOREIGN KEY (id_produto) REFERENCES dim_produto (id_produto),
    FOREIGN KEY (id_cliente) REFERENCES dim_cliente (id_cliente),
    FOREIGN KEY (id_loja)    REFERENCES dim_loja (id_loja)
);

-- ----------------------------------------------------------------------------
-- Fato/tabela de meta mensal por loja (exemplo para "meta vs. realizado")
-- Grão: um mês × uma loja. Relacionar por ano_mes e id_loja conforme o
-- desenho escolhido (dimensões compartilhadas de tempo e loja).
-- ----------------------------------------------------------------------------
CREATE TABLE fato_meta_mensal (
    ano_mes       VARCHAR(7)    NOT NULL,  -- ex.: 2026-01
    id_loja       VARCHAR(50)   NOT NULL,  -- FK dim_loja
    meta_receita  DECIMAL(18,2) NOT NULL,  -- meta de receita líquida do mês
    PRIMARY KEY (ano_mes, id_loja),
    FOREIGN KEY (id_loja) REFERENCES dim_loja (id_loja)
);

-- ----------------------------------------------------------------------------
-- Tabela de segurança para RLS (exemplo; ver dax/rls.md)
-- Mapeia o usuário (UPN/e-mail corporativo) às regiões/lojas permitidas.
-- Em produção, alimente a partir do diretório corporativo (ex.: Entra ID).
-- ----------------------------------------------------------------------------
CREATE TABLE seguranca_usuario_regiao (
    email_usuario VARCHAR(200) NOT NULL,  -- ex.: pessoa@empresa.exemplo
    regiao        VARCHAR(50)  NOT NULL,  -- região permitida
    PRIMARY KEY (email_usuario, regiao)
);
