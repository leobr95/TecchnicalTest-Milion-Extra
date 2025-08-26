/* =========================================================
   RealEstateDb - Esquema y datos de ejemplo
Leonardo David Burbano Apraez Prueba Tecnica Full Stack developer
   - Owner(IdOwner, Name, Address, Photo, Birthday)
   - Property(IdProperty, Name, Address, Price, CodeInternal, Year, IdOwner)
   - PropertyImage(IdPropertyImage, IdProperty, File, Enabled)
   - PropertyTrace(IdPropertyTrace, IdProperty, DateSale, Name, Value, Tax)
   ========================================================= */

-- 1) Crear BD si no existe
IF DB_ID('RealEstateDb') IS NULL
BEGIN
    CREATE DATABASE RealEstateDb;
END
GO

USE RealEstateDb;
GO

/* 2) Drop ordenado (idempotente para re-ejecutar el script) */
IF OBJECT_ID('dbo.PropertyTraces', 'U') IS NOT NULL DROP TABLE dbo.PropertyTraces;
IF OBJECT_ID('dbo.PropertyImages', 'U') IS NOT NULL DROP TABLE dbo.PropertyImages;
IF OBJECT_ID('dbo.Properties',     'U') IS NOT NULL DROP TABLE dbo.Properties;
IF OBJECT_ID('dbo.Owners',         'U') IS NOT NULL DROP TABLE dbo.Owners;
GO

/* 3) Tablas */
CREATE TABLE dbo.Owners
(
    IdOwner   NVARCHAR(50)  NOT NULL CONSTRAINT PK_Owners PRIMARY KEY,
    Name      NVARCHAR(150) NOT NULL,
    Address   NVARCHAR(200) NOT NULL,
    Photo     NVARCHAR(500) NULL,
    Birthday  DATE          NULL
);
GO

CREATE TABLE dbo.Properties
(
    IdProperty    NVARCHAR(50)  NOT NULL CONSTRAINT PK_Properties PRIMARY KEY,
    Name          NVARCHAR(150) NOT NULL,
    Address       NVARCHAR(200) NOT NULL,
    Price         DECIMAL(18,2) NOT NULL,
    CodeInternal  NVARCHAR(50)  NULL,
    [Year]        INT           NULL,
    IdOwner       NVARCHAR(50)  NOT NULL,
    CONSTRAINT FK_Properties_Owners
        FOREIGN KEY (IdOwner) REFERENCES dbo.Owners(IdOwner)
        ON DELETE NO ACTION
);
GO

CREATE TABLE dbo.PropertyImages
(
    IdPropertyImage NVARCHAR(50)  NOT NULL CONSTRAINT PK_PropertyImages PRIMARY KEY,
    IdProperty      NVARCHAR(50)  NOT NULL,
    [File]          NVARCHAR(500) NOT NULL,
    Enabled         BIT           NOT NULL,
    CONSTRAINT FK_PropertyImages_Properties
        FOREIGN KEY (IdProperty) REFERENCES dbo.Properties(IdProperty)
        ON DELETE CASCADE
);
GO

CREATE TABLE dbo.PropertyTraces
(
    IdPropertyTrace NVARCHAR(50)  NOT NULL CONSTRAINT PK_PropertyTraces PRIMARY KEY,
    IdProperty      NVARCHAR(50)  NOT NULL,
    DateSale        DATE          NOT NULL,
    Name            NVARCHAR(150) NOT NULL,
    Value           DECIMAL(18,2) NOT NULL,
    Tax             DECIMAL(18,2) NOT NULL,
    CONSTRAINT FK_PropertyTraces_Properties
        FOREIGN KEY (IdProperty) REFERENCES dbo.Properties(IdProperty)
        ON DELETE CASCADE
);
GO

/* 4) Restricciones útiles */
ALTER TABLE dbo.Properties      ADD CONSTRAINT CK_Properties_Price  CHECK (Price >= 0);
ALTER TABLE dbo.PropertyTraces  ADD CONSTRAINT CK_Traces_Value      CHECK ([Value] >= 0);
ALTER TABLE dbo.PropertyTraces  ADD CONSTRAINT CK_Traces_Tax        CHECK ([Tax]   >= 0);
GO

/* 5) Índices para filtros y lecturas rápidas */
-- Búsqueda por nombre / dirección / orden por precio
CREATE NONCLUSTERED INDEX IX_Properties_Name    ON dbo.Properties(Name);
CREATE NONCLUSTERED INDEX IX_Properties_Address ON dbo.Properties(Address);
CREATE NONCLUSTERED INDEX IX_Properties_Price   ON dbo.Properties(Price);

-- Imagen habilitada primero por propiedad (acelerar selección de “una imagen”)
CREATE NONCLUSTERED INDEX IX_PropertyImages_Property_Enabled
ON dbo.PropertyImages (IdProperty, Enabled)
INCLUDE ([File]);
GO

/* 6) Datos de ejemplo */
INSERT INTO dbo.Owners (IdOwner, Name, Address, Photo, Birthday) VALUES
('OWN-1001','Alice','Cali', NULL,'1990-01-01'),
('OWN-1002','Bob','Bogotá',NULL,'1988-05-10'),
('OWN-1003','Carol','Medellín',NULL,'1992-09-21');

INSERT INTO dbo.Properties (IdProperty, Name, Address, Price, CodeInternal, [Year], IdOwner) VALUES
('PRO-1001','Sunny Apartment','Calle 1 #2-3, Cali',185000,'INT-01',2021,'OWN-1001'),
('PRO-1002','Cozy Studio','Cra 10 #20-30, Bogotá',98000,'INT-02',2020,'OWN-1002'),
('PRO-1003','Modern Loft','Av 80 #30-40, Medellín',240000,'INT-03',2022,'OWN-1003'),
('PRO-1004','Family House','Calle 50 #7-25, Barranquilla',320000,'INT-04',2019,'OWN-1001');

INSERT INTO dbo.PropertyImages (IdPropertyImage, IdProperty, [File], Enabled) VALUES
('IMG-1','PRO-1001','https://picsum.photos/seed/apt1/640/360',1),
('IMG-2','PRO-1001','https://picsum.photos/seed/apt1b/640/360',0),
('IMG-3','PRO-1002','https://picsum.photos/seed/apt2/640/360',1),
('IMG-4','PRO-1003','https://picsum.photos/seed/apt3/640/360',1),
('IMG-5','PRO-1004','https://picsum.photos/seed/apt4/640/360',1);

INSERT INTO dbo.PropertyTraces (IdPropertyTrace, IdProperty, DateSale, Name, [Value], Tax) VALUES
('TR-1','PRO-1001','2024-05-01','Sale 1',180000, 34200),
('TR-2','PRO-1001','2024-10-01','Sale 2',182000, 34580),
('TR-3','PRO-1003','2025-02-15','Sale A',238000, 45220);
GO

/* 7) Pruebas rápidas */
-- Filtros típicos del API:
-- por nombre
SELECT * FROM dbo.Properties WHERE Name LIKE '%Apartment%';

-- por dirección
SELECT * FROM dbo.Properties WHERE Address LIKE '%Cali%';

-- por rango de precio
SELECT * FROM dbo.Properties WHERE Price BETWEEN 100000 AND 250000;

-- “una imagen” habilitada por propiedad
SELECT p.IdProperty, p.Name, i.[File]
FROM dbo.Properties p
OUTER APPLY (
    SELECT TOP 1 [File]
    FROM dbo.PropertyImages i
    WHERE i.IdProperty = p.IdProperty
      AND i.Enabled = 1
    ORDER BY i.IdPropertyImage
) i
ORDER BY p.Price;
GO
