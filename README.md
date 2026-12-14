# Sales Intelligence

Solução de Business Intelligence de ponta a ponta sobre o banco de exemplo WideWorldImporters (Microsoft): modelagem dimensional em SQL Server e dashboard em Power BI com quatro páginas.

## Ver o relatório
https://app.powerbi.com/view?r=eyJrIjoiYzY0YzdhNTAtOGU1MC00ODQzLTljNGQtNzM4MTgwMDM3NDI1IiwidCI6ImMwOGZkMzZlLTJmMTMtNDQyMS1hZmQ0LTk1MzFlNTRkZDllNCJ9

## O que o projeto demonstra
- Exploração de um banco transacional e validação das hipóteses antes de modelar.
- Modelagem dimensional (esquema estrela) em T-SQL, com reconciliação financeira.
- Modelo semântico e medidas DAX no Power BI, com dicas de ferramenta, parâmetro de campo e curva de Pareto.
- Versionamento do relatório em formato de projeto (.pbip) e documentação das decisões.

## Arquitetura
WideWorldImporters (SQL Server) -> schema Sales_Intelligence (dimensões e fato) -> Power BI.

## Modelo de dados
- Fato_Vendas: uma linha por item de fatura (228.265 linhas).
- Dim_Data (tabela), Dim_Cliente, Dim_Produto e Dim_Vendedor (views).
- Período: 2013-01-01 a 2016-05-31.

## Decisões principais
- **Faturamento líquido:** valor da linha menos o imposto. O valor bruto (US$ 198.043.439,45) reconcilia exatamente com o razão financeiro (Sales.CustomerTransactions). O líquido soma US$ 172.261.341,20.
- **Cliente de entrega, não de cobrança:** em 63% das faturas o cliente de cobrança é diferente. A diferença se explica por dois grupos de compra (Tailspin Toys e Wingtip Toys, 201 clientes cada), mais 261 clientes sem grupo.
- **Produtos com vários grupos:** um join direto geraria 442 linhas para 227 produtos e inflaria o faturamento. Os grupos viraram uma coluna de texto (11 combinações).
- **Sem devoluções:** o banco não tem notas de crédito, então não há tratamento de devolução.
- **Sem domingos:** não há faturamento aos domingos, e o sábado tem volume reduzido.

## Achados (2015)
- A carteira de clientes é pulverizada: os 10 maiores clientes somam 2,6% do faturamento.
- O portfólio é mais concentrado que a carteira de clientes: 67 dos 219 produtos vendidos (31%) fazem 80% do faturamento, enquanto os 10 maiores clientes somam 2,6%.
- Entre os 10 maiores produtos em faturamento, a margem vai de 40% a 85%, e o nº 1 em faturamento (Air cushion machine) é o nº 2 em lucro.
- A margem geral é de 49,9%.

## Páginas

### Home
Visão executiva, na imagem acima: faturamento líquido, lucro, ticket médio, pedidos e clientes, evolução mensal contra o ano anterior (com seletor de métrica), faturamento por categoria de cliente, lucro por grupo de produto e faturamento por estado.

![Página Home do relatório](docs/img/home.png)

### Clientes
Carteira de clientes: top 10 por faturamento, faturamento por grupo de compra e detalhamento da carteira (pedidos, última compra, faturamento e ticket médio).

![Página Clientes do relatório](docs/img/clientes.png)

### Produtos
Portfólio: faturamento, lucro e margem por produto, evolução mensal da quantidade vendida e curva de concentração (quantos produtos fazem 80% do faturamento).

![Página Produtos do relatório](docs/img/produtos.png)

### Desempenho Comercial
Vendedores: faturamento e crescimento contra o ano anterior por vendedor, evolução mensal que responde ao vendedor selecionado, lucro por estado e tabela de desempenho.

![Página Desempenho Comercial do relatório](docs/img/comercial.png)

## Como reproduzir

Testado em um banco restaurado do zero, a partir de um clone deste repositório, no SQL Server 2025 Developer.

1. Restaure o WideWorldImporters-Full.bak (repositório microsoft/sql-server-samples, seção de releases).
2. No SSMS, selecione o banco restaurado na barra de ferramentas (os scripts não têm USE) e execute, em ordem, os arquivos 01 a 05 da pasta sql.
3. Confira: Fato_Vendas deve ter 228.265 linhas, faturamento bruto de 198.043.439,45 e líquido de 172.261.341,20.
4. Abra powerbi/BI de Vendas.pbip no Power BI Desktop. Se o seu servidor ou o nome do banco forem diferentes de "localhost" e "WideWorldImporters", altere em Transformar dados, Configurações da fonte de dados.
5. O relatório usa o visual HTML Content (AppSource) nos cartões e nas dicas de ferramenta.

Requisitos: SQL Server 2017 ou superior (a Dim_Produto usa STRING_AGG).

## Limitações
- Os dados são fictícios e muito uniformes: clientes, vendedores e grupos de compra variam pouco entre si.
- 2016 só tem janeiro a maio; as comparações com o ano anterior usam o mesmo período.
- Não há metas nos dados, então o relatório não mostra atingimento de meta.

## Autor
Marcleison Castro: [LinkedIn](https://www.linkedin.com/in/marcleison-castro-a997bb364)