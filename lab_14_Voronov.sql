-- Создать в базах данных пункта 1 задания 13 таблицы, содержащие вертикально фрагментированные данные.

USE [first]
GO

DROP TABLE IF EXISTS TRAIN;
GO
--тут пусть всякие детерминированные характеристики будут, 1 распил
CREATE TABLE TRAIN(
    TrainID INT PRIMARY KEY NOT NULL,
    TrainNumber VARCHAR(8) NOT NULL CHECK (LEN(TrainNumber) > 1),
    Model NVARCHAR(10) NOT NULL CHECK (LEN(Model) > 1)
)
GO

USE [second]
GO

DROP TABLE IF EXISTS TRAIN;
GO
--а тут по факту всякие там тех характеристики, 2 распил
CREATE TABLE TRAIN (
    TrainID INT PRIMARY KEY NOT NULL,
    PassengerCapacity SMALLINT NOT NULL CHECK (PassengerCapacity > 0),
    LoadCapacity NUMERIC(6,2) NOT NULL CHECK (LoadCapacity > 0),
    Status TINYINT NOT NULL DEFAULT (1) CHECK (Status IN (1, 2))
);
GO

-- Создать необходимые элементы базы данных (представления, триггеры), обеспечивающие работу с данными вертикально фрагментированных таблиц (выборку, вставку, изменение, удаление).

DROP VIEW IF EXISTS TrainSectionView
GO

CREATE VIEW TrainSectionView AS
    SELECT first.TrainID, first.TrainNumber, first.Model, second.PassengerCapacity, second.LoadCapacity, second.Status
    FROM first.dbo.TRAIN first, second.dbo.TRAIN second
    WHERE first.TrainID = second.TrainID
GO

DROP TRIGGER IF EXISTS TrainViewOnInsert
DROP TRIGGER IF EXISTS TrainViewOnUpdate
DROP TRIGGER IF EXISTS TrainViewOnDelete
GO
--вставка в 2 таблицы для гармонии
CREATE TRIGGER TrainViewOnInsert ON TrainSectionView
INSTEAD OF INSERT
AS
    INSERT INTO first.dbo.TRAIN(TrainID, TrainNumber, Model)
        SELECT inserted.TrainID, inserted.TrainNumber, inserted.Model
        FROM inserted
    INSERT INTO second.dbo.TRAIN(TrainID, PassengerCapacity, LoadCapacity, Status)
        SELECT inserted.TrainID, inserted.PassengerCapacity, inserted.LoadCapacity, inserted.Status
        FROM inserted
GO

INSERT INTO TrainSectionView(TrainID, TrainNumber, Model, PassengerCapacity, LoadCapacity, Status) VALUES
(1, '001A', 'Ласточка', 180, 2000.00, 1),
(2, '002C', 'Сапсан', 200, 2100.00, 1),
(10, '100B', 'Стриж', 160, 1800.00, 1)
GO

SELECT * from TrainSectionView

-- INSERT INTO TrainSectionView(TrainNumber, Model, PassengerCapacity, LoadCapacity, Status) VALUES
-- ('003F', 'Ла', 'EN', 0, 0)

-- INSERT INTO TrainSectionView(TrainNumber, Model, PassengerCapacity, LoadCapacity, Status) VALUES
-- ('004G',' Экспресс',150,1700.00, 1)

-- SELECT * from TrainSectionView
-- GO

SELECT * FROM first.dbo.TRAIN
SELECT * FROM second.dbo.TRAIN

GO
--обновление соответствующих столбцов, кроме разве что айди
CREATE TRIGGER TrainViewOnUpdate ON TrainSectionView
INSTEAD OF UPDATE
AS
    IF UPDATE(TrainID)
            RAISERROR('[UPDATE ERROR]: YOU CANNOT TO CHANGE TrainID', 16, 1)
    ELSE
        BEGIN
            UPDATE first.dbo.TRAIN
                SET TrainNumber = inserted.TrainNumber, Model = inserted.Model
                    FROM inserted, first.dbo.TRAIN AS first
                    WHERE first.TrainID = inserted.TrainID
            UPDATE second.dbo.TRAIN
                SET PassengerCapacity = inserted.PassengerCapacity, LoadCapacity = inserted.LoadCapacity, Status = inserted.Status
                    FROM inserted, second.dbo.TRAIN AS second
                    WHERE second.TrainID = inserted.TrainID
        END
GO

UPDATE TrainSectionView SET PassengerCapacity = 220 WHERE TrainID = 2;

SELECT * FROM first.dbo.TRAIN
SELECT * FROM second.dbo.TRAIN
GO
--ну тут всё аналогично, просто то же в 2 поддерживаем
CREATE TRIGGER TrainViewOnDelete ON TrainSectionView
INSTEAD OF DELETE
AS
    DELETE first FROM first.dbo.TRAIN AS first
        INNER JOIN deleted AS del ON
        first.TrainID = del.TrainID
    DELETE second FROM second.dbo.TRAIN AS second
        INNER JOIN deleted AS del ON
        second.TrainID = del.TrainID
GO

-- UPDATE TrainSectionView SET PassengerCapacity = 250, TrainID = 3 WHERE Model = 'Стриж'

SELECT * FROM first.dbo.TRAIN
SELECT * FROM second.dbo.TRAIN
GO 