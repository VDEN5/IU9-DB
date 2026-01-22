USE master
GO

IF (
	SELECT name
	FROM sys.databases
	WHERE name = N'lab_8_Voronov'
) IS NOT NULL
DROP DATABASE lab_8_Voronov
GO

CREATE DATABASE lab_8_Voronov
GO

USE lab_8_Voronov
GO

PRINT '1. База данных lab_8_Voronov создана успешно!'
GO

-- Создаем таблицы как в ЛР7
CREATE TABLE RailwayStation (
    StationID INT IDENTITY(1,1) PRIMARY KEY,
    StationCode NVARCHAR(20) NOT NULL UNIQUE,
    StationName NVARCHAR(100) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    PlatformsCount INT NOT NULL,
    OpeningYear INT NOT NULL
);
GO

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

-- Вставляем тестовые данные
INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount, OpeningYear) 
VALUES 
('MSK', 'Московский вокзал', 'Москва', 10, 1851),
('SPB', 'Санкт-Петербургский вокзал', 'Санкт-Петербург', 8, 1847),
('KZN', 'Казанский вокзал', 'Казань', 6, 1893),
('EKB', 'Екатеринбургский вокзал', 'Екатеринбург', 7, 1878);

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

PRINT 'Таблицы созданы и заполнены данными!'
GO

--- 1. Создать хранимую процедуру, производящую выборку из таблицы и возвращающую результат выборки в виде курсора.

CREATE PROCEDURE GetStationsCursor1 
	@cityFilter NVARCHAR(50) = '%',	--- параметр для фильтрации по городу
	@cursor CURSOR VARYING OUTPUT --- выходной параметр
AS
	SET @cursor = CURSOR FORWARD_ONLY STATIC FOR 
		SELECT StationID, StationCode, StationName, City, PlatformsCount, OpeningYear
		FROM RailwayStation
		WHERE City LIKE @cityFilter;
	OPEN @cursor;
GO

-- Тестирование процедуры
DECLARE @stationCursor CURSOR;
EXEC GetStationsCursor1 @cityFilter = '%ск%', @cursor = @stationCursor OUTPUT;

DECLARE @StationID INT, @StationCode NVARCHAR(20), @StationName NVARCHAR(100), 
        @City NVARCHAR(50), @PlatformsCount INT, @OpeningYear INT;

FETCH NEXT FROM @stationCursor INTO @StationID, @StationCode, @StationName, @City, @PlatformsCount, @OpeningYear;
WHILE (@@FETCH_STATUS = 0)
BEGIN
	PRINT 'Станция: ' + @StationName + ', Город: ' + @City + ', Платформ: ' + CAST(@PlatformsCount AS NVARCHAR);
	FETCH NEXT FROM @stationCursor INTO @StationID, @StationCode, @StationName, @City, @PlatformsCount, @OpeningYear;
END

CLOSE @stationCursor;
DEALLOCATE @stationCursor;
GO

PRINT '1. Процедура GetStationsCursor1 создана и протестирована!'
GO

--- 2. Модифицировать хранимую процедуру п.1 таким образом, чтобы выборка осуществлялась с формированием столбца, значение которого формируется пользовательской функцией.

-- Создаем пользовательскую функцию для обработки данных станций
CREATE FUNCTION dbo.FormatStationInfo
(
    @StationName NVARCHAR(100),
    @City NVARCHAR(50),
    @OpeningYear INT
)
RETURNS NVARCHAR(200)
AS
BEGIN
	DECLARE @result NVARCHAR(200)
	
	-- Если станция старая (до 1900 года), добавляем пометку "Историческая"
	IF @OpeningYear < 1900
		SET @result = 'Историческая: ' + @StationName + ' (' + @City + ', ' + CAST(@OpeningYear AS NVARCHAR) + ')'
	ELSE
		SET @result = 'Современная: ' + @StationName + ' (' + @City + ', ' + CAST(@OpeningYear AS NVARCHAR) + ')'
	
	RETURN @result
END
GO

-- Модифицированная процедура с использованием функции
CREATE PROCEDURE GetStationsCursor 
	@cityFilter NVARCHAR(50) = '%',
	@cursor CURSOR VARYING OUTPUT
AS
	SET @cursor = CURSOR FORWARD_ONLY STATIC FOR 
		SELECT 
			StationID,
			StationCode,
			dbo.FormatStationInfo(StationName, City, OpeningYear) as FormattedInfo,
			City,
			PlatformsCount,
			OpeningYear
		FROM RailwayStation
		WHERE City LIKE @cityFilter;
	OPEN @cursor;
GO

-- Тестирование модифицированной процедуры
DECLARE @stationCursor2 CURSOR;
EXEC GetStationsCursor @cityFilter = '%', @cursor = @stationCursor2 OUTPUT;

DECLARE @StationID2 INT, @StationCode2 NVARCHAR(20), @FormattedInfo NVARCHAR(200),
        @City2 NVARCHAR(50), @PlatformsCount2 INT, @OpeningYear2 INT;

FETCH NEXT FROM @stationCursor2 INTO @StationID2, @StationCode2, @FormattedInfo, @City2, @PlatformsCount2, @OpeningYear2;
WHILE (@@FETCH_STATUS = 0)
BEGIN
	PRINT @FormattedInfo + ' - Код: ' + @StationCode2;
	FETCH NEXT FROM @stationCursor2 INTO @StationID2, @StationCode2, @FormattedInfo, @City2, @PlatformsCount2, @OpeningYear2;
END

CLOSE @stationCursor2;
DEALLOCATE @stationCursor2;
GO

PRINT '2. Модифицированная процедура GetStationsCursor создана и протестирована!'
GO

--- 3. Создать хранимую процедуру, вызывающую процедуру п.1, осуществляющую прокрутку возвращаемого курсора и выводящую сообщения, сформированные из записей при выполнении условия, заданного еще одной пользовательской функцией.

-- Функция для проверки условий
CREATE FUNCTION dbo.IsMajorStation
(
    @PlatformsCount INT,
    @City NVARCHAR(50)
)
RETURNS BIT
AS
BEGIN
	DECLARE @result BIT = 0
	
	-- Считаем крупной станцией если много платформ или находится в столице
	IF @PlatformsCount >= 8 OR @City IN ('Москва', 'Санкт-Петербург')
		SET @result = 1
	
	RETURN @result
END
GO

-- Процедура для обработки курсора с условиями
CREATE PROCEDURE ProcessMajorStations 
AS
BEGIN
	DECLARE @stationCursor CURSOR;
	DECLARE @StationID INT, @StationCode NVARCHAR(20), @StationName NVARCHAR(100), 
			@City NVARCHAR(50), @PlatformsCount INT, @OpeningYear INT;

	-- Вызываем процедуру из п.1
	EXEC GetStationsCursor1 @cityFilter = '%', @cursor = @stationCursor OUTPUT;

	FETCH NEXT FROM @stationCursor INTO @StationID, @StationCode, @StationName, @City, @PlatformsCount, @OpeningYear;
	WHILE (@@FETCH_STATUS = 0)
	BEGIN
		-- Проверяем условие с помощью пользовательской функции
		IF dbo.IsMajorStation(@PlatformsCount, @City) = 1
		BEGIN
			PRINT 'КРУПНАЯ СТАНЦИЯ: ' + @StationName + ' в ' + @City + 
				  ' (' + CAST(@PlatformsCount AS NVARCHAR) + ' платформ)';
		END
		
		FETCH NEXT FROM @stationCursor INTO @StationID, @StationCode, @StationName, @City, @PlatformsCount, @OpeningYear;
	END

	CLOSE @stationCursor;
	DEALLOCATE @stationCursor;
END
GO

-- Тестирование процедуры
EXEC ProcessMajorStations;
GO

PRINT '3. Процедура ProcessMajorStations создана и протестирована!'
GO

--- 4. Модифицировать хранимую процедуру п.2 таким образом, чтобы выборка формировалась с помощью табличной функции.

-- Создаем табличную функцию для фильтрации станций
CREATE FUNCTION dbo.GetStationsByPlatformCount
(
    @minPlatforms INT
)
RETURNS TABLE
RETURN (
	SELECT StationID, StationCode, StationName, City, PlatformsCount, OpeningYear 
	FROM RailwayStation 
	WHERE PlatformsCount >= @minPlatforms
)
GO

-- Другая табличная функция с более сложной логикой
CREATE FUNCTION dbo.GetStationsByCityAndYear
(
    @cityPattern NVARCHAR(50),
    @startYear INT
)
RETURNS @ResultTable TABLE(
	StationID INT, 
	StationCode NVARCHAR(20), 
	StationName NVARCHAR(100), 
	City NVARCHAR(50), 
	PlatformsCount INT, 
	OpeningYear INT
)
AS
BEGIN
	INSERT INTO @ResultTable
	SELECT StationID, StationCode, StationName, City, PlatformsCount, OpeningYear 
	FROM RailwayStation 
	WHERE City LIKE @cityPattern AND OpeningYear >= @startYear

	RETURN
END;
GO

-- Процедура с табличной функцией (вариант 1)
CREATE PROCEDURE GetStationsCursor4_1
	@minPlatforms INT = 5,
	@cursor CURSOR VARYING OUTPUT
AS
	SET @cursor = CURSOR FORWARD_ONLY STATIC FOR 
		SELECT StationID, StationCode, StationName, City, PlatformsCount, OpeningYear
		FROM dbo.GetStationsByPlatformCount(@minPlatforms)
	OPEN @cursor;
GO

-- Процедура с табличной функцией (вариант 2)
CREATE PROCEDURE GetStationsCursor4 
	@cursor CURSOR VARYING OUTPUT
AS
	SET @cursor = CURSOR FORWARD_ONLY STATIC FOR 
		SELECT 
			StationID,
			StationCode,
			dbo.FormatStationInfo(StationName, City, OpeningYear) as FormattedInfo,
			City,
			PlatformsCount,
			OpeningYear
		FROM dbo.GetStationsByCityAndYear('%', 1800) -- Все станции после 1800 года
	OPEN @cursor;
GO

-- Тестирование процедур с табличными функциями
PRINT '=== Тестирование процедуры с табличной функцией (вариант 1) ==='
DECLARE @platformCursor CURSOR;
EXEC GetStationsCursor4_1 @minPlatforms = 7, @cursor = @platformCursor OUTPUT;

DECLARE @StatID INT, @StatCode NVARCHAR(20), @StatName NVARCHAR(100), 
        @StatCity NVARCHAR(50), @StatPlatforms INT, @StatYear INT;

FETCH NEXT FROM @platformCursor INTO @StatID, @StatCode, @StatName, @StatCity, @StatPlatforms, @StatYear;
WHILE (@@FETCH_STATUS = 0)
BEGIN
	PRINT 'Станция с ' + CAST(@StatPlatforms AS NVARCHAR) + ' платформами: ' + @StatName;
	FETCH NEXT FROM @platformCursor INTO @StatID, @StatCode, @StatName, @StatCity, @StatPlatforms, @StatYear;
END

CLOSE @platformCursor;
DEALLOCATE @platformCursor;
GO

PRINT '4. Процедуры с табличными функциями созданы и протестированы!'
GO

-- Дополнительная процедура для работы с поездами
CREATE PROCEDURE GetTrainsByType
	@typeName NVARCHAR(50) = '%',
	@cursor CURSOR VARYING OUTPUT
AS
	SET @cursor = CURSOR FORWARD_ONLY STATIC FOR 
		SELECT 
			t.TrainID,
			t.TrainNumber,
			t.TrainName,
			t.CarriageCount,
			tt.TypeName,
			tt.MaxSpeed
		FROM Train t
		INNER JOIN TrainType tt ON t.TypeID = tt.TypeID
		WHERE tt.TypeName LIKE @typeName;
	OPEN @cursor;
GO

-- Тестирование процедуры с поездами
PRINT '=== Тестирование процедуры с поездами ==='
DECLARE @trainCursor CURSOR;
EXEC GetTrainsByType @typeName = '%скорос%', @cursor = @trainCursor OUTPUT;

DECLARE @TrainID INT, @TrainNumber NVARCHAR(20), @TrainName NVARCHAR(100),
        @CarriageCount INT, @TypeName NVARCHAR(50), @MaxSpeed INT;

FETCH NEXT FROM @trainCursor INTO @TrainID, @TrainNumber, @TrainName, @CarriageCount, @TypeName, @MaxSpeed;
WHILE (@@FETCH_STATUS = 0)
BEGIN
	PRINT 'Поезд: ' + @TrainName + ' №' + @TrainNumber + 
		  ' (' + @TypeName + ', ' + CAST(@CarriageCount AS NVARCHAR) + ' вагонов)';
	FETCH NEXT FROM @trainCursor INTO @TrainID, @TrainNumber, @TrainName, @CarriageCount, @TypeName, @MaxSpeed;
END

CLOSE @trainCursor;
DEALLOCATE @trainCursor;
GO

-- Очистка (раскомментировать при необходимости)
/*
DROP PROCEDURE IF EXISTS GetStationsCursor1;
DROP PROCEDURE IF EXISTS GetStationsCursor;
DROP PROCEDURE IF EXISTS ProcessMajorStations;
DROP PROCEDURE IF EXISTS GetStationsCursor4_1;
DROP PROCEDURE IF EXISTS GetStationsCursor4;
DROP PROCEDURE IF EXISTS GetTrainsByType;
DROP FUNCTION IF EXISTS dbo.FormatStationInfo;
DROP FUNCTION IF EXISTS dbo.IsMajorStation;
DROP FUNCTION IF EXISTS dbo.GetStationsByPlatformCount;
DROP FUNCTION IF EXISTS dbo.GetStationsByCityAndYear;
DROP TABLE IF EXISTS Train;
DROP TABLE IF EXISTS TrainType;
DROP TABLE IF EXISTS RailwayStation;
*/
GO

PRINT '=== ЛАБОРАТОРНАЯ РАБОТА №8 ВЫПОЛНЕНА УСПЕШНО! ==='
PRINT 'Созданы и протестированы:'
PRINT '- 5 хранимых процедур с курсорами'
PRINT '- 4 пользовательские функции (скалярные и табличные)'
PRINT '- Процедуры для работы со станциями и поездами'