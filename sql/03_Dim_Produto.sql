/* Sales_Intelligence.Dim_Produto
   Grão: 1 linha por produto (227).

   DECISÕES
   1. Os grupos do produto ficam numa coluna de texto (Grupos_Produto),
      com os nomes concatenados em ordem alfabética.
      Por quê: a maioria dos produtos pertencem a 2 ou 3 grupos, e não existe
      grupo principal (o maior, Novelty Items, cobre 91 de 227).
      Um join direto geraria 442 linhas e duplicaria o faturamento.
      Resultado: 11 combinações, todas repetidas.
   2. Limitação: não dá para filtrar "tudo que é Clothing" com um
      clique, porque o grupo aparece em 4 combinações diferentes. */

CREATE OR ALTER VIEW Sales_Intelligence.Dim_Produto AS
SELECT	
	si.StockItemID AS ID_Produto,
	si.StockItemName AS Nome_Produto,
	g.Combinacao AS Grupos_Produto
FROM 
	Warehouse.StockItems si
INNER JOIN (
	SELECT si_sg.StockItemID,
        STRING_AGG(sg.StockGroupName, ' + ')
        WITHIN GROUP (ORDER BY sg.StockGroupName) AS Combinacao
    FROM Warehouse.StockItemStockGroups si_sg
    JOIN Warehouse.StockGroups sg ON sg.StockGroupID = si_sg.StockGroupID
    GROUP BY si_sg.StockItemID
	) g ON si.StockItemID = g.StockItemID
GO
