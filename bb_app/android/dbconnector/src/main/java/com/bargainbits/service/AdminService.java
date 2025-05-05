package com.bargainbits.service;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import org.springframework.stereotype.Service;

import com.bargainbits.backend_database_connection;
import com.bargainbits.model.Admin;

@Service
public class AdminService {

    // Create new admin
    public void addAdmin(Admin admin) {
        String sql = "INSERT INTO admin (username, email, password, created_at) VALUES (?, ?, ?, ?)";

        try (Connection conn = backend_database_connection.connect();
             PreparedStatement stmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {

            stmt.setString(1, admin.getUsername());
            stmt.setString(2, admin.getEmail());
            stmt.setString(3, admin.getPassword());
            stmt.setTimestamp(4, Timestamp.valueOf(LocalDateTime.now()));

            stmt.executeUpdate();

            try (ResultSet generatedKeys = stmt.getGeneratedKeys()) {
                if (generatedKeys.next()) {
                    admin.setId(generatedKeys.getInt(1));
                }
            }

        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // Gets all admins
    public List<Admin> getAllAdmins() {
        List<Admin> admins = new ArrayList<>();
        String sql = "SELECT * FROM admin";

        try (Connection conn = backend_database_connection.connect();
             Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {

            while (rs.next()) {
                Admin admin = new Admin();
                admin.setId(rs.getInt("admin_id"));
                admin.setUsername(rs.getString("username"));
                admin.setEmail(rs.getString("email"));
                admin.setPassword(rs.getString("password"));
                admin.setCreatedAt(rs.getTimestamp("created_at").toLocalDateTime());
                admins.add(admin);
            }

        } catch (Exception e) {
            e.printStackTrace();
        }

        return admins;
    }

    // Updates admin by email
    public void updateAdminByEmail(String email, String newUsername, String newPassword) {
        String sql = "UPDATE admin SET username = ?, password = ? WHERE email = ?";
    
        try (Connection conn = backend_database_connection.connect();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
    
            stmt.setString(1, newUsername);
            stmt.setString(2, newPassword);
            stmt.setString(3, email);
    
            stmt.executeUpdate();
    
        } catch (Exception e) {
            e.printStackTrace();
        }
}
