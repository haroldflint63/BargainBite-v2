package com.bargainbits.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.bargainbits.dto.FoodItemDTO;
import com.bargainbits.model.StoreFoodItem;
import com.bargainbits.model.StoreFoodItemId;

public interface StoreFoodItemRepository extends JpaRepository<StoreFoodItem, StoreFoodItemId> {

    // Fetch all food items with their details
    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
    """)
    // Fetch all food items with their details
    List<FoodItemDTO> findAllStoreFoodItemsWithNutrition();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.isVegan = true
    """)
    // Fetch only vegan food items with their details
    List<FoodItemDTO> findOnlyVeganStoreFoodItems();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE LOWER(fs.name) LIKE LOWER(CONCAT('%', :storeName, '%'))
    """)
    // Fetch food items by store name (case insensitive)
    List<FoodItemDTO> searchFoodItemsByStoreName(@Param("storeName") String storeName);

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        ORDER BY sfi.price ASC
    """)

    // Fetch all food items ordered by price in ascending order
    List<FoodItemDTO> findAllStoreFoodItemsOrderByLowestPrice();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE sfi.price = (
            SELECT MIN(sfi2.price)
            FROM StoreFoodItem sfi2
        )
    """)

    // Fetch food items with the lowest price
    List<FoodItemDTO> findFoodItemsWithLowestPrice();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE sfi.price = (
            SELECT MAX(sfi2.price)
            FROM StoreFoodItem sfi2
        )
    """)

    // Fetch food items with the highest price
    List<FoodItemDTO> findFoodItemsWithHighestPrice();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.protein = (
            SELECT MAX(fi2.protein)
            FROM FoodItem fi2
        )
    """)

    // Fetch food items with the highest protein content
    List<FoodItemDTO> findFoodItemsWithHighestProteinContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.carbohydrates = (
            SELECT MAX(fi2.carbohydrates)
            FROM FoodItem fi2
        )
    """)
    // Fetch food items with the highest carbohydrate content
    List<FoodItemDTO> findFoodItemsWithHighestCarbohydrateContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.calories = (
            SELECT MAX(fi2.calories)
            FROM FoodItem fi2
        )
    """)
    // Fetch food items with the highest calorie content
    List<FoodItemDTO> findFoodItemsWithHighestCalorieContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.protein = (
            SELECT MIN(fi2.protein)
            FROM FoodItem fi2
        )
    """)

    // Fetch food items with the lowest protein content
    List<FoodItemDTO> findFoodItemsWithLowestProteinContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.carbohydrates = (
            SELECT MIN(fi2.carbohydrates)
            FROM FoodItem fi2
        )
    """)

    // Fetch food items with the lowest carbohydrate content
    List<FoodItemDTO> findFoodItemsWithLowestCarbohydrateContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fi.calories = (
            SELECT MIN(fi2.calories)
            FROM FoodItem fi2
        )
    """)

    // Fetch food items with the lowest calorie content
    List<FoodItemDTO> findFoodItemsWithLowestCalorieContent();

    @Query("""
        SELECT new com.bargainbits.dto.FoodItemDTO(
            fs.name, fi.name, sfi.price,
            fi.calories, fi.carbohydrates, fi.isVegan,
            fi.protein, fi.nutrition
        )
        FROM StoreFoodItem sfi
        JOIN sfi.store fs
        JOIN sfi.food fi
        WHERE fs.id = :storeId
        AND fi.protein = (
            SELECT MAX(fi2.protein)
            FROM FoodItem fi2
        )
    """)

    // Fetch food items with the highest protein content in a specific store
    List<FoodItemDTO> findFoodItemsWithHighestProteinContentInStore(@Param("storeId") Integer storeId);
}

