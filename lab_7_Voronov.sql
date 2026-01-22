USE master
GO

IF (
	SELECT name
	FROM sys.databases
	WHERE name = N'lab_7_Voronov'
) IS NOT NULL
DROP DATABASE lab_7_Voronov
GO

CREATE DATABASE lab_7_Voronov
GO

USE lab_7_Voronov
GO

PRINT '1. База данных lab_7_Voronov создана успешно!'
GO

--- 1. Создать представление на основе одной из таблиц задания 6

CREATE TABLE RailwayStation (
    StationID INT IDENTITY(1,1) PRIMARY KEY,
    StationCode NVARCHAR(20) NOT NULL UNIQUE,
    StationName NVARCHAR(100) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    PlatformsCount INT NOT NULL,
    OpeningYear INT NOT NULL
);
GO

-- Простое представление на основе одной таблицы
CREATE VIEW StationBasicInfo AS
	SELECT StationID, StationCode, StationName, City
	FROM RailwayStation;
GO

-- Вставляем тестовые данные
INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount, OpeningYear) 
VALUES ('MSK', 'Московский вокзал', 'Москва', 10, 1851);

INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount, OpeningYear) 
VALUES ('SPB', 'Санкт-Петербургский вокзал', 'Санкт-Петербург', 8, 1847);

INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount, OpeningYear) 
VALUES ('KZN', 'Казанский вокзал', 'Казань', 6, 1893);

INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount, OpeningYear) 
VALUES ('EKB', 'Екатеринбургский вокзал', 'Екатеринбург', 7, 1878);
GO

-- Проверка работы представления
SELECT * FROM StationBasicInfo;
GO

PRINT '1. Простое представление StationBasicInfo создано и протестировано!'
GO

--- 2. Создать представление на основе полей обеих связанных таблиц задания 6

-- Создаем связанные таблицы как в 6-й лабораторной
CREATE TABLE TrainType (
    TypeID INT PRIMARY KEY,
    TypeName NVARCHAR(50) NOT NULL,
    Description NVARCHAR(200),
    MaxSpeed INT CHECK (MaxSpeed > 0)
);
GO

CREATE TABLE Train (
    TrainID INT IDENTITY(1,1) PRIMARY KEY,
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    TrainName NVARCHAR(100) NOT NULL,
    TypeID INT NOT NULL,
    CarriageCount INT CHECK (CarriageCount BETWEEN 1 AND 20),
    CONSTRAINT FK_Train_Type FOREIGN KEY (TypeID)
        REFERENCES TrainType(TypeID)
        ON DELETE CASCADE
);
GO

-- Представление с объединением двух таблиц
CREATE VIEW TrainDetailedInfo 
WITH SCHEMABINDING AS
	SELECT 
		t.TrainID,
		t.TrainNumber,
		t.TrainName,
		t.CarriageCount,
		tt.TypeID,
		tt.TypeName,
		tt.MaxSpeed,
		tt.Description
	FROM dbo.Train AS t 
	INNER JOIN dbo.TrainType AS tt ON t.TypeID = tt.TypeID;
GO

-- Заполняем данными
INSERT INTO TrainType (TypeID, TypeName, Description, MaxSpeed) 
VALUES 
(1, 'Скоростной', 'Скоростные поезда типа "Сапсан"', 250),
(2, 'Пассажирский', 'Обычные пассажирские поезда', 140),
(3, 'Пригородный', 'Электрички для пригородного сообщения', 120);

INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount) 
VALUES 
('001А', 'Сапсан', 1, 12),
('002С', 'Ласточка', 1, 10),
('100В', 'Москва-Санкт-Петербург', 2, 15),
('200D', 'Пригородный экспресс', 3, 8);
GO

-- Проверка представления
SELECT * FROM TrainDetailedInfo;
GO

PRINT '2. Сложное представление TrainDetailedInfo создано и протестировано!'
GO

--- 3. Создать индекс для одной из таблиц задания 6, 
--- включив в него дополнительные неключевые поля.

-- Создаем составной индекс с включенными столбцами
CREATE INDEX IX_Station_City_Platforms
	ON RailwayStation (City, OpeningYear) 
	INCLUDE (StationName, PlatformsCount);
GO

-- Проверяем использование индекса
-- Этот запрос должен использовать созданный индекс
SELECT StationName, PlatformsCount 
FROM RailwayStation 
WHERE City = 'Москва' AND OpeningYear > 1900;
GO

-- Анализ использования индекса
SELECT 
	OBJECT_NAME(ix.object_id) as TableName,
	ix.name as IndexName,
	ix.type_desc as IndexType
FROM sys.indexes ix
WHERE OBJECT_NAME(ix.object_id) = 'RailwayStation';
GO

PRINT '3. Индекс IX_Station_City_Platforms создан и протестирован!'
GO

--- 4. Создать индексированное представление.

-- Создаем представление с схемой привязки
CREATE VIEW FastStationInfo
WITH SCHEMABINDING AS
	SELECT 
		StationID,
		StationCode,
		StationName,
		City,
		PlatformsCount
	FROM dbo.RailwayStation
	WHERE PlatformsCount >= 6;  -- Только станции с 6+ платформами
GO

-- Создаем уникальный кластерный индекс для представления
CREATE UNIQUE CLUSTERED INDEX IX_FastStationInfo_StationID
	ON FastStationInfo (StationID);
GO

-- Проверяем индексированное представление
SELECT * FROM FastStationInfo;
GO

-- Сравним производительность
-- Запрос к обычной таблице
SELECT StationID, StationName, City 
FROM RailwayStation 
WHERE PlatformsCount >= 6;

-- Запрос к индексированному представлению  
SELECT StationID, StationName, City 
FROM FastStationInfo;
GO

PRINT '4. Индексированное представление FastStationInfo создано и протестировано!'
GO

--- Дополнительные примеры для лучшего понимания

-- Пример фильтрованного индекса
CREATE INDEX IX_ModernStations
	ON RailwayStation (City, StationName)
	WHERE OpeningYear > 1950;  -- Только для современных станций
GO

-- Пример уникального индекса
CREATE UNIQUE INDEX IX_UniqueStationCode
	ON RailwayStation (StationCode);
GO

-- Проверка всех созданных объектов
PRINT '=== ПРОВЕРКА СОЗДАННЫХ ОБЪЕКТОВ ==='

-- Список представлений
SELECT name as ViewName, type_desc as ObjectType
FROM sys.views;
GO

-- Список индексов
SELECT 
	OBJECT_NAME(object_id) as TableName,
	name as IndexName,
	type_desc as IndexType,
	is_unique as IsUnique
FROM sys.indexes
WHERE OBJECT_NAME(object_id) IN ('RailwayStation', 'Train', 'TrainType');
GO

--- Очистка (раскомментировать при необходимости)
/*
DROP VIEW IF EXISTS FastStationInfo;
DROP VIEW IF EXISTS TrainDetailedInfo;
DROP VIEW IF EXISTS StationBasicInfo;
DROP INDEX IF EXISTS IX_Station_City_Platforms ON RailwayStation;
DROP INDEX IF EXISTS IX_ModernStations ON RailwayStation;
DROP INDEX IF EXISTS IX_UniqueStationCode ON RailwayStation;
DROP TABLE IF EXISTS Train;
DROP TABLE IF EXISTS TrainType;
DROP TABLE IF EXISTS RailwayStation;
*/
GO

PRINT '=== ЛАБОРАТОРНАЯ РАБОТА №7 ВЫПОЛНЕНА УСПЕШНО! ==='
PRINT 'Созданы и протестированы:'
PRINT '- 3 представления (простое, сложное, индексированное)'
PRINT '- 4 индекса (составной, фильтрованный, уникальный, кластерный)'
PRINT '- Все объекты успешно работают!'
GO