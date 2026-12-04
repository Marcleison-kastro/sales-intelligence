/* 
Sales_Intelligence.Fato_Vendas
Grão: 1 linha por item de fatura (228.265).

DECISÕES
1. Valor_Liquido = ExtendedPrice - TaxAmount é o "Faturamento".
    Por quê: imposto é repasse, não receita comercial.
    Valor_Bruto fica separado e reconcilia com Sales.CustomerTransactions.
2. Cliente, vendedor e data vêm da fatura (Sales.Invoices).
    Por quê: não há divergência com o pedido (validado em 70.510 faturas).
3. Pedido e fatura têm relação 1 para 1 (70.510 de cada).
4. Sem notas de crédito no banco, então não há tratamento de devolução.
Validado: bruto 198.043.439,45; líquido 172.261.341,20; zero linhas
sem correspondência em cada dimensão. 
*/

CREATE OR ALTER VIEW Sales_Intelligence.Fato_Vendas AS
SELECT
	i.InvoiceID AS ID_Fatura,
	il.InvoiceLineID AS ID_Linha_Fatura,
	i.InvoiceDate AS Data,
	i.CustomerID AS ID_Cliente,
	il.StockItemID  AS ID_Produto,
	i.SalespersonPersonID AS ID_Vendedor,
	il.Quantity AS Quantidade,
	il.ExtendedPrice - il.TaxAmount AS Valor_Liquido,
	il.TaxAmount AS Imposto,
	il.ExtendedPrice AS Valor_Bruto,
	il.LineProfit AS Lucro
FROM
	Sales.Invoices i
INNER JOIN Sales.InvoiceLines il ON i.InvoiceID = il.InvoiceID