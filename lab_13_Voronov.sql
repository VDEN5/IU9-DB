USE master;
GO

IF DB_ID(N'first') IS NOT NULL
BEGIN
    ALTER DATABASE first SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE first;
END
GO

IF DB_ID(N'second') IS NOT NULL
BEGIN
    ALTER DATABASE second SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE second;
END
GO

CREATE DATABASE first
GO

CREATE DATABASE second
GO

USE first
GO

DROP TABLE IF EXISTS TRAIN;
GO

CREATE TABLE TRAIN(
    TrainID INT CHECK (TrainID <= 5) PRIMARY KEY,--1 элемент в распиле
    TrainNumber VARCHAR(8) NOT NULL,
    Model NVARCHAR(10) NOT NULL,
    PassengerCapacity SMALLINT NOT NULL,
    Status TINYINT NOT NULL DEFAULT (1) CHECK (Status IN (1, 2))
)
GO

USE second
GO

DROP TABLE IF EXISTS TRAIN;
GO

CREATE TABLE TRAIN(
    TrainID INT CHECK (TrainID > 5) PRIMARY KEY,--2 элемент в распиле
    TrainNumber VARCHAR(8) NOT NULL,
    Model NVARCHAR(10) NOT NULL,
    PassengerCapacity SMALLINT NOT NULL,
    Status TINYINT NOT NULL DEFAULT (1) CHECK (Status IN (1, 2))
)
GO


DROP VIEW IF EXISTS TrainSectionView
GO
--ну или склейка, образно говоря
CREATE VIEW TrainSectionView AS
    SELECT * FROM first.dbo.TRAIN
    UNION ALL
    SELECT * FROM second.dbo.TRAIN
GO

-- Вставляем тестовые данные в склейку
INSERT INTO TrainSectionView (TrainID, TrainNumber, Model, PassengerCapacity, Status) VALUES
(1, '001A', 'Ласточка', 180, 1),
(2, '002C', 'Сапсан', 200, 1),
(10, '100B', 'Стриж', 160, 1)
GO

SELECT * FROM TrainSectionView
SELECT * FROM first.dbo.TRAIN
SELECT * FROM second.dbo.TRAIN

-- Обновляем данные через представление
UPDATE TrainSectionView SET Model = 'Экспресс' WHERE Model = 'Сапсан'
GO
-- переезд должен быть совершен, ошбики нет сто проц
UPDATE TrainSectionView SET TrainID = 8 WHERE TrainID = 1;
GO
-- Удаляем данные через представление
DELETE TrainSectionView WHERE Model = 'Экспресс'

SELECT * FROM first.dbo.TRAIN
SELECT * FROM second.dbo.TRAIN
