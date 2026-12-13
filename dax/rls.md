# Row-Level Security (RLS) no Power BI

Documento de exemplo sobre como restringir o acesso aos dados por região/loja. Nenhum usuário, e-mail ou dado real é utilizado — adapte nomes e regras ao seu ambiente.

## Objetivo

Cada pessoa deve enxergar apenas as vendas das regiões/lojas sob sua responsabilidade. A diretoria, por outro lado, enxerga tudo. O RLS garante isso **no modelo**, valendo para todos os relatórios que o consomem — não depende de filtro em página ou visual.

## Papéis sugeridos

| Papel | Quem | Regra |
|---|---|---|
| `RLS_Regiao` | Gerentes regionais | Vê apenas as regiões mapeadas para o seu e-mail na tabela de segurança |
| `RLS_Loja` | Gerentes de loja | Vê apenas a(s) loja(s) mapeada(s) para o seu e-mail |
| `RLS_Total` | Diretoria / BI | Sem filtro (acesso total) |

> Prefira **um papel dinâmico** baseado em tabela de segurança a criar um papel por região: manutenção muito mais simples quando pessoas e regiões mudam.

## Tabela de segurança

Estrutura (DDL em `sql/modelo_dimensional.sql`):

```text
seguranca_usuario_regiao
├── email_usuario   -- UPN/e-mail corporativo (ex.: pessoa@empresa.exemplo)
└── regiao          -- região permitida (uma linha por região permitida)
```

Boas práticas:

- Alimente a tabela a partir do diretório corporativo (ex.: Microsoft Entra ID / grupos de segurança), não manualmente em planilha.
- O e-mail deve ser exatamente o `USERPRINCIPALNAME()` de quem acessa o relatório.
- Esconda a tabela de segurança no modelo (não aparece nos visuais) e não crie relacionamento dela com a fato — o filtro é aplicado via DAX no papel.

## Filtros DAX dos papéis

### Papel dinâmico por região (aplicado em `dim_loja`)

```dax
-- Filtro de tabela do papel RLS_Regiao, aplicado sobre dim_loja:
[regiao] IN
    CALCULATETABLE (
        VALUES ( seguranca_usuario_regiao[regiao] ),
        seguranca_usuario_regiao[email_usuario] = USERPRINCIPALNAME ()
    )
```

Como o relacionamento `dim_loja (1) → fato_vendas (*)` propaga o filtro, restringir a dimensão loja restringe automaticamente todas as vendas exibidas.

### Alternativa por loja (aplicado em `dim_loja`)

Se a tabela de segurança mapear lojas em vez de regiões:

```dax
[id_loja] IN
    CALCULATETABLE (
        VALUES ( seguranca_usuario_loja[id_loja] ),
        seguranca_usuario_loja[email_usuario] = USERPRINCIPALNAME ()
    )
```

### Papel de acesso total

`RLS_Total` não recebe filtro de tabela. Atribua-o apenas a quem realmente precisa ver tudo.

## Como configurar

1. No Power BI Desktop: **Modelagem → Gerenciar funções** e crie os papéis acima com os filtros DAX.
2. Publique o modelo no Power BI Service.
3. Nas configurações do modelo semântico (**Segurança**), atribua pessoas/grupos a cada papel. Prefira **grupos de segurança** a usuários individuais.
4. Quem tem permissão de edição/workspace admin **ignora o RLS** — controle quem tem esses acessos.

## Testes (antes de liberar)

- [ ] No Desktop, **Modelagem → Exibir como** e selecione cada papel.
- [ ] Teste com um usuário de exemplo por região: os totais devem mudar e nenhuma outra região pode aparecer em filtros/segmentações.
- [ ] Teste um usuário **sem mapeamento** na tabela de segurança: o resultado esperado é não ver dados (fail-closed), nunca ver tudo.
- [ ] Confira medidas de participação % e ranking sob RLS: o "total" passa a ser o total visível para o usuário — confirme se é esse o comportamento desejado pelo negócio.
- [ ] No Service, use "Testar como função" com um usuário real de cada papel.
- [ ] Valide exportações (Excel/PDF) e relatórios conectados ao modelo: o RLS deve valer em todos.

## Cuidados

- **RLS não é substituto de governança de acesso**: quem pode editar o modelo ou baixar o .pbix pode contornar o RLS. Restrinja download e permissões de build.
- Evite relacionamentos bidirecionais com a fato: podem vazar dados entre dimensões e quebrar a lógica do RLS.
- Object-Level Security (OLS) é o complemento para esconder colunas/tabelas inteiras (ex.: custos e margens) de determinados papéis.
- Documente quem aprovou cada acesso e revise os mapeamentos periodicamente.
