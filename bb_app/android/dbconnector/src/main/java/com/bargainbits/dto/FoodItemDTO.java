package com.bargainbits.dto;

// FoodItemDTO.java
public class FoodItemDTO {
    private String storeName;
    private String foodName;
    private Double price;
    private Integer calories;
    private Integer carbohydrates;
    private Boolean isVegan;
    private Integer protein;
    private String nutrition;

    // Constructor
    public FoodItemDTO(String storeName, String foodName, Double price, Integer calories,
                       Integer carbohydrates, Boolean isVegan, Integer protein, String nutrition) {
        this.storeName = storeName;
        this.foodName = foodName;
        this.price = price;
        this.calories = calories;
        this.carbohydrates = carbohydrates;
        this.isVegan = isVegan;
        this.protein = protein;
        this.nutrition = nutrition;
    }

    // Getters and Setters
    public String getStoreName() { return storeName; }
    public void setStoreName(String storeName) { this.storeName = storeName; }

    public String getFoodName() { return foodName; }
    public void setFoodName(String foodName) { this.foodName = foodName; }

    public Double getPrice() { return price; }
    public void setPrice(Double price) { this.price = price; }

    public Integer getCalories() { return calories; }
    public void setCalories(Integer calories) { this.calories = calories; }

    public Integer getCarbohydrates() { return carbohydrates; }
    public void setCarbohydrates(Integer carbohydrates) { this.carbohydrates = carbohydrates; }

    public Boolean getIsVegan() { return isVegan; }
    public void setIsVegan(Boolean isVegan) { this.isVegan = isVegan; }

    public Integer getProtein() { return protein; }
    public void setProtein(Integer protein) { this.protein = protein; }

    public String getNutrition() { return nutrition; }
    public void setNutrition(String nutrition) { this.nutrition = nutrition; }
}