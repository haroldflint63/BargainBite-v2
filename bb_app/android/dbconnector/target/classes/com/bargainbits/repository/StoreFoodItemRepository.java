package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.StoreFoodItem;
import com.bargainbits.model.StoreFoodItemId;

public interface StoreFoodItemRepository extends JpaRepository<StoreFoodItem, StoreFoodItemId> {
}
// This interface extends JpaRepository, which provides CRUD operations for the StoreFoodItem entity.
// The StoreFoodItemId is used as the composite key for the StoreFoodItem entity.