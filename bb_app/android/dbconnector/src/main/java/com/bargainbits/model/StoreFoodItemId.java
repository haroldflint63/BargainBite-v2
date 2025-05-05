package com.bargainbits.model;

import java.io.Serializable;
import java.util.Objects;

import jakarta.persistence.Embeddable;

@Embeddable
public class StoreFoodItemId implements Serializable {

    private Integer storeId;
    private Integer foodId;

    public StoreFoodItemId() {}

    public StoreFoodItemId(Integer storeId, Integer foodId) {
        this.storeId = storeId;
        this.foodId = foodId;
    }

    public Integer getStoreId() {
        return storeId;
    }

    public void setStoreId(Integer storeId) {
        this.storeId = storeId;
    }

    public Integer getFoodId() {
        return foodId;
    }

    public void setFoodId(Integer foodId) {
        this.foodId = foodId;
    }

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (o == null || getClass() != o.getClass()) return false;
        StoreFoodItemId that = (StoreFoodItemId) o;
        return Objects.equals(storeId, that.storeId) && Objects.equals(foodId, that.foodId);
    }

    @Override
    public int hashCode() {
        return Objects.hash(storeId, foodId);
    }
}