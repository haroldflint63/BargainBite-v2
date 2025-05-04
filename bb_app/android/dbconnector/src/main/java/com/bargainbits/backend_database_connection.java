package com.bargainbits;

import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.ResultSet;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableCaching
@EnableScheduling
public class BargainBitsApplication {

    public static void main(String[] args) {
        SpringApplication.run(BargainBitsApplication.class, args);

        // Ensure your backend_database_connection class is imported properly:
        try (Connection conn = backend_database_connection.connect()) {

            Statement stmt = conn.createStatement();
            ResultSet rs = stmt.executeQuery("SELECT version();");

            while (rs.next()) {
                System.out.println("PostgreSQL version: " + rs.getString(1));
            }

        } catch (SQLException e) {
            System.err.println("Connection failed: " + e.getMessage());
        }
    }
}
