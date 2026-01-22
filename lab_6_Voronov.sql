USE master
GO

IF (
	SELECT name
	FROM sys.databases
	WHERE name = N'lab_6_Voronov'
) IS NOT NULL
DROP DATABASE lab_6_Voronov
GO

CREATE DATABASE lab_6_Voronov
GO

USE lab_6_Voronov
GO

PRINT '1. База данных lab_6_Voronov создана успешно!'
GO

-- 1 Создать таблицу с автоинкрементным первичным ключом. 
-- Изучить функции, предназначенные для получения сгенерированного значения IDENTITY.

CREATE TABLE RailwayStation (
    StationID INT IDENTITY(1,1) PRIMARY KEY,
    StationCode NVARCHAR(20) NOT NULL UNIQUE,
    StationName NVARCHAR(100) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    PlatformsCount INT NOT NULL
);
GO

INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount) 
VALUES ('MSK', 'Московский вокзал', 'Москва', 10);

INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount) 
VALUES ('SPB', 'Санкт-Петербургский вокзал', 'Санкт-Петербург', 8);

SELECT * FROM RailwayStation;

-- Получение сгенерированного значения IDENTITY
DECLARE @NewStationID INT;
INSERT INTO RailwayStation (StationCode, StationName, City, PlatformsCount) 
VALUES ('KZN', 'Казанский вокзал', 'Казань', 6);

SET @NewStationID = SCOPE_IDENTITY();
SELECT @NewStationID AS GeneratedStationID;

-- Альтернативные функции для получения IDENTITY
SELECT SCOPE_IDENTITY() AS ScopeIdentity;
SELECT @@IDENTITY AS GlobalIdentity;
SELECT IDENT_CURRENT('RailwayStation') AS CurrentIdentity;

PRINT '1. Таблица RailwayStation с автоинкрементным ключом создана успешно!'
GO

-- 2 Добавить поля, для которых используются ограничения (CHECK), 
-- значения по умолчанию (DEFAULT), также использовать встроенные 
-- функции для вычисления значений.

CREATE TABLE TrainSchedule (
    ScheduleID INT IDENTITY(1,1) PRIMARY KEY,
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    DepartureStation NVARCHAR(100) NOT NULL,
    ArrivalStation NVARCHAR(100) NOT NULL,
    DepartureTime TIME NOT NULL,
    ArrivalTime TIME NOT NULL,
    
    -- CHECK ограничения
    CarriageCount INT CHECK (CarriageCount BETWEEN 1 AND 20) DEFAULT 10,
    TicketPrice DECIMAL(10,2) CHECK (TicketPrice > 0) DEFAULT 500.00,
    
    -- DEFAULT значения с функциями
    CreatedDate DATETIME DEFAULT GETDATE(),
    UpdatedDate DATETIME DEFAULT GETDATE(),
    
    -- Вычисляемые поля
    TravelDuration AS (DATEDIFF(MINUTE, DepartureTime, ArrivalTime)),
    IsExpress BIT DEFAULT 0
);
GO

INSERT INTO TrainSchedule (TrainNumber, DepartureStation, ArrivalStation, DepartureTime, ArrivalTime, CarriageCount)
VALUES ('001А', 'Москва', 'Санкт-Петербург', '08:00', '12:30', 12);

INSERT INTO TrainSchedule (TrainNumber, DepartureStation, ArrivalStation, DepartureTime, ArrivalTime, TicketPrice, IsExpress)
VALUES ('002С', 'Москва', 'Казань', '10:15', '16:45', 750.00, 1);

-- Проверка CHECK ограничения (должно вызвать ошибку)
-- INSERT INTO TrainSchedule (TrainNumber, DepartureStation, ArrivalStation, DepartureTime, ArrivalTime, TicketPrice)
-- VALUES ('003В', 'Москва', 'Новосибирск', '14:00', '15:00', -100.00);

SELECT * FROM TrainSchedule;

PRINT '2. Таблица TrainSchedule с ограничениями CHECK и DEFAULT создана успешно!'
GO

-- 3 Создать таблицу с первичным ключом на основе глобального уникального идентификатора.

CREATE TABLE RailwayEmployee (
    EmployeeID UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    PassportNumber NVARCHAR(10) NOT NULL UNIQUE,
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    MiddleName NVARCHAR(50),
    Position NVARCHAR(50) NOT NULL,
    HireDate DATE DEFAULT GETDATE(),
    Salary DECIMAL(10,2) CHECK (Salary >= 0),
    Email NVARCHAR(255),
    PhoneNumber NVARCHAR(15)
);
GO

INSERT INTO RailwayEmployee (PassportNumber, FirstName, LastName, MiddleName, Position, Salary, Email, PhoneNumber)
VALUES ('4518737303', 'Иван', 'Петров', 'Сергеевич', 'Машинист', 85000.00, 'i.petrov@railway.ru', '+79161234567');

INSERT INTO RailwayEmployee (PassportNumber, FirstName, LastName, Position, Salary, Email, PhoneNumber)
VALUES ('4518737304', 'Мария', 'Сидорова', 'Диспетчер', 75000.00, 'm.sidorova@railway.ru', '+79161234568');

SELECT * FROM RailwayEmployee;

PRINT '3. Таблица RailwayEmployee с GUID первичным ключом создана успешно!'
GO

-- 4 Создать таблицу с первичным ключом на основе последовательности.

CREATE SEQUENCE TicketSequence 
AS INT 
START WITH 1000 
INCREMENT BY 1 
MINVALUE 1000
MAXVALUE 999999
CYCLE;
GO

CREATE TABLE TrainTicket (
    TicketID INT PRIMARY KEY DEFAULT NEXT VALUE FOR TicketSequence,
    TicketNumber NVARCHAR(20) NOT NULL UNIQUE,
    TrainNumber NVARCHAR(20) NOT NULL,
    PassengerName NVARCHAR(100) NOT NULL,
    PassengerDocument NVARCHAR(20) NOT NULL,
    DepartureDate DATE NOT NULL,
    CarriageNumber INT NOT NULL,
    SeatNumber INT NOT NULL,
    PurchaseDate DATETIME DEFAULT GETDATE(),
    TicketStatus NVARCHAR(20) DEFAULT 'Active'
);
GO

INSERT INTO TrainTicket (TicketNumber, TrainNumber, PassengerName, PassengerDocument, DepartureDate, CarriageNumber, SeatNumber)
VALUES ('TK001', '001А', 'Алексей Воронов', '4518737305', '2024-12-20', 5, 12);

INSERT INTO TrainTicket (TicketNumber, TrainNumber, PassengerName, PassengerDocument, DepartureDate, CarriageNumber, SeatNumber)
VALUES ('TK002', '002С', 'Елена Иванова', '4518737306', '2024-12-21', 3, 8);

INSERT INTO TrainTicket (TicketNumber, TrainNumber, PassengerName, PassengerDocument, DepartureDate, CarriageNumber, SeatNumber)
VALUES ('TK003', '001А', 'Дмитрий Козлов', '4518737307', '2024-12-20', 5, 15);

SELECT * FROM TrainTicket;

PRINT '4. Таблица TrainTicket с последовательностью создана успешно!'
GO

-- 5 Создать две связанные таблицы, и протестировать на них различные варианты 
-- действий для ограничений ссылочной целостности (NO ACTION | CASCADE | SET NULL | SET DEFAULT).

-- Создание родительской таблицы
CREATE TABLE TrainType (
    TypeID INT PRIMARY KEY,
    TypeName NVARCHAR(50) NOT NULL,
    Description NVARCHAR(200),
    MaxSpeed INT CHECK (MaxSpeed > 0)
);
GO

-- Заполнение родительской таблицы
INSERT INTO TrainType (TypeID, TypeName, Description, MaxSpeed) 
VALUES 
(1, 'Скоростной', 'Скоростные поезда типа "Сапсан"', 250),
(2, 'Пассажирский', 'Обычные пассажирские поезда', 140),
(3, 'Пригородный', 'Электрички для пригородного сообщения', 120);
GO

-- Тестирование различных вариантов ссылочной целостности

-- 5.1 CASCADE
PRINT '5.1 Тестирование CASCADE...'
CREATE TABLE Train_Cascade (
    TrainID INT PRIMARY KEY IDENTITY(1,1),
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    TypeID INT,
    CONSTRAINT FK_Train_Type_Cascade FOREIGN KEY (TypeID)
        REFERENCES TrainType(TypeID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);
GO

INSERT INTO Train_Cascade (TrainNumber, TypeID) VALUES ('001А', 1);
INSERT INTO Train_Cascade (TrainNumber, TypeID) VALUES ('002С', 2);

SELECT * FROM Train_Cascade;

-- Тест CASCADE DELETE
DELETE FROM TrainType WHERE TypeID = 1;
SELECT * FROM Train_Cascade; -- Запись с TypeID = 1 должна удалиться

DROP TABLE Train_Cascade;
GO

-- 5.2 NO ACTION
PRINT '5.2 Тестирование NO ACTION...'
CREATE TABLE Train_NoAction (
    TrainID INT PRIMARY KEY IDENTITY(1,1),
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    TypeID INT,
    CONSTRAINT FK_Train_Type_NoAction FOREIGN KEY (TypeID)
        REFERENCES TrainType(TypeID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
);
GO

INSERT INTO Train_NoAction (TrainNumber, TypeID) VALUES ('003В', 2);

-- Тест NO ACTION (должен вызвать ошибку)
BEGIN TRY
    DELETE FROM TrainType WHERE TypeID = 2;
END TRY
BEGIN CATCH
    PRINT 'Ошибка при NO ACTION: ' + ERROR_MESSAGE();
END CATCH

SELECT * FROM Train_NoAction;

DROP TABLE Train_NoAction;
GO

-- 5.3 SET NULL
PRINT '5.3 Тестирование SET NULL...'
CREATE TABLE Train_SetNull (
    TrainID INT PRIMARY KEY IDENTITY(1,1),
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    TypeID INT,
    CONSTRAINT FK_Train_Type_SetNull FOREIGN KEY (TypeID)
        REFERENCES TrainType(TypeID)
        ON DELETE SET NULL
        ON UPDATE SET NULL
);
GO

INSERT INTO Train_SetNull (TrainNumber, TypeID) VALUES ('004D', 3);

SELECT * FROM Train_SetNull;

-- Тест SET NULL
DELETE FROM TrainType WHERE TypeID = 3;
SELECT * FROM Train_SetNull; -- TypeID должен стать NULL

DROP TABLE Train_SetNull;
GO

-- 5.4 SET DEFAULT
PRINT '5.4 Тестирование SET DEFAULT...'

-- Добавляем запись с TypeID = 0 для DEFAULT
INSERT INTO TrainType (TypeID, TypeName, Description, MaxSpeed) 
VALUES (0, 'Неизвестный', 'Тип не определен', 0);
GO

CREATE TABLE Train_SetDefault (
    TrainID INT PRIMARY KEY IDENTITY(1,1),
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    TypeID INT DEFAULT 0,
    CONSTRAINT FK_Train_Type_SetDefault FOREIGN KEY (TypeID)
        REFERENCES TrainType(TypeID)
        ON DELETE SET DEFAULT
        ON UPDATE SET DEFAULT
);
GO

INSERT INTO Train_SetDefault (TrainNumber, TypeID) VALUES ('005E', 2);

SELECT * FROM Train_SetDefault;

-- Тест SET DEFAULT
DELETE FROM TrainType WHERE TypeID = 2;
SELECT * FROM Train_SetDefault; -- TypeID должен стать 0 (DEFAULT)

DROP TABLE Train_SetDefault;
GO

-- Очистка
DROP TABLE IF EXISTS TrainTicket;
DROP SEQUENCE IF EXISTS TicketSequence;
DROP TABLE IF EXISTS RailwayEmployee;
DROP TABLE IF EXISTS TrainSchedule;
DROP TABLE IF EXISTS RailwayStation;
DROP TABLE IF EXISTS TrainType;
GO

PRINT '=== ЛАБОРАТОРНАЯ РАБОТА №6 ВЫПОЛНЕНА УСПЕШНО! ==='