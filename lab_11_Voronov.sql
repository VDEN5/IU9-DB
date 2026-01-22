-- Лабораторная работа 11
USE master;
GO
--создаем п. 1
IF DB_ID(N'Lab11') IS NOT NULL
BEGIN
    ALTER DATABASE Lab11 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Lab11;
END
GO

CREATE DATABASE Lab11;
GO

USE Lab11;
GO

-- Таблица TRAIN
IF OBJECT_ID(N'TRAIN', N'U') IS NOT NULL
    DROP TABLE TRAIN;
GO

CREATE TABLE TRAIN
(
    TrainID INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    TrainNumber VARCHAR(8) NOT NULL,
    Model NVARCHAR(10) NOT NULL,
    PassengerCapacity SMALLINT NOT NULL,
    LoadCapacity NUMERIC(6,2) NOT NULL,
    TrainAge TINYINT NOT NULL,
    Status TINYINT NOT NULL DEFAULT (1) CHECK (Status IN (1, 2)),
    CONSTRAINT AK_TrainNumber UNIQUE (TrainNumber)
);

-- Таблица TRAIN_ROUTE
IF OBJECT_ID(N'TRAIN_ROUTE', N'U') IS NOT NULL
    DROP TABLE TRAIN_ROUTE;
GO

CREATE TABLE TRAIN_ROUTE
(
    RouteID INT NOT NULL PRIMARY KEY IDENTITY(1,1),      
    RouteNumber VARCHAR(5) NOT NULL,         
    RouteDate Date NOT NULL,        
    DepartureStation CHAR(3) NOT NULL,
    ArrivalStation CHAR(3) NOT NULL,
    BoardingTime DATETIME NOT NULL,
    DepartureTime DATETIME NOT NULL,
    ArrivalTime DATETIME NOT NULL,
    Status TINYINT NOT NULL DEFAULT 1 CHECK (Status IN (1, 2, 3, 4, 5)),  
    TrainID INT NOT NULL,
    CONSTRAINT AK_Route UNIQUE (RouteNumber, RouteDate),
    CONSTRAINT FK_TrainID FOREIGN KEY (TrainID) REFERENCES dbo.TRAIN(TrainID)--еще и категории имеются, это ссылочная, например, но и прочие имеются
    ON UPDATE NO ACTION
);

-- Таблица PASSENGER
IF OBJECT_ID(N'PASSENGER', N'U') IS NOT NULL
    DROP TABLE PASSENGER;
GO

CREATE TABLE PASSENGER
(
    PassengerID INT NOT NULL PRIMARY KEY IDENTITY(1,1),      
    DocumentNumber VARCHAR(14) NOT NULL,       
    FirstName NVARCHAR(30) NOT NULL,
    LastName NVARCHAR(30) NOT NULL,
    DateOfBirth DATE NOT NULL,
    Gender TINYINT NOT NULL CHECK (Gender IN (1,2)),      
    Citizenship CHAR(3) NOT NULL,
    CONSTRAINT AK_DocumentNumber UNIQUE (DocumentNumber)
);

-- Таблица TRAIN_CREW
IF OBJECT_ID(N'TRAIN_CREW', N'U') IS NOT NULL
    DROP TABLE TRAIN_CREW;
GO

CREATE TABLE TRAIN_CREW
(
    CrewID INT NOT NULL PRIMARY KEY IDENTITY(1,1),         
    LicenseNumber VARCHAR(15) NOT NULL,    
    FirstName NVARCHAR(30) NOT NULL,
    LastName  NVARCHAR(30) NOT NULL,
    Gender TINYINT NOT NULL CHECK (Gender IN (1, 2)),
    Position TINYINT NOT NULL CHECK (Position IN (1, 2, 3, 4)),
    ServiceHours DECIMAL(6,2) NOT NULL CHECK (ServiceHours >= 0),
    LicenseExpiryDate DATE Not NULL,
    CONSTRAINT AK_LicenseNumber UNIQUE (LicenseNumber)
);

-- Таблица REGIONAL_RZD_BRANCH
IF OBJECT_ID(N'REGIONAL_RZD_BRANCH', N'U') IS NOT NULL
    DROP TABLE REGIONAL_RZD_BRANCH;
GO

CREATE TABLE REGIONAL_RZD_BRANCH
(
    BranchID INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    BranchNumber VARCHAR(13) NOT NULL,        
    BranchBudget MONEY NOT NULL,
    RegistrationDate DATE NOT NULL,
    BranchAddress VARCHAR(4) NOT NULL,
    BranchCategory TINYINT NOT NULL CHECK (BranchCategory IN (1, 2, 3)), 
    CargoWeight DECIMAL(4,2) NULL,
    HandLuggageWeight DECIMAL(4,2) NULL,
    RouteID INT NOT NULL,
    PassengerID INT NOT NULL,
    CONSTRAINT AK_BranchNumber UNIQUE (BranchNumber),
    CONSTRAINT FK_RouteID FOREIGN KEY (RouteID) 
        REFERENCES dbo.TRAIN_ROUTE (RouteID)
    ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_PassengerID FOREIGN KEY (PassengerID) 
        REFERENCES dbo.PASSENGER (PassengerID)
    ON DELETE CASCADE ON UPDATE NO ACTION
);

-- Таблица ROUTE_CREW
IF OBJECT_ID(N'ROUTE_CREW', N'U') IS NOT NULL
    DROP TABLE ROUTE_CREW;
GO

CREATE TABLE ROUTE_CREW
(
    RouteID INT NOT NULL,
    CrewID   INT NOT NULL,
    CONSTRAINT PK_ROUTE_CREW PRIMARY KEY (RouteID, CrewID),
    CONSTRAINT FK_ROUTE_CREW_RouteID FOREIGN KEY (RouteID) REFERENCES dbo.TRAIN_ROUTE (RouteID)
    ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_ROUTE_CREW_CrewID FOREIGN KEY (CrewID) REFERENCES dbo.TRAIN_CREW (CrewID)
    ON DELETE CASCADE ON UPDATE NO ACTION
);

-- 1. Добавление столбцов (ALTER TABLE - соответствует заданию)
ALTER TABLE TRAIN
    ADD Manufacturer NVARCHAR(50) NOT NULL DEFAULT 'Неизвестно';
GO

-- 2. Добавление столбцов (ALTER TABLE - соответствует заданию)
ALTER TABLE TRAIN_ROUTE
    ADD RailwayCompany CHAR(2) NOT NULL DEFAULT 'RZ';
GO

-- Создание представления для TRAIN и TRAIN_ROUTE
IF OBJECT_ID(N'view_TrainWithRoute') IS NOT NULL
    DROP VIEW view_TrainWithRoute;
GO
--создание представления
CREATE VIEW view_TrainWithRoute
AS
    SELECT
        T.TrainID,
        T.TrainNumber,
        T.Model,
        T.PassengerCapacity,
        T.LoadCapacity,
        T.TrainAge,
        T.Status      AS TrainStatus,
        T.Manufacturer,
        R.RouteID,
        R.RouteNumber,
        R.RouteDate,
        R.DepartureStation,
        R.ArrivalStation,
        R.BoardingTime,
        R.DepartureTime,
        R.ArrivalTime,
        R.Status      AS RouteStatus,   
        R.RailwayCompany
    FROM TRAIN AS T
        LEFT JOIN TRAIN_ROUTE AS R
            ON R.TrainID = T.TrainID;
GO

-- вставка значений TRAIN (поезд) и TRAIN_ROUTE (поезд-станция) через представления. по факту если чего-то вдруг нет, то добавляем в нем недостаток. обеспечиваем М:М
IF OBJECT_ID(N'trigger_Insert_TrainWithRoute') IS NOT NULL
    DROP TRIGGER trigger_Insert_TrainWithRoute;
GO

CREATE TRIGGER trigger_Insert_TrainWithRoute
ON view_TrainWithRoute
INSTEAD OF INSERT
AS
BEGIN
    WITH DistinctTrain AS
    (
        SELECT DISTINCT
            i.TrainNumber,
            i.Model,
            i.PassengerCapacity,
            i.LoadCapacity,
            i.TrainAge,
            i.TrainStatus,
            i.Manufacturer
        FROM inserted i
        WHERE i.TrainNumber IS NOT NULL
    )
    
    INSERT INTO TRAIN
        (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer)
    SELECT
        DT.TrainNumber,
        DT.Model,
        DT.PassengerCapacity,
        DT.LoadCapacity,
        DT.TrainAge,
        DT.TrainStatus,
        DT.Manufacturer
    FROM DistinctTrain DT
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM TRAIN AS T
        WHERE T.TrainNumber = DT.TrainNumber
    );
    
    INSERT INTO TRAIN_ROUTE
        (RouteNumber, RouteDate, DepartureStation, ArrivalStation, BoardingTime, DepartureTime, ArrivalTime, Status, TrainID, RailwayCompany)
    SELECT
        i.RouteNumber,
        i.RouteDate,
        i.DepartureStation,
        i.ArrivalStation,
        i.BoardingTime,
        i.DepartureTime,
        i.ArrivalTime,
        i.RouteStatus,
        T.TrainID,
        i.RailwayCompany
    FROM inserted AS i
        INNER JOIN TRAIN AS T
            ON T.TrainNumber = i.TrainNumber;
END;
GO

-- Запрет прямой вставки в TRAIN
IF OBJECT_ID(N'trigger_PreventInsert_ToTrain') IS NOT NULL
    DROP TRIGGER trigger_PreventInsert_ToTrain;
GO

CREATE TRIGGER trigger_PreventInsert_ToTrain
ON TRAIN
INSTEAD OF INSERT
AS
BEGIN
    RAISERROR('Добавление записей в таблицу TRAIN запрещено. Для добавления данных использовать view_TrainWithRoute', 16, 1);
    ROLLBACK TRANSACTION;
END;
GO

-- ОТКЛЮЧАЕМ триггер на время вставки тестовых данных (можно было хоть закомментить, думаю его вообще убрать хотя). думал о вставке только лишь через него, в общем: он не важен
DISABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

-- Тест триггера trigger_Insert_TrainWithRoute
PRINT '=== Тест триггера вставки через представление ===';

-- 1. Вставляем новый поезд с маршрутом через представление
INSERT INTO view_TrainWithRoute
    (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, TrainStatus, Manufacturer,
     RouteNumber, RouteDate, DepartureStation, ArrivalStation, BoardingTime, DepartureTime, ArrivalTime, RouteStatus, RailwayCompany)
VALUES
    ('005H', 'ЧС7', 120, 1800.00, 8, 1, N'Шкода',
     'EE501', '2025-01-15', 'МСК', 'КЗН', '2025-01-10 07:30', '2025-01-10 08:30', '2025-01-10 09:30', 1, 'EE');

-- 2. Проверяем результат
SELECT 'Проверка 1 - новый поезд с маршрутом:' as Test;
SELECT * FROM TRAIN WHERE TrainNumber = '005H';
SELECT * FROM TRAIN_ROUTE WHERE RouteNumber = 'EE501';
GO

-- 3. Добавляем второй маршрут для того же поезда
INSERT INTO view_TrainWithRoute
    (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, TrainStatus, Manufacturer,
     RouteNumber, RouteDate, DepartureStation, ArrivalStation, BoardingTime, DepartureTime, ArrivalTime, RouteStatus, RailwayCompany)
VALUES
    ('005H', 'ЧС7', 120, 1800.00, 8, 1, N'Шкода',
     'EE502', '2025-01-16', 'КЗН', 'МСК', '2025-01-10 07:30', '2025-01-10 08:30', '2025-01-10 09:30', 1, 'EE');

-- 4. Проверяем результат
SELECT 'Проверка 2 - второй маршрут для того же поезда:' as Test;
SELECT * FROM TRAIN WHERE TrainNumber = '005H'; -- Должна быть 1 запись
SELECT * FROM TRAIN_ROUTE WHERE RouteNumber IN ('EE501', 'EE502'); -- Должно быть 2 записи
GO

PRINT '=== Тест завершен ===';

-- Вставка данных (INSERT - соответствует заданию)
INSERT INTO TRAIN
    (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer)
VALUES
    ('001А', 'Ласточка', 180, 2000.00, 5, 1, N'Тверской вагоностроительный завод'),
    ('002С', 'Сапсан', 200, 2100.00, 4, 1, N'Метровагонмаш'),
    ('100В', 'Стриж', 160, 1800.00, 7, 1, N'Уралвагонзавод'),
    ('200D', 'Аллегро', 300, 3000.00, 6, 1, N'Трансмашхолдинг');
GO

INSERT INTO TRAIN (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer)
SELECT 
    'C-' + TrainNumber AS TrainNumber,
    Model,
    CAST(PassengerCapacity * 0.9 AS SMALLINT) AS PassengerCapacity,
    LoadCapacity,
    TrainAge + 1, 
    1 AS Status, 
    Manufacturer
FROM TRAIN 
WHERE TrainID IN (1, 2)
  AND Status = 1;
GO

INSERT INTO TRAIN_ROUTE
    (RouteNumber, RouteDate, DepartureStation, ArrivalStation, BoardingTime, DepartureTime, ArrivalTime, Status, TrainID, RailwayCompany)
VALUES
    ('SU101', '2025-01-10', 'МСК', 'СПБ', '2025-01-10 07:30', '2025-01-10 08:00', '2025-01-10 09:30', 1, 1, 'RZ'),
    ('SU102', '2025-01-08', 'МСК', 'СПБ', '2025-01-08 09:00', '2025-01-08 09:30', '2025-01-08 11:00', 1, 2, 'RZ'),
    ('UT202', '2025-01-09', 'СПБ', 'ЕКБ', '2025-01-09 12:00', '2025-01-09 12:30', '2025-01-09 14:00', 1, 3, 'UT'),
    ('DP305', '2025-01-09', 'ЕКБ', 'КЗН', '2025-01-09 14:00', '2025-01-09 14:40', '2025-01-09 18:30', 1, 4, 'DP');
GO

-- ВКЛЮЧАЕМ триггер обратно
ENABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

SELECT *
FROM view_TrainWithRoute;
GO

SELECT * 
FROM TRAIN_ROUTE;
GO

-- Триггер: удаление поездов из TRAIN
IF OBJECT_ID(N'trigger_Delete_Train') IS NOT NULL
    DROP TRIGGER trigger_Delete_Train;
GO

CREATE TRIGGER trigger_Delete_Train
ON TRAIN
INSTEAD OF DELETE
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM deleted d
        JOIN TRAIN_ROUTE R
          ON R.TrainID = d.TrainID
    )
    BEGIN
        RAISERROR(N'Нельзя удалить поезд, для которого существуют маршруты.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
    
    DELETE T
    FROM TRAIN AS T
    JOIN deleted AS d
      ON T.TrainID = d.TrainID;
END;
GO

-- Добавляем поезд без триггера
DISABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

INSERT INTO TRAIN (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer)
VALUES ('003F', 'Ласточка-2', 98, 1200.00, 3, 1, N'Иркутский вагоностроительный завод');
GO

ENABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

DELETE FROM TRAIN
WHERE TrainNumber = '003F';
GO

-- Триггер: обновление статусов поездов из TRAIN (по факту обеспечиваем, чтоб соответсвовал поезд, обеспечиваем бизнес-логику)
IF OBJECT_ID(N'trigger_Update_Train') IS NOT NULL
    DROP TRIGGER trigger_Update_Train;
GO

CREATE TRIGGER trigger_Update_Train
ON TRAIN
INSTEAD OF UPDATE
AS
BEGIN
    IF UPDATE(TrainID)
    BEGIN
        RAISERROR(N'Нельзя изменять TrainID таким образом.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
    
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN deleted AS d ON i.TrainID = d.TrainID
        WHERE i.Status <> d.Status AND i.Status = 2 AND EXISTS (
            SELECT 1
            FROM TRAIN_ROUTE R
            WHERE R.TrainID = i.TrainID
        )
    )
    BEGIN
        RAISERROR(N'Нельзя списывать поезд, для которого существуют маршруты.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
    
    UPDATE T
    SET T.TrainNumber       = i.TrainNumber,
        T.Model             = i.Model,
        T.PassengerCapacity = i.PassengerCapacity,
        T.LoadCapacity      = i.LoadCapacity,
        T.TrainAge          = i.TrainAge,
        T.Status            = i.Status,
        T.Manufacturer      = i.Manufacturer
    FROM TRAIN AS T
    JOIN inserted AS i ON T.TrainID = i.TrainID;
END;
GO

-- Тест обновления
PRINT 'Попытка обновить статус поезда с маршрутами (должна вызвать ошибку):';
UPDATE TRAIN
SET Status = 2
WHERE TrainID = 1;
GO

-- Добавляем новый поезд для теста
DISABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

PRINT 'Добавляем новый поезд без маршрутов:';
INSERT INTO TRAIN (TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer)
VALUES ('004G', 'Сапсан-2', 220, 2100.00, 4, 1, N'Тверской вагоностроительный завод');
GO

ENABLE TRIGGER trigger_PreventInsert_ToTrain ON TRAIN;
GO

-- некорректное обновление
PRINT 'Некорректное обновление статуса поезда без маршрутов:';
UPDATE TRAIN
SET Status = 2
WHERE TrainNumber = '004G';
GO

SELECT * FROM TRAIN;
GO

-- Таблица PASSENGER
INSERT INTO PASSENGER
    (DocumentNumber, FirstName, LastName, DateOfBirth, Gender, Citizenship)
VALUES
    ('4010 123456', N'Ivan',   N'Ivanov',   '2000-05-12', 1, 'RUS'),
    ('4010 654321', N'Anna',   N'Petrova',  '1995-09-03', 2, 'RUS'),
    ('45 11 789012', N'Aleksei', N'Petrov',  '1992-03-21', 1, 'RUS'),
    ('AB987654321', N'John',   N'Smith',    '1988-12-02', 1, 'USA'),
    ('C987654321',  N'Emma',   N'Johnson',  '1999-07-15', 2, 'GBR');
GO

UPDATE PASSENGER
SET Citizenship = 'GBR'
WHERE DocumentNumber = 'AB987654321';
GO

SELECT * FROM PASSENGER;

-- Таблица TRAIN_CREW
INSERT INTO TRAIN_CREW
    (LicenseNumber, FirstName, LastName, Gender, Position, ServiceHours, LicenseExpiryDate)
VALUES
    ('RU-MAS-111111',  N'Aleksei', N'Petrov',      1, 1, 5230.50, '2028-03-15'),
    ('RU-MAS-222222',  N'Sergei',  N'Ilin',        1, 1, 4120.75, '2027-10-01'),
    ('RU-MAS-333333',  N'Ivan',    N'Menshikov',   1, 1, 3890.20, '2029-05-30'), 
    ('RU-MAS-444444',  N'Maria',   N'Kuznetsova',  2, 1, 4500.00, '2029-11-20'), 
    ('RU-ASM-555555',  N'Dmitrii', N'Sokolov',     1, 2, 2750.00, '2027-04-10'), 
    ('RU-PRO-666666',  N'Olga',    N'Sidorova',    2, 3,  980.25, '2026-06-30'), 
    ('RU-SUP-777777',  N'Elena',   N'Morozova',    2, 4, 1540.00, '2029-01-20'), 
    ('RU-ASM-888888',  N'Maksim',  N'Voronov',     1, 2, 3100.50, '2028-09-05'); 
GO

SELECT * FROM TRAIN_CREW;

-- Таблица REGIONAL_RZD_BRANCH (бывшая TICKET)
INSERT INTO REGIONAL_RZD_BRANCH
    (BranchNumber, BranchBudget, RegistrationDate, BranchAddress, BranchCategory, 
     CargoWeight, HandLuggageWeight, RouteID, PassengerID)
VALUES
    ('SU101-000001', 8000, '2025-01-04', '10А', 1, 18.00, 7.00, 1, 1),
    ('SU102-000001', 9000, '2025-01-06', '13А', 2, 20.00, 10.00, 2, 2),
    ('SU102-000002', 9100, '2025-01-06', '14Б', 1, 18.00, 7.00, 2, 3),
    ('SU102-000003', 9100, '2025-01-07', '14В', 1, NULL, 5.00, 2, 3),
    ('UT202-000001', 8500, '2025-01-05', '12А', 2, NULL, 8.00, 3, 4),
    ('UT202-000002', 8600, '2025-01-05', '12Б', 2, 15.00, 6.00, 3, 4),
    ('DP305-000001', 12000, '2025-01-08', '2В', 3, 25.00, 15.00, 4, 5);
GO

SELECT * FROM REGIONAL_RZD_BRANCH;

--запрет удаления маршрутов, которые есть в представлении. логика в том, что у нас в начале из расписания условно убрать надо, ибо нехорошо, если пассажиры придут по расписанию на станцию, которую снесли)))
IF OBJECT_ID(N'trigger_Delete_TrainRoute') IS NOT NULL
    DROP TRIGGER trigger_Delete_TrainRoute;
GO

CREATE TRIGGER trigger_Delete_TrainRoute
ON TRAIN_ROUTE
INSTEAD OF DELETE
AS
BEGIN
    -- есть ли они в представлении
    IF EXISTS (
        SELECT 1
        FROM deleted d
        JOIN TRAIN T ON T.TrainID = d.TrainID
        WHERE EXISTS (
            SELECT 1
            FROM view_TrainWithRoute v
            WHERE v.RouteID = d.RouteID
        )
    )
    BEGIN
        RAISERROR(N'Нельзя удалить маршрут, который присутствует в представлении view_TrainWithRoute.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
    
    -- Если маршрутов нет в представлении - удаляем их
    DELETE TR
    FROM TRAIN_ROUTE AS TR
    JOIN deleted AS d
      ON TR.RouteID = d.RouteID;
END;
GO

-- Таблица ROUTE_CREW 
INSERT INTO ROUTE_CREW (RouteID, CrewID)
VALUES
    (1, 1),
    (1, 5),
    (2, 2), 
    (2, 6),
    (3, 3),  
    (3, 7), 
    (4, 4),
    (4, 8);
GO

SELECT * FROM ROUTE_CREW;

-- ==================== РАЗДЕЛ SELECT-ЗАПРОСОВ (уже скучно далее совсем) ====================
-- Все запросы соответствуют заданиям из требования

-- 1. DISTINCT: вывод производителей без повторений
SELECT DISTINCT Manufacturer FROM TRAIN;
GO

-- 2. ORDER BY: сортировки по часам службы от большего к меньшему с помощью DESC
SELECT
    FirstName + ' ' + LastName AS FullName,
    Position,
    ServiceHours
FROM TRAIN_CREW
ORDER BY ServiceHours DESC;
GO

-- 3. ORDER BY: сортировка по дате рождения от большего к меньшему с помощью ASC
SELECT
    FirstName + ' ' + LastName AS FullName,
    DateOfBirth,
    Citizenship
FROM PASSENGER
ORDER BY DateOfBirth ASC;
GO

-- 4. INNER JOIN: маршруты и задействованные в них поезда
SELECT
    R.RouteNumber,
    R.RouteDate,
    R.DepartureStation,
    R.ArrivalStation,
    T.TrainNumber,
    T.Model
FROM TRAIN_ROUTE AS R
    INNER JOIN TRAIN AS T
        ON R.TrainID = T.TrainID;
GO

-- 5. LEFT JOIN: все пассажиры и их отделения РЖД
SELECT
    P.FirstName + ' ' + P.LastName AS PassengerName,
    P.DocumentNumber,
    RB.BranchNumber,
    RB.BranchAddress,
    RB.RouteID
FROM PASSENGER AS P
    LEFT JOIN REGIONAL_RZD_BRANCH AS RB
        ON P.PassengerID = RB.PassengerID;
GO

-- 6. RIGHT JOIN: все отделения РЖД и соответствующие им пассажиры
SELECT
    RB.BranchNumber,
    RB.BranchAddress,
    RB.RouteID,
    P.FirstName + ' ' + P.LastName AS PassengerName,
    P.DocumentNumber
FROM PASSENGER AS P
    RIGHT JOIN REGIONAL_RZD_BRANCH AS RB
        ON P.PassengerID = RB.PassengerID;
GO

-- 7. FULL OUTER JOIN: все маршруты и все отделения РЖД
SELECT
    R.RouteNumber,
    R.RouteDate,
    R.DepartureStation,
    R.ArrivalStation,
    RB.BranchNumber,
    RB.BranchAddress,
    RB.PassengerID
FROM TRAIN_ROUTE AS R
    FULL OUTER JOIN REGIONAL_RZD_BRANCH AS RB
        ON R.RouteID = RB.RouteID;
GO

-- 8. LIKE: поиск маршрутов железнодорожных компаний, код которых начинается на 'R'
SELECT
    RouteNumber,
    RouteDate,
    DepartureStation,
    ArrivalStation,
    RailwayCompany
FROM TRAIN_ROUTE
WHERE RailwayCompany LIKE 'R%';
GO

-- 9. BETWEEN: пассажиры, родившиеся в заданном диапазоне дат
SELECT
    FirstName + ' ' + LastName AS PassengerName,
    DateOfBirth,
    Citizenship
FROM PASSENGER
WHERE DateOfBirth BETWEEN '1985-01-01' AND '1994-12-31';
GO

-- 10. IN: члены экипажа с определёнными должностями
SELECT
    FirstName + ' ' + LastName AS CrewName,
    Position,
    ServiceHours,
    Gender
FROM TRAIN_CREW
WHERE Position IN (1, 2);
GO

-- 11. EXISTS: члены экипажа, которые уже были назначены хотя бы на один маршрут, с вложенным кстати
SELECT
    C.FirstName + ' ' + C.LastName AS CrewName,
    C.Position,
    C.ServiceHours,
    C.LicenseExpiryDate
FROM TRAIN_CREW AS C
WHERE EXISTS (
    SELECT 1
    FROM ROUTE_CREW AS RC
    WHERE RC.CrewID = C.CrewID
);
GO

-- 12. NULL: отделения РЖД без зарегистрированного груза
SELECT
    BranchNumber,
    BranchAddress,
    RouteID,
    PassengerID,
    CargoWeight,
    HandLuggageWeight
FROM REGIONAL_RZD_BRANCH
WHERE CargoWeight IS NULL;
GO

-- 13. GROUP BY + COUNT: Количество выполненных маршрутов для каждого поезда
SELECT
    T.TrainNumber,
    T.Model,
    R.RailwayCompany,
    COUNT(R.RouteID) AS RouteCount
FROM TRAIN AS T
    JOIN TRAIN_ROUTE AS R
        ON R.TrainID = T.TrainID
GROUP BY
    T.TrainNumber,
    T.Model,
    R.RailwayCompany;
GO

-- 14. HAVING + COUNT: Железнодорожные компании, у которых выполнялось более одного маршрута
SELECT
    R.RailwayCompany,
    COUNT(R.RouteID) AS RoutesPerCompany
FROM TRAIN_ROUTE AS R
GROUP BY
    R.RailwayCompany
HAVING
    COUNT(R.RouteID) > 1;
GO

-- 15. SUM, MIN, MAX, AVG: агрегатные функции по бюджетам отделений
SELECT
    R.RouteNumber,
    SUM(RB.BranchBudget) AS SumBranchBudgets,    
    MIN(RB.BranchBudget) AS MinBranchBudget, 
    MAX(RB.BranchBudget) AS MaxBranchBudget,
    AVG(RB.BranchBudget) AS AvgBranchBudget 
FROM TRAIN_ROUTE AS R
    JOIN REGIONAL_RZD_BRANCH AS RB 
        ON R.RouteID = RB.RouteID
GROUP BY
    R.RouteNumber;
GO

-- 16. COUNT по пассажирам: Количество отделений РЖД у каждого пассажира
SELECT
    P.FirstName + ' ' + P.LastName AS PassengerName,
    P.DocumentNumber,
    COUNT(RB.BranchID) AS BranchCount
FROM PASSENGER AS P
    LEFT JOIN REGIONAL_RZD_BRANCH AS RB 
        ON P.PassengerID = RB.PassengerID
GROUP BY
    P.FirstName,
    P.LastName,
    P.DocumentNumber;
GO

-- 17. UNION: все станции отправления и прибытия со всех маршрутов без повторов
SELECT
    R.DepartureStation AS StationCode,
    'DEPARTURE'        AS StationRole
FROM TRAIN_ROUTE AS R
UNION
SELECT
    R.ArrivalStation   AS StationCode,
    'ARRIVAL'          AS StationRole
FROM TRAIN_ROUTE AS R;
GO

-- 18. UNION ALL: все станции отправления и прибытия со всех маршрутов с повторами
SELECT
    R.DepartureStation AS StationCode,
    'DEPARTURE'        AS StationRole
FROM TRAIN_ROUTE AS R
UNION ALL
SELECT
    R.ArrivalStation   AS StationCode,
    'ARRIVAL'          AS StationRole
FROM TRAIN_ROUTE AS R;
GO

-- 19. EXCEPT: имена членов экипажа, которых НЕТ среди пассажиров
SELECT
    C.FirstName + N' ' + C.LastName AS Name
FROM TRAIN_CREW AS C
EXCEPT
SELECT
    P.FirstName + N' ' + P.LastName AS Name
FROM PASSENGER AS P;
GO

-- 20. INTERSECT: имена, которые одновременно встречаются и у пассажиров, и у членов экипажа
SELECT
    C.FirstName + N' ' + C.LastName AS Name
FROM TRAIN_CREW AS C
INTERSECT
SELECT
    P.FirstName + N' ' + P.LastName AS Name
FROM PASSENGER AS P;
GO

-- Триггер: пассажиры, у которых после удаления отделений РЖД их не осталось, удаляются из PASSENGER
IF OBJECT_ID(N'trigger_Delete_PassengerWithoutBranch') IS NOT NULL
    DROP TRIGGER trigger_Delete_PassengerWithoutBranch;
GO

CREATE TRIGGER trigger_Delete_PassengerWithoutBranch
ON REGIONAL_RZD_BRANCH
AFTER DELETE
AS
BEGIN
    WITH AffectedPassengers AS (
        SELECT DISTINCT PassengerID
        FROM deleted
        WHERE PassengerID IS NOT NULL
    )
    DELETE P
    FROM PASSENGER AS P
        JOIN AffectedPassengers AS AP
            ON P.PassengerID = AP.PassengerID
    WHERE NOT EXISTS (
        SELECT 1
        FROM REGIONAL_RZD_BRANCH AS RB
        WHERE RB.PassengerID = P.PassengerID
    );
END;
GO

-- Тест триггера (удаление отделения РЖД)
DELETE FROM REGIONAL_RZD_BRANCH
WHERE BranchNumber = 'SU101-000001';
GO

-- Проверка удаления пассажира
SELECT
    P.PassengerID,
    P.FirstName,
    P.LastName,
    P.DocumentNumber
FROM PASSENGER AS P
WHERE P.DocumentNumber = '4010 123456';

-- Проверка удаленного отделения
SELECT
    RB.BranchID,
    RB.BranchNumber,
    RB.PassengerID
FROM REGIONAL_RZD_BRANCH AS RB
WHERE RB.BranchNumber = 'SU101-000001';
GO

-- Хранимая процедура-гетер всех отделений РЖД, связанных с конкретным пассажиром
IF OBJECT_ID(N'GetPassengerBranches') IS NOT NULL
    DROP PROCEDURE GetPassengerBranches;
GO

CREATE PROCEDURE GetPassengerBranches
    @PassengerID INT
AS
BEGIN
    SELECT
        P.PassengerID,
        P.FirstName + N' ' + P.LastName AS PassengerFullName,
        P.DocumentNumber,
        RB.BranchID,
        RB.BranchNumber,
        RB.BranchBudget,
        RB.RegistrationDate,
        RB.BranchAddress,
        RB.BranchCategory,
        RB.CargoWeight,
        RB.HandLuggageWeight,
        R.RouteID,
        R.RouteNumber,
        R.RouteDate,
        R.DepartureStation,
        R.ArrivalStation,
        R.BoardingTime,
        R.DepartureTime,
        R.ArrivalTime,
        R.RailwayCompany
    FROM REGIONAL_RZD_BRANCH AS RB
        INNER JOIN PASSENGER AS P
            ON RB.PassengerID = P.PassengerID
        INNER JOIN TRAIN_ROUTE AS R
            ON RB.RouteID = R.RouteID
    WHERE RB.PassengerID = @PassengerID
    ORDER BY
        R.RouteDate,
        R.RouteNumber,
        RB.BranchNumber;
END;
GO

EXEC GetPassengerBranches @PassengerID = 3;
GO

-- Скалярная функция: количество членов экипажа (работников) для указанного маршрута
IF OBJECT_ID(N'function_GetCrewCountForRoute') IS NOT NULL
    DROP FUNCTION function_GetCrewCountForRoute;
GO

CREATE FUNCTION function_GetCrewCountForRoute
(
    @RouteID INT
)
RETURNS INT
AS
BEGIN
    DECLARE @CrewCount INT;
    SELECT @CrewCount = COUNT(*)
    FROM ROUTE_CREW RC
    WHERE RC.RouteID = @RouteID;
    RETURN @CrewCount;
END;
GO

SELECT dbo.function_GetCrewCountForRoute(1) AS CrewCountForRoute;
GO

-- Табличная функция: все отделения РЖД, связанные с указанным маршрутом (уже чуток посложнее)
IF OBJECT_ID(N'function_GetBranchesByRoute') IS NOT NULL
    DROP FUNCTION function_GetBranchesByRoute;
GO

CREATE FUNCTION function_GetBranchesByRoute
(
    @RouteID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        RB.BranchID,
        RB.BranchNumber,
        RB.BranchBudget,
        RB.RegistrationDate,
        RB.BranchAddress,
        RB.BranchCategory,
        RB.CargoWeight,
        RB.HandLuggageWeight,
        P.PassengerID,
        P.FirstName + N' ' + P.LastName AS PassengerFullName,
        P.DocumentNumber,
        R.RouteNumber,
        R.RouteDate,
        R.DepartureStation,
        R.ArrivalStation,
        R.RailwayCompany
    FROM REGIONAL_RZD_BRANCH AS RB
        INNER JOIN PASSENGER AS P
            ON RB.PassengerID = P.PassengerID
        INNER JOIN TRAIN_ROUTE AS R
            ON RB.RouteID = R.RouteID
    WHERE RB.RouteID = @RouteID
);
GO

SELECT *
FROM dbo.function_GetBranchesByRoute(3);
GO

-- Таблица для логирования вставок отделений РЖД
IF OBJECT_ID(N'BranchLog') IS NOT NULL
    DROP TABLE BranchLog;
GO

CREATE TABLE BranchLog
(
    LogID       INT IDENTITY(1,1) PRIMARY KEY,
    BranchID    INT,               
    PassengerID INT,               
    RouteID     INT,               
    Action      NVARCHAR(50),      
    LogDate     DATETIME DEFAULT GETDATE()
);
GO

-- Триггер на вставку отделений РЖД: проверка корректности и логирование вставки
IF OBJECT_ID(N'trigger_Insert_Branch') IS NOT NULL
    DROP TRIGGER trigger_Insert_Branch;
GO

CREATE TRIGGER trigger_Insert_Branch
ON REGIONAL_RZD_BRANCH
AFTER INSERT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN TRAIN_ROUTE R
            ON i.RouteID = R.RouteID
        WHERE i.RegistrationDate > R.RouteDate
    )
    BEGIN
        RAISERROR (N'Дата регистрации отделения не может быть позднее даты маршрута.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;
    
    INSERT INTO BranchLog (BranchID, PassengerID, RouteID, Action)
    SELECT i.BranchID, i.PassengerID, i.RouteID, N'INSERT'
    FROM inserted AS i;
END;
GO

-- Тест корректной вставки
INSERT INTO REGIONAL_RZD_BRANCH
    (BranchNumber, BranchBudget, RegistrationDate, BranchAddress, BranchCategory,
     CargoWeight, HandLuggageWeight, RouteID, PassengerID)
VALUES
    ('SU102-000010', 9500, '2025-01-05', '16А', 1, 20.00, 7.00, 2, 2);
GO

SELECT *
FROM BranchLog;
GO
