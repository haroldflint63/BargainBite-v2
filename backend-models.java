package com.bargainbits.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "deals")
public class Deal {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false)
    private String restaurantName;

    @Column(nullable = false)
    private String description;

    @Column(nullable = false)
    private double price;

    @Embedded
    private Location location;

    @Column(name = "start_time", nullable = false)
    private LocalDateTime validityStart;

    @Column(name = "end_time", nullable = false)
    private LocalDateTime validityEnd;

    @Column(name = "submitted_by")
    private UUID submittedBy;

    @Column(nullable = false)
    private int upvotes = 0;

    @Column(nullable = false)
    private int downvotes = 0;

    @Column(nullable = false)
    private LocalDateTime timestamp;

    // Embedded location class
    @Embeddable
    public static class Location {
        @Column(nullable = false)
        private double latitude;

        @Column(nullable = false)
        private double longitude;

        @Column(name = "campus_name")
        private String campusName;

        // Constructors, getters, and setters
        public Location() {}

        public Location(double latitude, double longitude, String campusName) {
            this.latitude = latitude;
            this.longitude = longitude;
            this.campusName = campusName;
        }

        // Getters and setters
        public double getLatitude() { return latitude; }
        public void setLatitude(double latitude) { this.latitude = latitude; }
        public double getLongitude() { return longitude; }
        public void setLongitude(double longitude) { this.longitude = longitude; }
        public String getCampusName() { return campusName; }
        public void setCampusName(String campusName) { this.campusName = campusName; }
    }

    // Constructors, getters, and setters
    public Deal() {
        this.timestamp = LocalDateTime.now();
    }

    // Comprehensive getters and setters
    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public double getPrice() { return price; }
    public void setPrice(double price) { this.price = price; }
    public Location getLocation() { return location; }
    public void setLocation(Location location) { this.location = location; }
    public LocalDateTime getValidityStart() { return validityStart; }
    public void setValidityStart(LocalDateTime validityStart) { this.validityStart = validityStart; }
    public LocalDateTime getValidityEnd() { return validityEnd; }
    public void setValidityEnd(LocalDateTime validityEnd) { this.validityEnd = validityEnd; }
    public UUID getSubmittedBy() { return submittedBy; }
    public void setSubmittedBy(UUID submittedBy) { this.submittedBy = submittedBy; }
    public int getUpvotes() { return upvotes; }
    public void setUpvotes(int upvotes) { this.upvotes = upvotes; }
    public int getDownvotes() { return downvotes; }
    public void setDownvotes(int downvotes) { this.downvotes = downvotes; }
    public LocalDateTime getTimestamp() { return timestamp; }
    public void setTimestamp(LocalDateTime timestamp) { this.timestamp = timestamp; }
}

// User Model
@Entity
@Table(name = "users")
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(unique = true, nullable = false)
    private String username;

    @Column(unique = true, nullable = false)
    private String email;

    @Column(name = "campus_affiliation")
    private String campusAffiliation;

    @Column(nullable = false)
    private int reputation = 0;

    // Constructors
    public User() {}

    public User(String username, String email, String campusAffiliation) {
        this.username = username;
        this.email = email;
        this.campusAffiliation = campusAffiliation;
    }

    // Getters and setters
    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }
    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getCampusAffiliation() { return campusAffiliation; }
    public void setCampusAffiliation(String campusAffiliation) { this.campusAffiliation = campusAffiliation; }
    public int getReputation() { return reputation; }
    public void setReputation(int reputation) { this.reputation = reputation; }
}
