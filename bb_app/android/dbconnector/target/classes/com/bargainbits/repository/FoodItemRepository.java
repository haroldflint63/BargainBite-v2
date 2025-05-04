package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.FoodItem;

public interface FoodItemRepository extends JpaRepository<FoodItem, Integer> {
}
// This interface extends JpaRepository, which provides CRUD operations for the FoodItem entity.
// The primary key for the FoodItem entity is of type Integer, which is the ID of the food item.