
-- =========================================
-- 1. CRIAR SCHEMA, CASO NÃO EXISTA
-- =========================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'Sales_Intelligence'
)
BEGIN
    EXEC('CREATE SCHEMA Sales_Intelligence');
END;
GO


-- =========================================
-- 2. CRIAR TABELA, CASO NÃO EXISTA
-- =========================================

IF OBJECT_ID('Sales_Intelligence.Dim_Data', 'U') IS NULL
BEGIN
    CREATE TABLE Sales_Intelligence.Dim_Data (
        Data DATE,
        Ano INT,
        Mes INT,
        Nome_Mes VARCHAR(20),
        Mes_Ano_Ordem INT,
        Mes_Ano VARCHAR(10),
        Trimestre INT,
        Dia INT,
        Dia_Semana INT,
        Dia_Semana_Nome VARCHAR(30),

        CONSTRAINT PK_Dim_Data PRIMARY KEY (Data)
    );
END;
GO


-- =========================================
-- 3. DEFINIR IDIOMA E GERAR DATAS
-- =========================================
DELETE FROM Sales_Intelligence.Dim_Data;
GO



DECLARE @DataInicial DATE = (SELECT MIN(InvoiceDate) FROM Sales.Invoices)
DECLARE @DataFinal DATE = (SELECT MAX(InvoiceDate) FROM Sales.Invoices)

DECLARE @NumMes INT
DECLARE @NomeMes VARCHAR(20)
DECLARE @AbrevMes VARCHAR(3)
DECLARE @NumDiaSemana INT
DECLARE @NomeDiaSemana VARCHAR(30)

WHILE @DataInicial <= @DataFinal
BEGIN

    SET @NumMes = MONTH(@DataInicial)
    SET @NomeMes = CHOOSE(@NumMes, 'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro' , 'Dezembro')
    SET @AbrevMes = CHOOSE(@NumMEs, 'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez')
    SET @NumDiaSemana = DATEDIFF(DAY, '19000101', @DataInicial) % 7 + 1
    SET @NomeDiaSemana = CHOOSE(@NumDiaSemana, 'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo')

    INSERT INTO Sales_Intelligence.Dim_Data(Data, Ano, Mes,Nome_Mes, Mes_Ano_Ordem, Mes_Ano, Trimestre, Dia, Dia_Semana, Dia_Semana_Nome)
    VALUES(
        @DataInicial,
        YEAR(@DataInicial),
        @NumMes,
        @NomeMes,
        YEAR(@DataInicial) * 100 + @NumMes,
        @AbrevMes + '/' + RIGHT(CONVERT(VARCHAR(4), YEAR(@DataInicial)), 2),
        DATEPART(QUARTER, @DataInicial),
        DAY(@DataInicial),
        @NumDiaSemana,
        @NomeDiaSemana
    )

    SET @DataInicial = DATEADD(DAY, 1, @DataInicial)
END
GO