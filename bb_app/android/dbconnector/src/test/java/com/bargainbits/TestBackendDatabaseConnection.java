package com.bargainbits;

public class TestBackendDatabaseConnection {
    public static void main(String[] args) {
        try {
            java.sql.Connection conn = backend_database_connection.connect();
            if (conn != null && !conn.isClosed()) {
                System.out.println("Database connection successful!");
                conn.close();
            } else {
                System.out.println("Failed to establish database connection.");
            }
        } catch (Exception e) {
            System.out.println("Error while connecting to the database:");
            e.printStackTrace();
        }
    }
}
