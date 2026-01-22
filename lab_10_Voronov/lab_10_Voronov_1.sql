--ЛАБА 10 1
USE master;
GO

-- Удаляем старую базу, если существует
IF DB_ID('lab_10') IS NOT NULL
BEGIN
    ALTER DATABASE lab_10 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE lab_10;
END
GO

-- Создаем новую базу данных (без указания путей)
CREATE DATABASE lab_10;
GO

-- Переключаемся на новую базу
USE lab_10;
GO

-- Создаем таблицу
DROP TABLE IF EXISTS Train;

CREATE TABLE Train(
    id INT IDENTITY(1, 1) PRIMARY KEY,
    DepartureStation NVARCHAR(50) NOT NULL CHECK (LEN(DepartureStation) > 0),
    ArrivalStation NVARCHAR(50) NOT NULL CHECK (LEN(ArrivalStation) > 0),
    MaxSpeed VARCHAR(2) NOT NULL,
    TrainType NVARCHAR(50) NOT NULL,
);
GO

-- Вставляем тестовые данные
INSERT INTO Train(DepartureStation, ArrivalStation, MaxSpeed, [TrainType]) VALUES
('Moscow', 'Riga', '80', 'passenger'),
('Smolensk', 'Warschaw', '81', 'passenger'),
('Pskov', 'Helsinki', '82', 'passenger'),
('Saransk', 'Kazan', '83', 'passenger');
GO

-- Проверяем, что данные вставились
SELECT * FROM Train;
GO