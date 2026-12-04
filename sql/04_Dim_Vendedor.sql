CREATE OR ALTER VIEW Sales_Intelligence.Dim_Vendedor AS
SELECT
	PersonID AS ID_Vendedor,
	FullName AS Nome,
	PreferredName AS Primeiro_Nome
FROM 
	Application.People
WHERE IsSalesperson = 1