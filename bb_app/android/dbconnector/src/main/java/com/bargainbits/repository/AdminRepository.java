package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.Admin;

public interface AdminRepository extends JpaRepository<Admin, Integer> {
}
// This interface extends JpaRepository, which provides CRUD operations for the Admin entity.
// The primary key for the Admin entity is of type Integer, which is the ID of the admin.