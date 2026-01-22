USE [first]
GO

DROP TABLE IF EXISTS REGIONAL_RZD_BRANCH
GO

CREATE TABLE REGIONAL_RZD_BRANCH(
    BranchID INT PRIMARY KEY NOT NULL,
    BranchNumber VARCHAR(13) NOT NULL CHECK (LEN(BranchNumber) > 0),
    BranchBudget MONEY NOT NULL CHECK (BranchBudget > 0),
    RegistrationDate DATE NOT NULL,
    BranchCategory TINYINT NOT NULL CHECK (BranchCategory IN (1, 2, 3))
)
GO

USE [second]
GO
DROP TABLE IF EXISTS TRAIN_ROUTE
CREATE TABLE TRAIN_ROUTE(
    RouteID INT PRIMARY KEY NOT NULL,
    RouteNumber VARCHAR(5) NOT NULL CHECK (LEN(RouteNumber) > 0),
    RouteDate Date NOT NULL,
    DepartureStation CHAR(3) NOT NULL CHECK (LEN(DepartureStation) = 3),
    ArrivalStation CHAR(3) NOT NULL CHECK (LEN(ArrivalStation) = 3),
    BranchID INT NOT NULL,
    Status TINYINT NOT NULL DEFAULT 1 CHECK (Status IN (1, 2, 3, 4, 5))
);
GO

DROP VIEW IF EXISTS BranchRouteView
GO

CREATE VIEW BranchRouteView AS
    SELECT first.BranchID, first.BranchNumber, first.BranchBudget, second.RouteID, second.RouteNumber, second.RouteDate, second.DepartureStation, second.ArrivalStation
    FROM first.dbo.REGIONAL_RZD_BRANCH first, second.dbo.TRAIN_ROUTE second
    WHERE first.BranchID = second.BranchID
GO

USE [first]
GO

DROP TRIGGER IF EXISTS BranchOnUpdate
DROP TRIGGER IF EXISTS BranchOnDelete
GO

CREATE TRIGGER BranchOnUpdate ON REGIONAL_RZD_BRANCH
FOR UPDATE
AS
    IF UPDATE(BranchID)
        BEGIN
            RAISERROR('Cannot to update BranchID', 16, 1)
            ROLLBACK
        END
GO

CREATE TRIGGER BranchOnDelete ON REGIONAL_RZD_BRANCH
FOR DELETE
AS
    DELETE p FROM second.dbo.TRAIN_ROUTE AS p
        JOIN deleted AS d ON
        p.BranchID = d.BranchID
GO

USE [second]

DROP TRIGGER IF EXISTS RouteOnInsert
DROP TRIGGER IF EXISTS RouteOnUpdate
GO

CREATE TRIGGER RouteOnInsert ON TRAIN_ROUTE
FOR INSERT
AS
    IF EXISTS (SELECT BranchID FROM inserted WHERE BranchID NOT IN (SELECT BranchID FROM first.dbo.REGIONAL_RZD_BRANCH))
    --если нет, то мы ошибку посылаем
                BEGIN
                    RAISERROR('Branch does not exist', 16, 1)
                    ROLLBACK
                END
    ELSE
        PRINT('Branch insertion accepted')
GO

CREATE TRIGGER RouteOnUpdate ON TRAIN_ROUTE
FOR UPDATE
AS
    IF UPDATE(RouteID)
        BEGIN
            RAISERROR('Cannot to update RouteID', 16, 1)
            ROLLBACK
        END
    
    -- проверяем, есть ли BranchID, которых нет в таблице REGIONAL_RZD_BRANCH, иначе посыл ошибки
    IF UPDATE(BranchID) AND EXISTS (
            SELECT 1
            FROM inserted i
            WHERE i.BranchID NOT IN (SELECT BranchID FROM first.dbo.REGIONAL_RZD_BRANCH)
            )
        BEGIN
            RAISERROR('Branch does not exists or cannot to update BranchID', 16, 1)
            ROLLBACK
        END
GO

INSERT INTO first.dbo.REGIONAL_RZD_BRANCH(BranchID, BranchNumber, BranchBudget, RegistrationDate, BranchCategory) VALUES
(1, 'SU101-000001', 8000, '2025-01-04', 1),
(2, 'SU102-000001', 9000, '2025-01-06', 2),
(3, 'UT202-000001', 8500, '2025-01-05', 2),
(4, 'DP305-000001', 12000, '2025-01-08', 3)
GO

INSERT INTO TRAIN_ROUTE(RouteID, RouteNumber, RouteDate, DepartureStation, ArrivalStation, BranchID) VALUES
(1, 'SU101', '2025-01-10', 'МСК', 'СПБ', 1),
(2, 'SU102', '2025-01-08', 'МСК', 'СПБ', 2),
(3, 'UT202', '2025-01-09', 'СПБ', 'ЕКБ', 3),
(4, 'DP305', '2025-01-09', 'ЕКБ', 'КЗН', 4),
(5, 'EE501', '2025-01-15', 'МСК', 'КЗН', 2)
GO

SELECT * FROM BranchRouteView ORDER BY RouteDate
GO

-- Тест 1: Обновление бюджета филиала
UPDATE first.dbo.REGIONAL_RZD_BRANCH SET BranchBudget = 9500 WHERE BranchID = 2;

-- Тест 2: Обновление BranchID на существующий
UPDATE TRAIN_ROUTE SET BranchID = 1 WHERE RouteID = 5;

SELECT * FROM BranchRouteView ORDER BY RouteDate
GO

-- Тест 3: Удаление филиала (удаляет связанные маршруты)
DELETE FROM first.dbo.REGIONAL_RZD_BRANCH WHERE BranchID = 2

SELECT * FROM BranchRouteView ORDER BY RouteDate
GO 