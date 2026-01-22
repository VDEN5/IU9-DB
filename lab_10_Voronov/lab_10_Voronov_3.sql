--ЛАБА 10 3

USE lab_10;
GO


--dirty read
BEGIN TRANSACTION
GO
     SELECT DepartureStation, ArrivalStation, MaxSpeed FROM Train
     UPDATE Train SET MaxSpeed = '80' WHERE ArrivalStation = 'Kazan'
     ROLLBACK
GO


--nonrepeatable read

BEGIN TRANSACTION
     UPDATE Train SET MaxSpeed = '80' WHERE ArrivalStation = 'Kazan'
     COMMIT TRANSACTION
GO


-- phantom read
BEGIN TRANSACTION
     SELECT DepartureStation, ArrivalStation FROM Train
     INSERT INTO Train VALUES
     ('Tomsk', 'Tyumen', '77', 'passenger')
     SELECT DepartureStation, ArrivalStation FROM Train
     COMMIT TRANSACTION
GO
