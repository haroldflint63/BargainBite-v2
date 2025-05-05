package com.bargainbits.model;

import jakarta.persistence.Column;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.MapsId;
import jakarta.persistence.Table;


// StoreFoodItem Model
@Entity
@Table(name = "store_food_items")
public class StoreFoodItem {

    @EmbeddedId
    private StoreFoodItemId id;

    @ManyToOne
    @MapsId("storeId")
    @JoinColumn(name = "store_id")
    private FoodStore store;

    @ManyToOne
    @MapsId("foodId")
    @JoinColumn(name = "food_id")
    private FoodItem food;

    @Column(precision = 6, scale = 2)
    private Double price;

    private Integer quantity;

    private Boolean available;

    // Constructors
    public StoreFoodItem() {}
    public StoreFoodItem(FoodStore store, FoodItem food, Double price, Integer quantity, Boolean available) {
        this.id = new StoreFoodItemId(store.getId(), food.getId());
        this.store = store;
        this.food = food;
        this.price = price;
        this.quantity = quantity;
        this.available = available;
    }

    // Setters and Getters
    public StoreFoodItemId getId() { return id; }
    public void setId(StoreFoodItemId id) { this.id = id; }
    public FoodStore getStore() { return store; }
    public void setStore(FoodStore store) { this.store = store; }
    public FoodItem getFood() { return food; }
    public void setFood(FoodItem food) { this.food = food; }
    public Double getPrice() { return price; }
    public void setPrice(Double price) { this.price = price; }
    public Integer getQuantity() { return quantity; }
    public void setQuantity(Integer quantity) { this.quantity = quantity; }
    public Boolean getAvailable() { return available; }
    public void setAvailable(Boolean available) { this.available = available; }
}
