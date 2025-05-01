Backend Connection Setup and Usage

This folder contains the backend Java Spring Boot application and related files to connect the backend PostgreSQL database to the Flutter frontend.
This folder is currently my best guess as personal machince can't use it's maven or java sdks

Files:

1. Application.java
   - The main Spring Boot application class.
   - Bootstraps and runs the backend REST API service.

2. backend_database_connection.java
   - Provides a utility method to connect to the PostgreSQL database using JDBC.
   - Used by the REST controllers to access the database.

3. ItemController.java
   - A REST controller exposing the /items endpoint.
   - Uses backend_database_connection to query the database and return a list of item names.

4. pom.xml
   - Maven build configuration file.
   - Includes dependencies for Spring Boot, Spring Web, Spring Data JPA, and PostgreSQL driver.

How to Run:

1. Ensure PostgreSQL database is running and accessible with the credentials in backend_database_connection.java.

2. Build and run the backend service:
   - Navigate to this folder in a terminal.
   - Run the command: mvn spring-boot:run
   - This will start the backend REST API service on port 8080 by default.

3. The backend service exposes REST endpoints (e.g., http://localhost:8080/items).

Flutter Frontend Integration:

- The Flutter app calls the backend API using the special IP 10.0.2.2 to access the host machine from the Android emulator.
- The backend_service.dart file contains the BackendService class that calls the /items endpoint.
- The dashboard_page.dart file is updated to fetch and display the items from the backend.

Testing:

- Run the backend service as described above.
- Run the Flutter app in the Android emulator.
- The dashboard page will display the list of items fetched from the backend.

This setup enables the Flutter frontend to communicate with the Java backend service and access the PostgreSQL database.
