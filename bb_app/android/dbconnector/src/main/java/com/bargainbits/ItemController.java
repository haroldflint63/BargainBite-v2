package com.bargainbits;

// REST controller exposing backend API endpoints
// This class was added to provide a sample endpoint /items that fetches item names from the PostgreSQL database
// It uses the existing backend_database_connection class to connect to the database

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

@RestController
public class ItemController {

    @GetMapping("/items")
    public List<String> getItems() {
        List<String> items = new ArrayList<>();
        try (Connection conn = backend_database_connection.connect();
             Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery("SELECT name FROM food_items")) {
            while (rs.next()) {
                items.add(rs.getString("name"));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return items;
    }
}
