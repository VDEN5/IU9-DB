using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace AdoNet
{
    class lab_12
    {
        static void Main(string[] args)
        {
            string connectionString = ConfigurationManager.ConnectionStrings["DefaultConnection"].ConnectionString;

            SqlDataAdapter adapter = new SqlDataAdapter();

            // Просмотр содержимого таблицы
            //ViewTableContents(connectionString);

            // Вставка данных
            //InsertData(connectionString, adapter);

            // Изменение данных
            UpdateData(connectionString);

            // Удаление данных
            DeleteData(connectionString);

            // Несвязной уровень
            DataTable dataTable = DownloadTable(connectionString, adapter);

            // Удаление данных на несвязном уровне
            //DeleteDataDisconnected(dataTable);

            // Обновление данных на несвязном уровне
            UpdateDataDisconnected(dataTable);

            // Добавление данных на несвязном уровне
            //InsertDataDisconnected(dataTable);

            // Просмотр содержимого таблицы
            ViewTableDisconnected(dataTable);

            // Замена таблицы на сервере таблицей, использованной на несвязном уровне
            ReplaceTableOnServer(connectionString, dataTable, adapter);
        }

        static void ViewTableContents(string connectionString)
        {
            using (SqlConnection connection = new SqlConnection(connectionString))
            {
                connection.Open();
                string query = $"SELECT * FROM TRAIN";
                using (SqlCommand command = new SqlCommand(query, connection))
                {
                    using (SqlDataReader reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            for (int i = 0; i < reader.FieldCount; i++)
                            {
                                Console.Write($"{reader.GetName(i)}: {reader[i]}\t");
                            }
                            Console.WriteLine();
                        }
                    }
                }
            }
        }

        static void InsertData(string connectionString, SqlDataAdapter adapter)
        {
            using (SqlConnection connection = new SqlConnection(connectionString))
            {
                connection.Open();
                string query = "INSERT INTO TRAIN (TrainID, TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer) VALUES (@TrainID, @TrainNumber, @Model, @PassengerCapacity, @LoadCapacity, @TrainAge, @Status, @Manufacturer)";
                using (SqlCommand command = new SqlCommand(query, connection))
                {
                    command.Parameters.AddWithValue("@TrainID", 4);
                    command.Parameters.AddWithValue("@TrainNumber", "005H");
                    command.Parameters.AddWithValue("@Model", "ЧС7");
                    command.Parameters.AddWithValue("@PassengerCapacity", 120);
                    command.Parameters.AddWithValue("@LoadCapacity", 1800.00);
                    command.Parameters.AddWithValue("@TrainAge", 8);
                    command.Parameters.AddWithValue("@Status", 1);
                    command.Parameters.AddWithValue("@Manufacturer","Шкода");

                    command.ExecuteNonQuery();
                }
            }
        }

        static void UpdateData(string connectionString)
        {
            using (SqlConnection connection = new SqlConnection(connectionString))
            {
                connection.Open();
                string query = $"UPDATE TRAIN SET PassengerCapacity = 220 WHERE TrainID = 1";
                using (SqlCommand command = new SqlCommand(query, connection))
                {
                    command.ExecuteNonQuery();
                }
            }
        }

        static void DeleteData(string connectionString)
        {
            using (SqlConnection connection = new SqlConnection(connectionString))
            {
                connection.Open();
                string query = $"DELETE FROM TRAIN WHERE TrainID = 2";
                using (SqlCommand command = new SqlCommand(query, connection))
                {
                    command.ExecuteNonQuery();
                }
            }
        }

        static DataTable DownloadTable(string connectionString, SqlDataAdapter adapter)
{
    DataTable dataTable = new DataTable();
    
    // Настраиваем SelectCommand адаптера
    adapter.SelectCommand = new SqlCommand("SELECT * FROM TRAIN");
    
    // Устанавливаем соединение только на время Fill, чтобы привязать
    using (SqlConnection connection = new SqlConnection(connectionString))
    {
        adapter.SelectCommand.Connection = connection;
        adapter.Fill(dataTable);
    }
    
    dataTable.PrimaryKey = new DataColumn[] { dataTable.Columns["TrainID"] };
    return dataTable;
}

        static void DeleteDataDisconnected(DataTable dataTable)
        {
            DataRow rowToDelete = dataTable.Rows.Find(2);
            if (rowToDelete != null)
            {
                dataTable.Rows.Remove(rowToDelete);
            }
        }

        static void UpdateDataDisconnected(DataTable dataTable)
        {
            DataRow rowToUpdate = dataTable.Rows.Find(1);
            if (rowToUpdate != null)
            {
                rowToUpdate["PassengerCapacity"] = 220;
            }
        }

        static void InsertDataDisconnected(DataTable dataTable)
        {
            DataRow newRow = dataTable.NewRow();
            newRow["TrainID"] = 5;
            newRow["TrainNumber"] = "006K";
            newRow["Model"] = "ЭП2К";
            newRow["PassengerCapacity"] = 250;
            newRow["LoadCapacity"] = 2200.00;
            newRow["TrainAge"] = 3;
            newRow["Status"] = 1;
            newRow["Manufacturer"] = "Тверской вагоностроительный завод";
            dataTable.Rows.Add(newRow);
        }

        static void ReplaceTableOnServer(string connectionString, DataTable dataTable, SqlDataAdapter adapter)
{
    try
    {
       
        adapter.SelectCommand = new SqlCommand("SELECT * FROM TRAIN");
        
        // InsertCommand
        adapter.InsertCommand = new SqlCommand(
            "INSERT INTO TRAIN (TrainID, TrainNumber, Model, PassengerCapacity, LoadCapacity, TrainAge, Status, Manufacturer) " +
            "VALUES (@TrainID, @TrainNumber, @Model, @PassengerCapacity, @LoadCapacity, @TrainAge, @Status, @Manufacturer)");
        
        adapter.InsertCommand.Parameters.Add("@TrainID", SqlDbType.Int, 0, "TrainID");
        adapter.InsertCommand.Parameters.Add("@TrainNumber", SqlDbType.VarChar, 8, "TrainNumber");
        adapter.InsertCommand.Parameters.Add("@Model", SqlDbType.NVarChar, 10, "Model");
        adapter.InsertCommand.Parameters.Add("@PassengerCapacity", SqlDbType.SmallInt, 0, "PassengerCapacity");
        adapter.InsertCommand.Parameters.Add("@LoadCapacity", SqlDbType.Decimal, 0, "LoadCapacity");
        adapter.InsertCommand.Parameters.Add("@TrainAge", SqlDbType.TinyInt, 0, "TrainAge");
        adapter.InsertCommand.Parameters.Add("@Status", SqlDbType.TinyInt, 0, "Status");
        adapter.InsertCommand.Parameters.Add("@Manufacturer", SqlDbType.NVarChar, 50, "Manufacturer");

        // UpdateCommand
        adapter.UpdateCommand = new SqlCommand(
            "UPDATE TRAIN SET TrainNumber = @TrainNumber, Model = @Model, PassengerCapacity = @PassengerCapacity, " +
            "LoadCapacity = @LoadCapacity, TrainAge = @TrainAge, Status = @Status, Manufacturer = @Manufacturer " +
            "WHERE TrainID = @Original_TrainID");
        
        adapter.UpdateCommand.Parameters.Add("@TrainNumber", SqlDbType.VarChar, 8, "TrainNumber");
        adapter.UpdateCommand.Parameters.Add("@Model", SqlDbType.NVarChar, 10, "Model");
        adapter.UpdateCommand.Parameters.Add("@PassengerCapacity", SqlDbType.SmallInt, 0, "PassengerCapacity");
        adapter.UpdateCommand.Parameters.Add("@LoadCapacity", SqlDbType.Decimal, 0, "LoadCapacity");
        adapter.UpdateCommand.Parameters.Add("@TrainAge", SqlDbType.TinyInt, 0, "TrainAge");
        adapter.UpdateCommand.Parameters.Add("@Status", SqlDbType.TinyInt, 0, "Status");
        adapter.UpdateCommand.Parameters.Add("@Manufacturer", SqlDbType.NVarChar, 50, "Manufacturer");
        
        SqlParameter param = adapter.UpdateCommand.Parameters.Add("@Original_TrainID", SqlDbType.Int);
        param.SourceColumn = "TrainID";
        param.SourceVersion = DataRowVersion.Original;

        // DeleteCommand
        adapter.DeleteCommand = new SqlCommand("DELETE FROM TRAIN WHERE TrainID = @Original_TrainID");
        adapter.DeleteCommand.Parameters.Add("@Original_TrainID", SqlDbType.Int, 0, "TrainID");
        adapter.DeleteCommand.Parameters["@Original_TrainID"].SourceVersion = DataRowVersion.Original;

        Console.WriteLine("Настройка команд адаптера завершена.");
        Console.WriteLine("Нажмите Enter для установки соединения и обновления данных...");
        Console.ReadLine();

        // Устанавливаем соединение только для выполнения обновления, только чтобы привязать
        using (SqlConnection connection = new SqlConnection(connectionString))
        {
            // Привязываем все команды к соединению (надеюсь так можно, я же не открываю, в плане командой)
            adapter.SelectCommand.Connection = connection;
            adapter.InsertCommand.Connection = connection;
            adapter.UpdateCommand.Connection = connection;
            adapter.DeleteCommand.Connection = connection;
            
            // Открываем соединение и выполняем обновление
            Console.WriteLine("Соединение с базой данных установлено.");
            //
            int rowsUpdated = adapter.Update(dataTable);
            Console.WriteLine($"Обновлено строк: {rowsUpdated}");
            
            Console.WriteLine("Нажмите Enter для закрытия соединения...");
            Console.ReadLine();
        } // Соединение автоматически закрывается здесь
    }//ниже обрабатываем ошибку полученную
    catch (DBConcurrencyException ex)
    {
        Console.WriteLine("Ошибка параллелизма при обновлении данных!");
        Console.WriteLine($"Сообщение: {ex.Message}");
        Console.WriteLine("Возможные причины:");
        Console.WriteLine("1. Данные были изменены другим пользователем");
        Console.WriteLine("2. Строка была удалена из базы данных");
        Console.WriteLine("3. Неправильные параметры в команде обновления");
        
        Console.WriteLine("\nРекомендуется перезагрузить данные из базы.");
        
        Console.WriteLine("Нажмите Enter для продолжения...");
        Console.ReadLine();
    }
    catch (SqlException ex)
    {
        Console.WriteLine($"Ошибка SQL при работе с базой данных:");
        Console.WriteLine($"Сообщение: {ex.Message}");
        Console.WriteLine($"Код ошибки: {ex.Number}");
        
        if (ex.InnerException != null)
        {
            Console.WriteLine($"Внутренняя ошибка: {ex.InnerException.Message}");
        }
        
        Console.WriteLine("Нажмите Enter для продолжения...");
        Console.ReadLine();
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Общая ошибка: {ex.Message}");
        Console.WriteLine($"Тип ошибки: {ex.GetType().Name}");
        
        Console.WriteLine("Нажмите Enter для продолжения...");
        Console.ReadLine();
    }
}
        static void ViewTableDisconnected(DataTable dataTable)
        {
            // Вывод данных из DataTable
            foreach (DataRow row in dataTable.Rows)
            {
                foreach (var item in row.ItemArray)
                {
                    Console.Write($"{item}\t");
                }
                Console.WriteLine();
            }
        }
    }
} 