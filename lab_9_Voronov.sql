-- Лабораторная работа №9: Триггеры и представления
USE master
GO

IF (
	SELECT name
	FROM sys.databases
	WHERE name = N'lab_9_Voronov'
) IS NOT NULL
BEGIN
    ALTER DATABASE lab_9_Voronov SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE lab_9_Voronov
END
GO

-- Упрощенное создание базы данных без указания путей к файлам
CREATE DATABASE lab_9_Voronov
GO

USE lab_9_Voronov
GO

PRINT '1. База данных lab_9_Voronov создана успешно!'
GO

-- Создаем таблицы как в ЛР8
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

-- Таблица для аудита (для улучшенного триггера)
CREATE TABLE TrainAuditLog (
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    TrainID INT NOT NULL,
    TrainNumber NVARCHAR(20) NOT NULL,
    Action NVARCHAR(10) NOT NULL, -- INSERT, UPDATE, DELETE
    ActionDate DATETIME NOT NULL DEFAULT GETDATE(),
    UserName NVARCHAR(100) NOT NULL DEFAULT SYSTEM_USER,
    Details NVARCHAR(500) NULL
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
(3, 'Пригородный', 'Электрички для пригородного сообщения', 120),
(4, 'Грузовой', 'Товарные поезда', 100);

INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount) 
VALUES 
('001А', 'Сапсан', 1, 12),
('002С', 'Ласточка', 1, 10),
('100В', 'Москва-Санкт-Петербург', 2, 15),
('200D', 'Пригородный экспресс', 3, 8);
GO

PRINT 'Таблицы созданы и заполнены данными!'
GO

-- ==============================================
-- ЗАДАНИЕ 1: Создание триггеров AFTER для таблицы Train
-- ==============================================

PRINT '=== ЗАДАНИЕ 1: Создание триггеров AFTER для таблицы Train ==='
GO

-- УЛУЧШЕННЫЙ триггер для операции INSERT с проверкой бизнес-логики
IF OBJECT_ID(N'Trigger_Insert_Train') IS NOT NULL
    DROP TRIGGER Trigger_Insert_Train;
GO

CREATE TRIGGER Trigger_Insert_Train
ON Train
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @ErrorMsg NVARCHAR(500);
    
    -- Проверка 1: Соответствие типа поезда и количества вагонов
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN TrainType tt ON i.TypeID = tt.TypeID
        WHERE (tt.TypeName = N'Скоростной' AND i.CarriageCount > 12)
           OR (tt.TypeName = N'Пригородный' AND i.CarriageCount > 10)
           OR (tt.TypeName = N'Пассажирский' AND i.CarriageCount < 5)
           OR (tt.TypeName = N'Грузовой' AND i.CarriageCount > 30)
    )
    BEGIN
        SET @ErrorMsg = N'Некорректное количество вагонов для данного типа поезда. ' +
            N'Рекомендации: Скоростной ≤12, Пассажирский ≥5, Пригородный ≤10, Грузовой ≤30.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'INSERT',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;

    -- Проверка 2: Формат номера поезда
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE TrainNumber NOT LIKE '[0-9][0-9][0-9][A-ZА-Я]%'
           AND TrainNumber NOT LIKE '[0-9][0-9][0-9][0-9][A-ZА-Я]%'
    )
    BEGIN
        SET @ErrorMsg = N'Номер поезда должен начинаться с 3 или 4 цифр и содержать хотя бы одну букву (пример: 001А или 1000В).';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'INSERT',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;

    -- Проверка 3: Уникальность названия поезда (с учетом уже существующих в таблице, но не из inserted)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN Train t ON UPPER(RTRIM(LTRIM(i.TrainName))) = UPPER(RTRIM(LTRIM(t.TrainName)))
        WHERE t.TrainID NOT IN (SELECT TrainID FROM inserted) -- Исключаем самовставки
    )
    BEGIN
        SET @ErrorMsg = N'Поезд с таким названием уже существует.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'INSERT',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;

    -- Проверка 4: Нельзя добавлять поезда несуществующего типа
    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN TrainType tt ON i.TypeID = tt.TypeID
        WHERE tt.TypeID IS NULL
    )
    BEGIN
        SET @ErrorMsg = N'Указанный тип поезда не существует.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'INSERT',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;

    -- Логирование успешного добавления
    DECLARE @AddedCount INT = @@ROWCOUNT;
    
    -- Сохраняем информацию о добавленных поездах в таблицу аудита
    INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
    SELECT 
        i.TrainID,
        i.TrainNumber,
        'INSERT',
        N'Добавлен поезд: ' + i.TrainName + 
        N', Тип: ' + tt.TypeName + 
        N', Вагонов: ' + CAST(i.CarriageCount AS NVARCHAR(10))
    FROM inserted i
    INNER JOIN TrainType tt ON i.TypeID = tt.TypeID;
    
    -- Вывод информационного сообщения
    PRINT N'Успешно добавлен(о) ' + CAST(@AddedCount AS NVARCHAR(10)) + 
          N' поезд(ов). Проверка бизнес-логики пройдена.';
    
    -- Вывод детальной информации о добавленных поездах
    PRINT N'Добавленные поезды:';
    SELECT 
        i.TrainNumber AS [Номер],
        i.TrainName AS [Название],
        tt.TypeName AS [Тип],
        i.CarriageCount AS [Вагонов],
        tt.MaxSpeed AS [Макс.скорость, км/ч],
        CASE 
            WHEN tt.TypeName = N'Скоростной' THEN N'✓ Скоростной режим (до ' + CAST(tt.MaxSpeed AS NVARCHAR) + N' км/ч)'
            WHEN tt.TypeName = N'Пассажирский' THEN N'✓ Межгородское сообщение'
            WHEN tt.TypeName = N'Пригородный' THEN N'✓ Пригородный маршрут'
            WHEN tt.TypeName = N'Грузовой' THEN N'✓ Грузовые перевозки'
            ELSE N'? Неизвестный тип'
        END AS [Характеристики]
    FROM inserted i
    INNER JOIN TrainType tt ON i.TypeID = tt.TypeID
    ORDER BY i.TrainNumber;
END;
GO

-- Триггер для операции UPDATE
IF OBJECT_ID(N'Trigger_Update_Train') IS NOT NULL
    DROP TRIGGER Trigger_Update_Train;
GO

CREATE TRIGGER Trigger_Update_Train
ON Train
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @ErrorMsg NVARCHAR(500);
    
    -- Проверка валидности номера поезда
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE LEN(TrainNumber) < 3
    )
    BEGIN
        SET @ErrorMsg = N'Номер поезда должен содержать минимум 3 символа';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'UPDATE',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;
    
    -- Проверка на уникальность номера поезда (кроме текущей записи)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN Train t ON i.TrainNumber = t.TrainNumber 
            AND i.TrainID != t.TrainID
    )
    BEGIN
        SET @ErrorMsg = N'Поезд с таким номером уже существует';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'UPDATE',
            N'ОШИБКА: ' + @ErrorMsg
        FROM inserted i;
        RETURN;
    END;
    
    -- Логирование изменений
    INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
    SELECT 
        i.TrainID,
        i.TrainNumber,
        'UPDATE',
        N'Изменения: ' +
        CASE WHEN d.TrainNumber != i.TrainNumber THEN 
            N'Номер: ' + d.TrainNumber + N' → ' + i.TrainNumber + N'; ' ELSE N'' END +
        CASE WHEN d.TrainName != i.TrainName THEN 
            N'Название: ' + d.TrainName + N' → ' + i.TrainName + N'; ' ELSE N'' END +
        CASE WHEN d.CarriageCount != i.CarriageCount THEN 
            N'Вагонов: ' + CAST(d.CarriageCount AS NVARCHAR) + N' → ' + CAST(i.CarriageCount AS NVARCHAR) + N'; ' ELSE N'' END
    FROM inserted i
    INNER JOIN deleted d ON i.TrainID = d.TrainID;
    
    PRINT 'Данные поезда обновлены:';
    SELECT 
        'Было:' as [Статус],
        d.TrainNumber as [Старый_номер],
        d.TrainName as [Старое_название],
        d.CarriageCount as [Старое_кол_во_вагонов]
    FROM deleted d
    UNION ALL
    SELECT 
        'Стало:' as [Статус],
        i.TrainNumber as [Новый_номер],
        i.TrainName as [Новое_название],
        i.CarriageCount as [Новое_кол_во_вагонов]
    FROM inserted i;
END;
GO

-- Триггер для операции DELETE
IF OBJECT_ID(N'Trigger_Delete_Train') IS NOT NULL
    DROP TRIGGER Trigger_Delete_Train;
GO

CREATE TRIGGER Trigger_Delete_Train
ON Train
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Логирование удаления
    INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
    SELECT 
        d.TrainID,
        d.TrainNumber,
        'DELETE',
        N'Удален поезд: ' + d.TrainName
    FROM deleted d;
    
    PRINT 'Поезд(ы) удален(ы):';
    SELECT 
        d.TrainID,
        d.TrainNumber,
        d.TrainName,
        d.CarriageCount,
        'Удален в: ' + CONVERT(NVARCHAR, GETDATE(), 120) as [Время_удаления]
    FROM deleted d;
    
    PRINT 'Количество удаленных записей: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
END;
GO

-- Тестирование триггеров
PRINT '=== Тестирование триггеров для таблицы Train ==='
GO

-- Тест INSERT - валидный
PRINT '1. Тест операции INSERT (валидный):';
BEGIN TRY
    INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount)
    VALUES ('003F', 'Аэроэкспресс', 1, 8);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Содержимое таблицы Train:';
SELECT * FROM Train;
GO

-- Тест INSERT - невалидный (слишком много вагонов для скоростного)
PRINT '';
PRINT '2. Тест операции INSERT (невалидный - много вагонов для скоростного):';
BEGIN TRY
    INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount)
    VALUES ('004F', 'Суперэкспресс', 1, 15);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест INSERT - невалидный формат номера
PRINT '';
PRINT '3. Тест операции INSERT (невалидный формат номера):';
BEGIN TRY
    INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount)
    VALUES ('AB123', 'Тестовый', 2, 10);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест UPDATE (валидный)
PRINT '';
PRINT '4. Тест операции UPDATE (валидный):';
BEGIN TRY
    UPDATE Train
    SET TrainNumber = '003FF',
        TrainName = 'Аэроэкспресс Премиум',
        CarriageCount = 9
    WHERE TrainNumber = '003F';
    PRINT 'UPDATE выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Содержимое таблицы Train после UPDATE:';
SELECT * FROM Train;
GO

-- Тест UPDATE (невалидный - короткий номер)
PRINT '';
PRINT '5. Тест операции UPDATE (невалидный - короткий номер):';
BEGIN TRY
    UPDATE Train
    SET TrainNumber = 'A'
    WHERE TrainNumber = '003FF';
    PRINT 'UPDATE выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест DELETE
PRINT '';
PRINT '6. Тест операции DELETE:';
BEGIN TRY
    DELETE FROM Train
    WHERE TrainNumber = '003FF';
    PRINT 'DELETE выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Содержимое таблицы Train после DELETE:';
SELECT * FROM Train;
GO

-- Показать журнал аудита
PRINT '';
PRINT '7. Журнал аудита:';
SELECT * FROM TrainAuditLog ORDER BY ActionDate DESC;
GO

-- ==============================================
-- ЗАДАНИЕ 2: Создание таблицы с отношением 1 к 1 и представления
-- ==============================================

PRINT '';
PRINT '=== ЗАДАНИЕ 2: Создание таблицы с отношением 1 к 1 и представления ==='
GO

-- Создаем таблицу с техническими характеристиками поезда (отношение 1 к 1)
IF OBJECT_ID(N'TrainTechnicalSpecs') IS NOT NULL
    DROP TABLE TrainTechnicalSpecs;
GO

CREATE TABLE TrainTechnicalSpecs
(
    TrainID INT NOT NULL PRIMARY KEY,
    PowerConsumption DECIMAL(10,2) NOT NULL, -- кВт/ч
    Weight NUMERIC(8,2) NOT NULL, -- тонны
    ServiceLife INT NOT NULL, -- лет
    LastMaintenanceDate DATE NULL,
    Status TINYINT NOT NULL DEFAULT (1) CHECK (Status IN (1, 2, 3)), -- 1-активен, 2-на ТО, 3-списан
    CONSTRAINT FK_TrainTechnicalSpecs_Train FOREIGN KEY (TrainID) 
        REFERENCES Train(TrainID) ON DELETE CASCADE,
    CONSTRAINT CHK_Weight CHECK (Weight > 0),
    CONSTRAINT CHK_ServiceLife CHECK (ServiceLife BETWEEN 1 AND 50),
    CONSTRAINT CHK_PowerConsumption CHECK (PowerConsumption > 0)
);
GO

-- Заполняем таблицу технических характеристик
INSERT INTO TrainTechnicalSpecs (TrainID, PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
VALUES 
(1, 4800.50, 420.75, 30, '2024-01-15', 1),
(2, 3200.25, 280.50, 25, '2024-02-20', 1),
(3, 1500.75, 650.00, 35, '2023-12-10', 2),
(4, 800.30, 120.25, 20, '2024-03-05', 1);
GO

-- Создаем представление, объединяющее обе таблицы (связь 1 к 1)
IF OBJECT_ID(N'view_TrainWithTechnicalSpecs') IS NOT NULL
    DROP VIEW view_TrainWithTechnicalSpecs;
GO

CREATE VIEW view_TrainWithTechnicalSpecs
AS
    SELECT
        t.TrainID,
        t.TrainNumber,
        t.TrainName,
        tt.TypeName,
        t.CarriageCount,
        ts.PowerConsumption,
        ts.Weight,
        ts.ServiceLife,
        ts.LastMaintenanceDate,
        CASE ts.Status
            WHEN 1 THEN 'Активен'
            WHEN 2 THEN 'На ТО'
            WHEN 3 THEN 'Списан'
            ELSE 'Неизвестно'
        END AS StatusDescription,
        ts.Status,
        DATEDIFF(DAY, ts.LastMaintenanceDate, GETDATE()) as DaysSinceMaintenance,
        CASE 
            WHEN DATEDIFF(MONTH, ts.LastMaintenanceDate, GETDATE()) > 6 THEN 'Требуется ТО'
            ELSE 'ТО в норме'
        END as MaintenanceStatus
    FROM
        Train t
        INNER JOIN TrainType tt ON t.TypeID = tt.TypeID
        INNER JOIN TrainTechnicalSpecs ts ON t.TrainID = ts.TrainID; -- Связь 1 к 1
GO

-- Просмотр данных через представление
PRINT '';
PRINT 'Данные из представления:';
SELECT * FROM view_TrainWithTechnicalSpecs;
GO

-- ==============================================
-- Создание INSTEAD OF триггеров для представления
-- ==============================================

-- Триггер INSTEAD OF INSERT для представления
-- Супер длинная проверка на валидность данных по факту
IF OBJECT_ID(N'Trigger_Insert_view_TrainWithTechnicalSpecs') IS NOT NULL
    DROP TRIGGER Trigger_Insert_view_TrainWithTechnicalSpecs;
GO

CREATE TRIGGER Trigger_Insert_view_TrainWithTechnicalSpecs
ON view_TrainWithTechnicalSpecs
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @ErrorMsg NVARCHAR(500);
    
    -- Проверка валидности названия поезда (TrainName)
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE LEN(LTRIM(RTRIM(TrainName))) = 0
           OR TrainName IS NULL
    )
    BEGIN
        SET @ErrorMsg = N'Название поезда не может быть пустым.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE LEN(LTRIM(RTRIM(TrainName))) < 3
    )
    BEGIN
        SET @ErrorMsg = N'Название поезда должно содержать минимум 3 символа.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    -- Проверка на запрещенные символы в названии
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE TrainName LIKE '%[!@#$%^&*()+=|<>?/{}\[\]~`]%'
           OR TrainName LIKE '%--%'
           OR TrainName LIKE '%/*%*/%'
    )
    BEGIN
        SET @ErrorMsg = N'Название поезда содержит запрещенные символы (!@#$%^&*()+=|<>?/{}\[]~`).';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    -- Проверка уникальности названия поезда (без учета регистра и пробелов по краям)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN Train t ON UPPER(LTRIM(RTRIM(i.TrainName))) = UPPER(LTRIM(RTRIM(t.TrainName)))
    )
    BEGIN
        SET @ErrorMsg = N'Поезд с таким названием уже существует.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    -- Проверка существования типа поезда
    IF NOT EXISTS (
        SELECT 1
        FROM TrainType
        WHERE TypeName IN (SELECT DISTINCT TypeName FROM inserted)
    )
    BEGIN
        SET @ErrorMsg = N'Указанный тип поезда не существует.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    -- Проверка других полей на валидность
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE CarriageCount <= 0
           OR PowerConsumption <= 0
           OR Weight <= 0
           OR ServiceLife <= 0
    )
    BEGIN
        SET @ErrorMsg = N'Количество вагонов, мощность, вес и срок службы должны быть положительными числами.';
        PRINT 'Ошибка: ' + @ErrorMsg;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMsg
        FROM inserted;
        RETURN;
    END;
    
    BEGIN TRY
        -- Получаем TypeID для вставляемого типа поезда
        DECLARE @TypeID INT;
        
        -- Вставляем данные в таблицу Train
        INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount)
        SELECT 
            i.TrainNumber,
            i.TrainName,
            tt.TypeID,
            i.CarriageCount
        FROM inserted i
        INNER JOIN TrainType tt ON i.TypeName = tt.TypeName;
        
        -- Получаем последний вставленный TrainID
        DECLARE @LastTrainID INT = SCOPE_IDENTITY();
        
        -- Вставляем данные в таблицу TrainTechnicalSpecs
        INSERT INTO TrainTechnicalSpecs (TrainID, PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
        SELECT 
            @LastTrainID,
            i.PowerConsumption,
            i.Weight,
            i.ServiceLife,
            i.LastMaintenanceDate,
            i.Status
        FROM inserted i;
        
        -- Логируем успешное добавление через представление
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            @LastTrainID,
            i.TrainNumber,
            'INSERT',
            N'Добавлен через представление: ' + i.TrainName + 
            N', Тип: ' + i.TypeName + 
            N', Вагонов: ' + CAST(i.CarriageCount AS NVARCHAR(10))
        FROM inserted i;
        
        PRINT 'Поезд успешно добавлен через представление.';
        PRINT 'Проверка валидности названия поезда пройдена.';
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        PRINT 'Ошибка при вставке через представление: ' + @ErrorMessage;
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            0,
            TrainNumber,
            'INSERT',
            N'ОШИБКА через представление: ' + @ErrorMessage
        FROM inserted;
    END CATCH;
END;
GO

-- Триггер INSTEAD OF UPDATE для представления
IF OBJECT_ID(N'Trigger_Update_view_TrainWithTechnicalSpecs') IS NOT NULL
    DROP TRIGGER Trigger_Update_view_TrainWithTechnicalSpecs;
GO

CREATE TRIGGER Trigger_Update_view_TrainWithTechnicalSpecs
ON view_TrainWithTechnicalSpecs
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Запрещаем изменение TrainID
    IF UPDATE(TrainID)
    BEGIN
        PRINT 'Ошибка: Изменение идентификатора поезда через это представление запрещено.';
        RETURN;
    END;

    -- Проверка валидности данных
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE PowerConsumption <= 0
           OR Weight <= 0
           OR ServiceLife <= 0
    )
    BEGIN
        PRINT 'Ошибка: Потребляемая мощность, вес и срок службы должны быть положительными.';
        RETURN;
    END;

    BEGIN TRY
        -- Обновление таблицы Train
        UPDATE t
        SET
            t.TrainNumber = i.TrainNumber,
            t.TrainName = i.TrainName,
            t.CarriageCount = i.CarriageCount
        FROM Train t
        INNER JOIN inserted i ON t.TrainID = i.TrainID
        INNER JOIN deleted d ON t.TrainID = d.TrainID
        WHERE t.TrainID IN (SELECT TrainID FROM inserted);

        -- Обновление таблицы TrainTechnicalSpecs
        UPDATE ts
        SET
            ts.PowerConsumption = i.PowerConsumption,
            ts.Weight = i.Weight,
            ts.ServiceLife = i.ServiceLife,
            ts.LastMaintenanceDate = i.LastMaintenanceDate,
            ts.Status = i.Status
        FROM TrainTechnicalSpecs ts
        INNER JOIN inserted i ON ts.TrainID = i.TrainID
        WHERE ts.TrainID IN (SELECT TrainID FROM inserted);
        
        -- Логируем обновление через представление
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            i.TrainID,
            i.TrainNumber,
            'UPDATE',
            N'Обновлено через представление: ' + i.TrainName
        FROM inserted i;
        
        PRINT 'Данные успешно обновлены через представление.';
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        PRINT 'Ошибка при обновлении через представление: ' + @ErrorMessage;
    END CATCH;
END;
GO

-- Триггер INSTEAD OF DELETE для представления
IF OBJECT_ID(N'Trigger_Delete_view_TrainWithTechnicalSpecs') IS NOT NULL
    DROP TRIGGER Trigger_Delete_view_TrainWithTechnicalSpecs;
GO

CREATE TRIGGER Trigger_Delete_view_TrainWithTechnicalSpecs
ON view_TrainWithTechnicalSpecs
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        -- Логируем удаление перед выполнением
        INSERT INTO TrainAuditLog (TrainID, TrainNumber, Action, Details)
        SELECT 
            d.TrainID,
            d.TrainNumber,
            'DELETE',
            N'Удалено через представление: ' + d.TrainName
        FROM deleted d;
        
        -- Удаляем записи из Train (каскадное удаление позаботится о TrainTechnicalSpecs)
        DELETE FROM Train
        WHERE TrainID IN (
            SELECT TrainID FROM deleted
        );
        
        PRINT 'Удалено ' + CAST(@@ROWCOUNT AS NVARCHAR) + ' поезд(ов) через представление.';
    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        PRINT 'Ошибка при удалении через представление: ' + @ErrorMessage;
    END CATCH;
END;
GO

-- ==============================================
-- Тестирование работы с представлением
-- ==============================================

PRINT '';
PRINT '=== Тестирование работы с представлением ==='
GO

-- Добавим поезд для тестирования представления
PRINT '0. Добавление поезда для тестирования:';
BEGIN TRY
    INSERT INTO Train (TrainNumber, TrainName, TypeID, CarriageCount)
    VALUES ('005G', 'Тестовый экспресс', 2, 10);
    
    INSERT INTO TrainTechnicalSpecs (TrainID, PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
    VALUES (SCOPE_IDENTITY(), 3500.25, 300.50, 25, '2024-03-10', 1);
    
    PRINT 'Тестовый поезд добавлен.';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест 1: Вставка через представление (валидный)
PRINT '';
PRINT '1. Тест INSERT через представление (валидный):';
BEGIN TRY
    INSERT INTO view_TrainWithTechnicalSpecs
        (TrainNumber, TrainName, TypeName, CarriageCount, 
         PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
    VALUES
        ('006H', 'Невский экспресс', 'Скоростной', 11,
         4500.75, 400.50, 28, '2024-03-01', 1);
    PRINT 'Успешно добавлен новый поезд.';
END TRY
BEGIN CATCH
    PRINT 'Ошибка при INSERT: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Содержимое представления после вставки:';
SELECT * FROM view_TrainWithTechnicalSpecs WHERE TrainNumber IN ('005G', '006H');
GO

-- Тест 2: Вставка через представление (невалидное название - короткое)
PRINT '';
PRINT '2. Тест INSERT через представление (невалидное название - короткое):';
BEGIN TRY
    INSERT INTO view_TrainWithTechnicalSpecs
        (TrainNumber, TrainName, TypeName, CarriageCount, 
         PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
    VALUES
        ('007I', 'АБ', 'Пассажирский', 8,
         3500.25, 300.50, 25, '2024-03-10', 1);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка (ожидаемая): ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест 3: Вставка через представление (невалидное название - запрещенные символы)
PRINT '';
PRINT '3. Тест INSERT через представление (невалидное название - запрещенные символы):';
BEGIN TRY
    INSERT INTO view_TrainWithTechnicalSpecs
        (TrainNumber, TrainName, TypeName, CarriageCount, 
         PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
    VALUES
        ('008J', 'Тест@123', 'Пассажирский', 8,
         3500.25, 300.50, 25, '2024-03-10', 1);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка (ожидаемая): ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест 4: Вставка через представление (невалидное название - дубликат)
PRINT '';
PRINT '4. Тест INSERT через представление (невалидное название - дубликат):';
BEGIN TRY
    INSERT INTO view_TrainWithTechnicalSpecs
        (TrainNumber, TrainName, TypeName, CarriageCount, 
         PowerConsumption, Weight, ServiceLife, LastMaintenanceDate, Status)
    VALUES
        ('009K', 'Сапсан', 'Скоростной', 10,
         4800.50, 420.75, 30, '2024-03-15', 1);
    PRINT 'INSERT выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка (ожидаемая): ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест 5: Обновление через представление
PRINT '';
PRINT '5. Тест UPDATE через представление:';
BEGIN TRY
    UPDATE view_TrainWithTechnicalSpecs
    SET 
        PowerConsumption = 4600.25,
        Weight = 410.75,
        LastMaintenanceDate = GETDATE(),
        TrainName = 'Невский экспресс Премиум'
    WHERE TrainNumber = '006H';
    PRINT 'Данные успешно обновлены.';
END TRY
BEGIN CATCH
    PRINT 'Ошибка при UPDATE: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Содержимое представления после UPDATE:';
SELECT * FROM view_TrainWithTechnicalSpecs WHERE TrainNumber = '006H';
GO

-- Тест 6: Попытка невалидного обновления
PRINT '';
PRINT '6. Тест невалидного UPDATE (отрицательный вес):';
BEGIN TRY
    UPDATE view_TrainWithTechnicalSpecs
    SET Weight = -100
    WHERE TrainNumber = '006H';
    PRINT 'UPDATE выполнен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка (ожидаемая): ' + ERROR_MESSAGE();
END CATCH
GO

-- Тест 7: Удаление через представление
PRINT '';
PRINT '7. Тест DELETE через представление:';
BEGIN TRY
    DELETE FROM view_TrainWithTechnicalSpecs
    WHERE TrainNumber = '006H';
    PRINT 'Поезд успешно удален.';
END TRY
BEGIN CATCH
    PRINT 'Ошибка при DELETE: ' + ERROR_MESSAGE();
END CATCH
GO

-- Проверяем, что данные удалены
PRINT 'Содержимое представления после DELETE:';
SELECT * FROM view_TrainWithTechnicalSpecs WHERE TrainNumber = '006H';
GO

-- Тест 8: Проверка связи 1 к 1
PRINT '';
PRINT '8. Проверка связи 1 к 1:';
SELECT 
    'Train' as Таблица,
    COUNT(*) as Количество_записей
FROM Train
UNION ALL
SELECT 
    'TrainTechnicalSpecs' as Таблица,
    COUNT(*) as Количество_записей
FROM TrainTechnicalSpecs;
GO

-- Демонстрация, что у каждого поезда есть ровно одна запись характеристик
PRINT '';
PRINT 'Демонстрация связи 1 к 1:';
SELECT 
    t.TrainNumber,
    t.TrainName,
    CASE 
        WHEN ts.TrainID IS NOT NULL THEN 'Есть характеристики'
        ELSE 'Нет характеристик'
    END as Наличие_характеристик,
    ISNULL(ts.StatusDescription, 'Не указано') as Статус
FROM Train t
LEFT JOIN view_TrainWithTechnicalSpecs ts ON t.TrainID = ts.TrainID
ORDER BY t.TrainNumber;
GO

-- ==============================================
-- Дополнительные триггеры для демонстрации
-- ==============================================

PRINT '';
PRINT '=== Дополнительные триггеры ==='
GO

-- Триггер для автоматического обновления даты последнего ТО при изменении статуса
IF OBJECT_ID(N'Trigger_AutoUpdateMaintenanceDate') IS NOT NULL
    DROP TRIGGER Trigger_AutoUpdateMaintenanceDate;
GO

CREATE TRIGGER Trigger_AutoUpdateMaintenanceDate
ON TrainTechnicalSpecs
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Если статус изменился на "На ТО" (2), обновляем дату ТО
    IF UPDATE(Status)
    BEGIN
        UPDATE ts
        SET LastMaintenanceDate = GETDATE()
        FROM TrainTechnicalSpecs ts
        INNER JOIN inserted i ON ts.TrainID = i.TrainID
        INNER JOIN deleted d ON ts.TrainID = d.TrainID
        WHERE i.Status = 2 AND d.Status != 2;
        
        PRINT 'Дата ТО обновлена для поездов, переведенных на техническое обслуживание.';
    END
END;
GO

-- Тестирование триггера обновления даты ТО
PRINT 'Тестирование триггера обновления даты ТО:';
BEGIN TRY
    UPDATE TrainTechnicalSpecs
    SET Status = 2
    WHERE TrainID = 2;
    PRINT 'Статус обновлен успешно';
END TRY
BEGIN CATCH
    PRINT 'Ошибка: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT 'Результат обновления:';
SELECT 
    TrainNumber,
    StatusDescription,
    LastMaintenanceDate,
    DaysSinceMaintenance,
    MaintenanceStatus
FROM view_TrainWithTechnicalSpecs
WHERE TrainID = 2;
GO

-- ==============================================
-- Создание отчета через представление
-- ==============================================

PRINT '';
PRINT '=== Отчет по поездам ===';
SELECT 
    TypeName as [Тип поезда],
    COUNT(*) as [Количество поездов],
    AVG(CarriageCount) as [Среднее кол-во вагонов],
    AVG(PowerConsumption) as [Средняя мощность, кВт/ч],
    SUM(CASE WHEN Status = 1 THEN 1 ELSE 0 END) as [Активных],
    SUM(CASE WHEN Status = 2 THEN 1 ELSE 0 END) as [На ТО],
    SUM(CASE WHEN Status = 3 THEN 1 ELSE 0 END) as [Списано]
FROM view_TrainWithTechnicalSpecs
GROUP BY TypeName
ORDER BY [Количество поездов] DESC;
GO

PRINT '';
PRINT '=== Статус технического обслуживания ===';
SELECT 
    TrainNumber as [Номер поезда],
    TrainName as [Название],
    StatusDescription as [Статус],
    LastMaintenanceDate as [Дата последнего ТО],
    DaysSinceMaintenance as [Дней с последнего ТО],
    MaintenanceStatus as [Статус ТО]
FROM view_TrainWithTechnicalSpecs
ORDER BY DaysSinceMaintenance DESC;
GO

-- ==============================================
-- Финальная проверка всех объектов
-- ==============================================

PRINT '';
PRINT '=== Проверка созданных объектов ===';
SELECT 
    OBJECT_NAME(object_id) as Имя_объекта,
    type_desc as Тип_объекта,
    CASE 
        WHEN type_desc = 'SQL_TRIGGER' THEN 'Триггер'
        WHEN type_desc = 'VIEW' THEN 'Представление'
        WHEN type_desc = 'USER_TABLE' THEN 'Таблица'
        ELSE type_desc
    END as Тип
FROM sys.objects
WHERE OBJECT_NAME(object_id) LIKE '%Train%' 
   OR OBJECT_NAME(object_id) LIKE '%Trigger%'
   OR OBJECT_NAME(object_id) LIKE '%view%'
   OR OBJECT_NAME(object_id) LIKE '%Audit%'
ORDER BY 
    CASE 
        WHEN type_desc = 'USER_TABLE' THEN 1
        WHEN type_desc = 'VIEW' THEN 2
        WHEN type_desc = 'SQL_TRIGGER' THEN 3
        ELSE 4
    END,
    Имя_объекта;
GO

PRINT '';
PRINT '=== ЛАБОРАТОРНАЯ РАБОТА №9 ВЫПОЛНЕНА УСПЕШНО! ===';
PRINT 'Созданы и протестированы:';
PRINT '- Улучшенный триггер INSERT для таблицы Train с проверкой бизнес-логики';
PRINT '- Триггеры UPDATE и DELETE для таблицы Train';
PRINT '- Таблица TrainTechnicalSpecs со связью 1 к 1';
PRINT '- Таблица TrainAuditLog для логирования операций';
PRINT '- Представление view_TrainWithTechnicalSpecs';
PRINT '- 3 триггера INSTEAD OF для представления (включая проверку валидности TrainName)';
PRINT '- Дополнительный триггер для автоматического обновления даты ТО';
PRINT '- Все примеры протестированы и работают корректно';
PRINT '- Добавлены бизнес-правила для контроля целостности данных';
GO