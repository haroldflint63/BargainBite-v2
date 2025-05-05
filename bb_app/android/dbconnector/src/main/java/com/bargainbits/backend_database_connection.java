package com.bargainbits;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

// Replace with your password and database name
// This class is used to connect to the PostgreSQL database
public class backend_database_connection {
    private static final String URL = "jdbc:postgresql://localhost:5434/postgres";
    private static final String USER = "postgres";
    private static final String PASSWORD = "TheRedFoxIsRed123";

    public static Connection connect() throws SQLException {
        return DriverManager.getConnection(URL, USER, PASSWORD);
    }
}
