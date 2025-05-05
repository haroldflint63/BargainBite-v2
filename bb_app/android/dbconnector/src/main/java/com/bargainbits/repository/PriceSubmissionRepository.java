
package com.bargainbits.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.bargainbits.model.PriceSubmission;

public interface PriceSubmissionRepository extends JpaRepository<PriceSubmission, Integer> {

    // find price submissions by food name
    @Query("""
        SELECT ps
        FROM PriceSubmission ps
        JOIN ps.foodItem fi
        WHERE LOWER(fi.name) LIKE LOWER(CONCAT('%', :name, '%'))
    """)
    List<PriceSubmission> findByFoodName(@Param("name") String name);

    // find price submissions by store name
    @Query("""
        SELECT ps
        FROM PriceSubmission ps
        JOIN ps.store fs
        WHERE LOWER(fs.name) LIKE LOWER(CONCAT('%', :name, '%'))
    """)
    List<PriceSubmission> findByStoreName(@Param("name") String name);

    // find price submissions by user name
    @Query("""
        SELECT ps
        FROM PriceSubmission ps
        JOIN ps.user u
        WHERE LOWER(u.username) LIKE LOWER(CONCAT('%', :name, '%'))
    """)
    List<PriceSubmission> findByUserName(@Param("name") String name);
}
