package com.bargainbits.model;

import jakarta.persistence.*;
import java.time.LocalTime;

@Entity
@Table(name = "food_stores")
public class FoodStore {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "store_id")
    private Integer id;

    @Column(length = 50, nullable = false)
    private String name;

    @Column(length = 200)
    private String location;

    private LocalTime opening;
    
    private LocalTime closing;

    @Column(name = "days_open", columnDefinition = "text[]")
    private String[] daysOpen;

    @Column(name = "days_closed", columnDefinition = "text[]")
    private String[] daysClosed;


    // Getters and Setters
    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getLocation() { return location; }
    public void setLocation(String location) { this.location = location; }
    public LocalTime getOpening() { return opening; }
    public void setOpening(LocalTime opening) { this.opening = opening; }
    public LocalTime getClosing() { return closing; }
    public void setClosing(LocalTime closing) { this.closing = closing; }
    public String[] getDaysOpen() { return daysOpen; }
    public void setDaysOpen(String[] daysOpen) { this.daysOpen = daysOpen; }
    public String[] getDaysClosed() { return daysClosed; }
    public void setDaysClosed(String[] daysClosed) { this.daysClosed = daysClosed; }
}

