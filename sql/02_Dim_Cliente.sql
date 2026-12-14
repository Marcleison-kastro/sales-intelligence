/* =====================================================================
   Sales_Intelligence.Dim_Cliente
   Dimensão de clientes do projeto Sales Intelligence (WideWorldImporters)

   GRÃO
   - 1 linha por cliente (CustomerID). Validado: 663 linhas e 663
     clientes distintos, igual a Sales.Customers.

   DECISÕES
   1. Cliente = CustomerID (quem compra e recebe), não BillToCustomerID.
      Por quê: o dashboard analisa comportamento de compra; a cobrança
      é feita por matriz e já está representada no grupo de compra.
   2. Grupo_Compra vem do cadastro nativo, com 'Sem grupo' no lugar de NULL.
      Por quê: dado nativo é mais defensável que campo derivado, e NULL
      apareceria como "(Em branco)" no Power BI.
   3. Estado vem da cidade de entrega (DeliveryCityID), não da postal.
      Por quê: a cidade postal é a da caixa postal, não a do cliente.
   4. Contato, endereço e logística ficaram de fora.
      Por quê: nenhum visual usa essas colunas. 
	  
   5. Histórico: Sales.Customers_Archive tem 51 linhas de versões anteriores
      (46 clientes alterados), mas nenhum mudou de categoria ou de grupo de compra.
      Por quê: a versão atual de cada cliente basta para o modelo. */

CREATE OR ALTER VIEW Sales_Intelligence.Dim_Cliente AS
SELECT 
	c.CustomerID AS ID_Cliente,
	c.CustomerName AS Nome_Cliente,
	cc.CustomerCategoryName AS Categoria,
	ISNULL(bg.BuyingGroupName, 'Sem grupo') AS Grupo_Compra,
	sp.StateProvinceName AS Estado
FROM
	Sales.Customers c
INNER JOIN Sales.CustomerCategories cc ON c.CustomerCategoryID = cc.CustomerCategoryID
LEFT JOIN Sales.BuyingGroups bg ON c.BuyingGroupID = bg.BuyingGroupID
INNER JOIN Application.Cities ci ON c.DeliveryCityID = ci.CityID
	INNER JOIN Application.StateProvinces sp ON ci.StateProvinceID = sp.StateProvinceID
GO
