package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.FoodStore;

public interface FoodStoreRepository extends JpaRepository<FoodStore, Integer> {
}
// This interface extends JpaRepository, which provides CRUD operations for the FoodStore entity.
// The primary key for the FoodStore entity is of type Integer, which is the ID of the food store.
