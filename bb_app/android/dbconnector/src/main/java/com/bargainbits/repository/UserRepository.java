package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.User;

public interface UserRepository extends JpaRepository<User, Integer> {
}
// This interface extends JpaRepository, which provides CRUD operations for the User entity.
// The primary key for the User entity is of type Integer, which is the ID of the user.