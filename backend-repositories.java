package com.bargainbits.repository;

import com.bargainbits.model.Deal;
import com.bargainbits.model.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface DealRepository extends JpaRepository<Deal, UUID> {

    /**
     * Find deals near a specific location within a given radius
     * @param latitude Center latitude
     * @param longitude Center longitude
     * @param radiusKm Search radius in kilometers
     * @return List of nearby deals
     */
    @Query(value = "SELECT * FROM deals " +
            "WHERE (6371 * acos(cos(radians(:latitude)) * cos(radians(latitude)) * " +
            "cos(radians(longitude) - radians(:longitude)) + " +
            "sin(radians(:latitude)) * sin(radians(latitude)))) <= :radiusKm " +
            "AND validity_end > CURRENT_TIMESTAMP", nativeQuery = true)
    List<Deal> findNearbyDeals(
            @Param("latitude") double latitude,
            @Param("longitude") double longitude,
            @Param("radiusKm") double radiusKm
    );

    /**
     * Find deals sorted by most upvoted
     * @return List of deals sorted by upvotes in descending order
     */
    List<Deal> findByValidityEndAfterOrderByUpvotesDesc(LocalDateTime now);

    /**
     * Find deals for a specific campus
     * @param campusName Name of the campus
     * @return List of deals for the campus
     */
    List<Deal> findByLocation_CampusNameAndValidityEndAfter(String campusName, LocalDateTime now);

    /**
     * Count deals submitted by a specific user
     * @param userId User ID
     * @return Number of deals submitted
     */
    long countBySubmittedBy(UUID userId);
}

@Repository
public interface UserRepository extends JpaRepository<User, UUID> {
    /**
     * Find user by email
     * @param email User's email
     * @return Optional of User
     */
    Optional<User> findByEmail(String email);

    /**
     * Find user by username
     * @param username User's username
     * @return Optional of User
     */
    Optional<User> findByUsername(String username);

    /**
     * Find users by campus affiliation
     * @param campusAffiliation Campus name
     * @return List of users from the campus
     */
    List<User> findByCampusAffiliation(String campusAffiliation);
}
