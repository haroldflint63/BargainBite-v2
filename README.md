Overview

BargainBite is a mobile application designed to help college students discover affordable food options on or near their campus. By leveraging crowdsourced data and user-friendly filters, BargainBite-6 empowers students to make informed decisions about where to eat, saving money and reducing food insecurity.

Features

Real-Time Food Deals: Display the latest food deals available in the user's area.

Search and Filter Options: Allow users to filter deals based on price, proximity, and cuisine type.

User Contributions: Enable users to add and rate deals, fostering a collaborative and reliable platform.

Map Integration: Provide a visual map for users to locate food deals with directions.

Favorites: Allow users to save their favorite deals for future reference.

Technology Stack

Frontend: React Native for cross-platform compatibility (iOS and Android).

Backend: Java with Spring Boot for API handling and business logic.

Database: Azure SQL Database for secure and scalable data storage.

Cloud Integration: Azure App Service for hosting the backend and Azure Functions for serverless processing.

Maps Integration: Azure Maps API for location and navigation.

Installation

Prerequisites

Java Development Kit (JDK) installed on your system.

Azure account with access to Azure SQL Database and App Service.

API keys for Azure Maps.

Steps

Clone the repository:

git clone https://github.com/your-repo/BargainBite-6.git

Navigate to the project directory:

cd BargainBite-6

Set up environment variables:

Create an application.properties file in the src/main/resources directory.

Add the following:

spring.datasource.url=your_azure_sql_database_url
spring.datasource.username=your_username
spring.datasource.password=your_password
azure.maps.api.key=your_azure_maps_api_key
server.port=8080

Build the backend application:

./mvnw clean package

Deploy the application to Azure App Service:

Follow Azure's documentation to deploy a Spring Boot application to Azure App Service.

Start the backend locally (optional):

java -jar target/bargainbite-6-0.0.1-SNAPSHOT.jar

Set up the frontend environment (React Native) and integrate it with the backend.

Contribution Guidelines

We welcome contributions from the community! To contribute:

Fork the repository.

Create a new branch for your feature or fix:

git checkout -b feature-name

Commit your changes and push to your branch:

git commit -m "Add your message here"
git push origin feature-name

Open a pull request detailing your changes.

License

This project is licensed under the MIT License. See the LICENSE file for more details.

