/* =====================================================================
   00_Exploracao.sql
   Projeto Sales Intelligence (WideWorldImporters)

   Objetivo: registrar as hipóteses testadas ANTES de modelar, com o
   resultado de cada consulta e a decisão que ela sustentou.

   Como usar: execute com o banco WideWorldImporters selecionado.
   PARTE A usa só as tabelas de origem e roda antes dos scripts 01 a 05.
   PARTE B usa o schema Sales_Intelligence e roda depois do script 05.
   ===================================================================== */


/* ================= PARTE A: BANCO DE ORIGEM ========================= */

-- A1. Volumes das tabelas principais
SELECT 'Sales.Customers' AS Tabela, COUNT(*) AS Linhas FROM Sales.Customers
UNION ALL SELECT 'Sales.CustomerCategories',   COUNT(*) FROM Sales.CustomerCategories
UNION ALL SELECT 'Sales.CustomerTransactions', COUNT(*) FROM Sales.CustomerTransactions
UNION ALL SELECT 'Sales.Invoices',             COUNT(*) FROM Sales.Invoices
UNION ALL SELECT 'Sales.InvoiceLines',         COUNT(*) FROM Sales.InvoiceLines;
-- Resultado: 663 | 8 | 97.147 | 70.510 | 228.265

-- A2. Período coberto pelas faturas
SELECT MIN(InvoiceDate) AS Data_Minima, MAX(InvoiceDate) AS Data_Maxima
FROM Sales.Invoices;
-- Resultado: 2013-01-01 a 2016-05-31
-- Decisão: o calendário (Dim_Data) cobre exatamente esse intervalo.

-- A3. O que existe em CustomerTransactions?
SELECT tt.TransactionTypeName, COUNT(*) AS Qtd
FROM Sales.CustomerTransactions ct
JOIN Application.TransactionTypes tt ON tt.TransactionTypeID = ct.TransactionTypeID
GROUP BY tt.TransactionTypeName
ORDER BY Qtd DESC;
-- Resultado: Customer Invoice = 70.510; Customer Payment Received = 26.637
-- Decisão: é um razão financeiro (faturas e pagamentos), não fonte de vendas.
--          A fonte de vendas é Sales.Invoices / Sales.InvoiceLines.

-- A4. Há devoluções ou faturas sem pedido?
SELECT COUNT(*) AS Total_Faturas,
       SUM(CASE WHEN CreditNoteReason IS NOT NULL THEN 1 ELSE 0 END) AS Notas_Credito,
       SUM(CASE WHEN OrderID IS NULL THEN 1 ELSE 0 END)              AS Sem_Pedido
FROM Sales.Invoices;
-- Resultado: 70.510 | 0 | 0
-- Decisão: não existe devolução no banco, então não há tratamento de devolução.

-- A5. O último mês está completo?
SELECT FORMAT(InvoiceDate, 'yyyy-MM') AS Mes,
       COUNT(*)                       AS Qtd_Faturas,
       COUNT(DISTINCT InvoiceDate)    AS Dias_Com_Venda
FROM Sales.Invoices
WHERE InvoiceDate >= '2016-01-01'
GROUP BY FORMAT(InvoiceDate, 'yyyy-MM')
ORDER BY Mes;
-- Resultado (faturas | dias): 2016-01 1.844 | 26; 2016-02 1.655 | 25;
--   2016-03 1.887 | 27; 2016-04 1.856 | 26; 2016-05 1.948 | 26
-- Decisão: maio de 2016 está completo; a série mensal vai até maio sem tratamento.

-- A6. Pedido e fatura divergem em vendedor ou cliente?
SELECT COUNT(*) AS Total,
       SUM(CASE WHEN i.SalespersonPersonID <> o.SalespersonPersonID THEN 1 ELSE 0 END) AS Vendedor_Diferente,
       SUM(CASE WHEN i.CustomerID <> o.CustomerID THEN 1 ELSE 0 END)                   AS Cliente_Diferente
FROM Sales.Invoices i
JOIN Sales.Orders o ON o.OrderID = i.OrderID;
-- Resultado: 70.510 | 0 | 0
-- Decisão: cliente, vendedor e data vêm da fatura, sem risco de divergência.

-- A7. Cliente de cobrança x cliente de entrega
SELECT COUNT(*) AS Total,
       SUM(CASE WHEN CustomerID <> BillToCustomerID THEN 1 ELSE 0 END) AS Cobranca_Diferente,
       COUNT(DISTINCT CustomerID)       AS Clientes_Entrega,
       COUNT(DISTINCT BillToCustomerID) AS Clientes_Cobranca
FROM Sales.Invoices;
-- Resultado: 70.510 | 44.245 (63%) | 663 | 263

-- A8. Quem concentra a cobrança?
SELECT TOP 10 b.CustomerName AS Cliente_Cobranca,
       COUNT(DISTINCT i.CustomerID) AS Qtd_Clientes_Entrega
FROM Sales.Invoices i
JOIN Sales.Customers b ON b.CustomerID = i.BillToCustomerID
GROUP BY b.CustomerName
ORDER BY Qtd_Clientes_Entrega DESC;
-- Resultado: Tailspin Toys (Head Office) = 201; Wingtip Toys (Head Office) = 201;
--            os demais cobram de si mesmos (1 cliente cada)

-- A9. O grupo de compra nativo representa essas matrizes?
SELECT bg.BuyingGroupName, COUNT(*) AS Qtd_Clientes
FROM Sales.Customers c
LEFT JOIN Sales.BuyingGroups bg ON bg.BuyingGroupID = c.BuyingGroupID
GROUP BY bg.BuyingGroupName;
-- Resultado: NULL = 261; Tailspin Toys = 201; Wingtip Toys = 201
-- Decisão: cliente = CustomerID (quem compra e recebe); o grupo de compra nativo
--          entra como atributo de Dim_Cliente, com 'Sem grupo' no lugar de NULL.

-- A10. Reconciliação de valores: linhas de fatura x razão financeiro
SELECT
  (SELECT SUM(ExtendedPrice) FROM Sales.InvoiceLines)             AS Total_Linhas_ComImposto,
  (SELECT SUM(ExtendedPrice - TaxAmount) FROM Sales.InvoiceLines) AS Total_Linhas_SemImposto,
  (SELECT SUM(ct.TransactionAmount)
     FROM Sales.CustomerTransactions ct
     JOIN Application.TransactionTypes tt ON tt.TransactionTypeID = ct.TransactionTypeID
    WHERE tt.TransactionTypeName = 'Customer Invoice')            AS Total_Transacoes_Fatura;
-- Resultado: 198.043.439,45 | 172.261.341,20 | 198.043.439,45
-- Decisão: Faturamento = valor líquido (sem imposto), pois imposto é repasse;
--          o valor bruto fica separado e reconcilia no centavo com o razão.

-- A11. Dias da semana com faturamento (1 = segunda ... 7 = domingo)
SELECT DATEDIFF(DAY, '19000101', InvoiceDate) % 7 + 1 AS Dia_Semana, COUNT(*) AS Qtd
FROM Sales.Invoices
GROUP BY DATEDIFF(DAY, '19000101', InvoiceDate) % 7 + 1
ORDER BY Dia_Semana;
-- Resultado: 1 = 13.000; 2 = 13.117; 3 = 12.955; 4 = 12.853; 5 = 12.700; 6 = 5.885; 7 = nenhum
-- Decisão: não há faturamento aos domingos, e o sábado tem volume reduzido.
--          A mesma convenção (segunda = 1) é usada em Dim_Data.

-- A12. Histórico de alterações de clientes (tabela temporal)
SELECT COUNT(*) AS Linhas_Arquivo, COUNT(DISTINCT CustomerID) AS Clientes_Alterados
FROM Sales.Customers_Archive;
-- Resultado: 51 linhas; clientes alterados: 46 clientes

-- Alguém mudou de categoria ou de grupo de compra? (EXCEPT trata NULL como igual)
SELECT COUNT(DISTINCT a.CustomerID) AS Clientes_Mudaram_Categoria_ou_Grupo
FROM Sales.Customers_Archive a
JOIN Sales.Customers c ON c.CustomerID = a.CustomerID
WHERE EXISTS (SELECT a.CustomerCategoryID, a.BuyingGroupID
              EXCEPT
              SELECT c.CustomerCategoryID, c.BuyingGroupID);
-- Resultado: 0 clientes mudaram de categoria ou de grupo de compra
-- Decisão: a versão atual de cada cliente basta; as alterações do histórico
--          (46 clientes) não afetam categoria nem grupo de compra..

-- A13. Produtos e grupos de produto
SELECT COUNT(*) AS Produtos FROM Warehouse.StockItems;                 -- 227
SELECT COUNT(*) AS Ligacoes FROM Warehouse.StockItemStockGroups;       -- 442

-- Combinações de grupos por produto
SELECT Combinacao, COUNT(*) AS Produtos
FROM (
    SELECT si_sg.StockItemID,
           STRING_AGG(sg.StockGroupName, ' + ')
               WITHIN GROUP (ORDER BY sg.StockGroupName) AS Combinacao
    FROM Warehouse.StockItemStockGroups si_sg
    JOIN Warehouse.StockGroups sg ON sg.StockGroupID = si_sg.StockGroupID
    GROUP BY si_sg.StockItemID) t
GROUP BY Combinacao
ORDER BY Produtos DESC;
-- Resultado: 11 combinações, somando 227 produtos (nenhum sem grupo):
--   Packaging Materials 67; Computing Novelties + Mugs + Novelty Items 42;
--   Clothing + Computing Novelties + T-Shirts 26; Clothing + Furry Footwear 24;
--   Novelty Items + Toys 18; Clothing 16;
--   Computing Novelties + Novelty Items + USB Novelties 14; Novelty Items 8;
--   Clothing + Novelty Items 8; Toys 3; Computing Novelties + Novelty Items 1
-- Decisão: 133 dos 227 produtos têm mais de um grupo e nenhum grupo é "principal".
--          Um join direto geraria 442 linhas e inflaria o faturamento; os grupos
--          viram uma coluna de texto em Dim_Produto (uma linha por produto).


/* ======== PARTE B: CAMADA ANALÍTICA (rodar após os scripts 01 a 05) ===== */

-- B1. Calendário
SELECT COUNT(*) AS Dias, MIN(Data) AS Inicio, MAX(Data) AS Fim
FROM Sales_Intelligence.Dim_Data;
-- Resultado: 1.247 | 2013-01-01 | 2016-05-31

-- B2. Fato: linhas e totais
SELECT COUNT(*) AS Linhas, SUM(Valor_Bruto) AS Bruto, SUM(Valor_Liquido) AS Liquido
FROM Sales_Intelligence.Fato_Vendas;
-- Resultado: 228.265 (igual a Sales.InvoiceLines) | 198.043.439,45 | 172.261.341,20

-- B3. Nenhuma venda pode ficar sem dimensão
SELECT
  SUM(CASE WHEN d.Data        IS NULL THEN 1 ELSE 0 END) AS Sem_Data,
  SUM(CASE WHEN c.ID_Cliente  IS NULL THEN 1 ELSE 0 END) AS Sem_Cliente,
  SUM(CASE WHEN p.ID_Produto  IS NULL THEN 1 ELSE 0 END) AS Sem_Produto,
  SUM(CASE WHEN v.ID_Vendedor IS NULL THEN 1 ELSE 0 END) AS Sem_Vendedor
FROM Sales_Intelligence.Fato_Vendas f
LEFT JOIN Sales_Intelligence.Dim_Data     d ON d.Data        = f.Data
LEFT JOIN Sales_Intelligence.Dim_Cliente  c ON c.ID_Cliente  = f.ID_Cliente
LEFT JOIN Sales_Intelligence.Dim_Produto  p ON p.ID_Produto  = f.ID_Produto
LEFT JOIN Sales_Intelligence.Dim_Vendedor v ON v.ID_Vendedor = f.ID_Vendedor;
-- Resultado: 0 | 0 | 0 | 0

-- B4. O lucro nunca passa do valor líquido
SELECT COUNT(*) AS Linhas_Invalidas
FROM Sales.InvoiceLines
WHERE LineProfit > ExtendedPrice - TaxAmount;
-- Resultado: 0

-- B5. Pedidos e faturas
SELECT COUNT(DISTINCT OrderID) AS Pedidos_Distintos, COUNT(*) AS Faturas
FROM Sales.Invoices;
-- Resultado: 70.510 | 70.510 (relação 1 para 1; "pedidos" e "faturas" são o mesmo número)


/* ============ ACHADOS CITADOS NO README (ano de 2015) ================ */

-- C1. Concentração de clientes
WITH x AS (
    SELECT ID_Cliente, SUM(Valor_Liquido) AS Fat
    FROM Sales_Intelligence.Fato_Vendas
    WHERE Data >= '20150101' AND Data < '20160101'
    GROUP BY ID_Cliente),
y AS (
    SELECT Fat, ROW_NUMBER() OVER (ORDER BY Fat DESC) AS rn, COUNT(*) OVER () AS n
    FROM x)
SELECT SUM(CASE WHEN rn <= 10 THEN Fat END) / SUM(Fat)        AS Top10_Clientes,
       SUM(CASE WHEN rn <= 0.2 * n THEN Fat END) / SUM(Fat)   AS Top20Pct_Clientes
FROM y;
-- Resultado: 0,025818 (2,6%) | 0,276806 (27,7%)  => carteira pulverizada

-- C2. Categorias de cliente: clientes e faturamento por cliente
SELECT c.Categoria,
       COUNT(DISTINCT f.ID_Cliente) AS Clientes,
       SUM(f.Valor_Liquido)         AS Faturamento,
       SUM(f.Valor_Liquido) / COUNT(DISTINCT f.ID_Cliente) AS Fat_Por_Cliente
FROM Sales_Intelligence.Fato_Vendas f
JOIN Sales_Intelligence.Dim_Cliente c ON c.ID_Cliente = f.ID_Cliente
WHERE f.Data >= '20150101' AND f.Data < '20160101'
GROUP BY c.Categoria
ORDER BY Faturamento DESC;
-- Resultado (clientes | faturamento | por cliente):
--   Novelty Shop 459 | 37.806.696,35 | 82.367,53; Supermarket 57 | 4.669.590,90 | 81.922,65;
--   Gift Store 47 | 3.899.282,10 | 82.963,45; Corporate 45 | 3.848.964,80 | 85.532,55;
--   Computer Store 49 | 3.766.956,30 | 76.876,66  (diferença de cerca de 11% entre categorias)

-- C3. Faturas por cliente
SELECT MIN(q) AS Minimo, MAX(q) AS Maximo, AVG(q * 1.0) AS Media
FROM (SELECT ID_Cliente, COUNT(DISTINCT ID_Fatura) AS q
      FROM Sales_Intelligence.Fato_Vendas
      WHERE Data >= '20150101' AND Data < '20160101'
      GROUP BY ID_Cliente) t;
-- Resultado: 2 | 51 | 33,87

-- C4. Concentração de produtos
WITH x AS (
    SELECT ID_Produto, SUM(Valor_Liquido) AS Fat
    FROM Sales_Intelligence.Fato_Vendas
    WHERE Data >= '20150101' AND Data < '20160101'
    GROUP BY ID_Produto),
y AS (
    SELECT Fat,
           SUM(Fat) OVER (ORDER BY Fat DESC ROWS UNBOUNDED PRECEDING) AS Acum,
           SUM(Fat) OVER ()            AS Total,
           ROW_NUMBER() OVER (ORDER BY Fat DESC) AS rn,
           COUNT(*) OVER ()            AS n
    FROM x)
SELECT MIN(CASE WHEN Acum >= 0.8 * Total THEN rn END) AS Produtos_Para_80pct,
       MAX(n) AS Produtos_Vendidos,
       SUM(CASE WHEN rn <= 10 THEN Fat END) / MAX(Total) AS Top10_Produtos
FROM y;
-- Resultado: 67 | 219 | cerca de 0,331 (33,1%)  => portfólio concentrado

-- C5. Margem geral de 2015
SELECT SUM(Lucro) / SUM(Valor_Liquido) AS Margem
FROM Sales_Intelligence.Fato_Vendas
WHERE Data >= '20150101' AND Data < '20160101';
-- Resultado: cerca de 0,4993 (49,9%)