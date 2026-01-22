USE master
GO

IF DB_ID('lab_5_Voronov') IS NOT NULL
BEGIN
    ALTER DATABASE lab_5_Voronov SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE lab_5_Voronov;
END
GO

CREATE DATABASE lab_5_Voronov
ON 
( 
    NAME = lab_5_Voronov_dat, 
    FILENAME = 'C:\DBlabs\lab_5_Voronovdat.mdf',
    SIZE = 10MB, 
    MAXSIZE = UNLIMITED, 
    FILEGROWTH = 5% 
)
LOG ON 
( 
    NAME = lab_5_Voronov_log, 
    FILENAME = 'C:\DBlabs\lab_5_Voronovlog.ldf',
    SIZE = 5MB, 
    MAXSIZE = 25MB, 
    FILEGROWTH = 5MB 
);
GO

PRINT '1. База данных lab_5_Voronov создана успешно!'
GO

-- 2. Создать произвольную таблицу (CREATE TABLE…)
USE lab_5_Voronov
GO

IF OBJECT_ID(N'Station') IS NOT NULL
    DROP TABLE Station;
GO

CREATE TABLE Station
(
    StationID INT PRIMARY KEY IDENTITY(1,1),
    StationCode NVARCHAR(20) NOT NULL UNIQUE,
    Address NVARCHAR(200) NOT NULL,
    PlatformsCount INT NOT NULL
);
GO

-- 3. Добавить файловую группу и файл данных (ALTER DATABASE…)
ALTER DATABASE lab_5_Voronov
    ADD FILEGROUP RailwayFileGroup;  
GO

ALTER DATABASE lab_5_Voronov
    ADD FILE
    (
        NAME = lab_5_Voronov_RailwayData,  
        FILENAME = 'C:\DBlabs\lab_5_Voronov_railway.ndf',
        SIZE = 5MB,
        MAXSIZE = 25MB,
        FILEGROWTH = 5% 
    )
TO FILEGROUP RailwayFileGroup;
GO

PRINT '3. Файловая группа RailwayFileGroup и файл данных созданы успешно!'
GO

-- 4. Сделать созданную файловую группу файловой группой по умолчанию
ALTER DATABASE lab_5_Voronov
    MODIFY FILEGROUP RailwayFileGroup DEFAULT;
GO

PRINT '4. Файловая группа RailwayFileGroup теперь группа по умолчанию!'
GO

-- 5. Создать еще одну произвольную таблицу
IF OBJECT_ID(N'Train') IS NOT NULL
    DROP TABLE Train;
GO

CREATE TABLE Train
(
    TrainID INT PRIMARY KEY IDENTITY(1,1),
    TrainNumber NVARCHAR(20) NOT NULL UNIQUE,
    DepartureTime TIME NOT NULL,
    ArrivalTime TIME NOT NULL,
    DeparturePoint NVARCHAR(100) NOT NULL,
    ArrivalPoint NVARCHAR(100) NOT NULL
);
GO



-- ВЫВОДИМ ОБЕ ТАБЛИЦЫ
SELECT * FROM Station;
SELECT * FROM Train;
GO

-- 6. Удалить созданную вручную файловую группу
-- Сначала возвращаем группу по умолчанию
ALTER DATABASE lab_5_Voronov
    MODIFY FILEGROUP [PRIMARY] DEFAULT;
GO

-- Удаляем таблицу, которая была в файловой группе
IF OBJECT_ID(N'Train') IS NOT NULL
    DROP TABLE Train;
GO

-- Удаляем файл из файловой группы
ALTER DATABASE lab_5_Voronov
    REMOVE FILE lab_5_Voronov_RailwayData;
GO

-- Удаляем саму файловую группу
ALTER DATABASE lab_5_Voronov
    REMOVE FILEGROUP RailwayFileGroup;
GO

PRINT '6. Файловая группа RailwayFileGroup удалена успешно!'
GO

-- 7. Создать схему, переместить в нее одну из таблиц, удалить схему
IF SCHEMA_ID(N'RailwaySchema') IS NOT NULL
    DROP SCHEMA RailwaySchema;
GO

CREATE SCHEMA RailwaySchema;
GO

PRINT '7.1. Схема RailwaySchema создана успешно!'
GO

-- Перемещаем таблицу в схему
ALTER SCHEMA RailwaySchema
    TRANSFER dbo.Station;
GO

PRINT '7.2. Таблица Station перемещена в схему RailwaySchema!'
GO


-- Удаляем таблицу из схемы
IF OBJECT_ID(N'RailwaySchema.Station') IS NOT NULL
    DROP TABLE RailwaySchema.Station;
GO

PRINT '7.3. Таблица Station удалена из схемы!'
GO

-- Удаляем схему
DROP SCHEMA RailwaySchema;
GO

PRINT '=== ЛАБОРАТОРНАЯ РАБОТА №5 ВЫПОЛНЕНА УСПЕШНО! ==='