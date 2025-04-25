package com.bargainbits.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

// FoodItem Model
@Entity
@Table(name = "food_items")
public class FoodItem {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "food_id")
    private Integer id;

    @Column(length = 100, nullable = false, unique = true)
    private String name;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    private Integer calories;

    private Integer carbohydrates;

    private Integer fat;

    @Column(name = "is_vegan")
    private Boolean isVegan;

    private Double protein;

    @Column(name = "ingredients_list", length = 100)
    private String ingredientsList;

    @Column(columnDefinition = "TEXT")
    private String nutrition;


    // Getters and Setters
    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
    public Integer getCalories() { return calories; }
    public void setCalories(Integer calories) { this.calories = calories; }
    public Integer getCarbohydrates() { return carbohydrates; }
    public void setCarbohydrates(Integer carbohydrates) { this.carbohydrates = carbohydrates; }
    public Integer getFat() { return fat; }
    public void setFat(Integer fat) { this.fat = fat; }
    public Boolean getIsVegan() { return isVegan; }
    public void setIsVegan(Boolean isVegan) { this.isVegan = isVegan; }
    public Double getProtein() { return protein; }
    public void setProtein(Double protein) { this.protein = protein; }
    public String getIngredientsList() { return ingredientsList; }
    public void setIngredientsList(String ingredientsList) { this.ingredientsList = ingredientsList; }
    public String getNutrition() { return nutrition; }
    public void setNutrition(String nutrition) { this.nutrition = nutrition; }
}