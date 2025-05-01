package com.bargainbits.service;

import java.util.List;
import java.util.Optional;

import org.springframework.stereotype.Service;

import com.bargainbits.model.FoodItem;
import com.bargainbits.repository.FoodItemRepository;

@Service
public class FoodItemService {
    // Repository for FoodItem entity
    private final FoodItemRepository foodItemRepository;
    
    // Constructor injection of FoodItemRepository
    public FoodItemService(FoodItemRepository foodItemRepository) {
        this.foodItemRepository = foodItemRepository;
    }

    // Service methods for CRUD operations on FoodItem
    public List<FoodItem> getAllFoodItems() {
        return foodItemRepository.findAll();
    }

    // Method to get a food item by its ID
    public Optional<FoodItem> getFoodItemById(Integer id) {
        return foodItemRepository.findById(id);
    }
    // Method to save a food item (create or update)
    public FoodItem saveFoodItem(FoodItem foodItem) {
        return foodItemRepository.save(foodItem);
    }
    // Method to delete a food item by its ID
    public void deleteFoodItem(Integer id) {
        foodItemRepository.deleteById(id);
    }
}
