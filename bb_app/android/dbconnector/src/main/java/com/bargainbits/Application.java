package com.bargainbits;

// Spring Boot main application class to bootstrap the backend REST API service
// This class was added to create the Spring Boot application context and start the server

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class Application {
    public static void main(String[] args) {
        SpringApplication.run(Application.class, args);
    }
}
