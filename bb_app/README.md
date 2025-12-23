# BargainBite 🍎💰

**Find the best food deals around you and save on your grocery bills.**

BargainBite is a mobile application that helps users discover local food prices, compare deals across different stores, and make informed purchasing decisions. Whether you're looking for fresh produce, groceries, or prepared meals, BargainBite empowers you to save money while shopping smart.

## ✨ Features

- **Real-time Price Search**: Search for food items and view prices across multiple stores
- **Interactive Map**: View store locations on an interactive map with detailed information
- **Price Comparison**: Compare prices for the same item across different stores
- **User Dashboard**: Track your activity, savings, and favorite stores
- **Admin Dashboard**: Manage inventory, pricing, and price submissions
- **Price Submission**: Submit price updates to help keep the community informed
- **Nutritional Information**: View nutritional details for food items
- **Stock Status**: Check real-time stock availability at different locations

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.6.0 or higher
- Dart SDK
- Android Studio / VS Code with Flutter extensions
- PostgreSQL database (for backend connectivity)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/Chavez-N/BargainBite-6.git
   cd BargainBite-6/bb_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure database connection**
   
   Update the database credentials in the following files:
   - `lib/login_page.dart`
   - `lib/search_page.dart`
   - `lib/signup_page.dart`
   
   Replace with your PostgreSQL connection details:
   ```dart
   PostgreSQLConnection(
     'your-host',
     5432,
     'your-database-name',
     username: 'your-username',
     password: 'your-password',
   );
   ```

4. **Run the application**
   ```bash
   flutter run
   ```

## 📁 Project Structure

```
bb_app/
├── lib/
│   ├── main.dart                          # Application entry point
│   ├── login_page.dart                    # User authentication
│   ├── signup_page.dart                   # New user registration
│   ├── dashboard_page.dart                # User dashboard
│   ├── admin_dashboard_page.dart          # Admin dashboard
│   ├── search_page.dart                   # Food item search
│   ├── map_page.dart                      # Store location map
│   ├── submit_change_page.dart            # Price submission
│   ├── database/                          # Database CRUD operations
│   │   ├── app_database.dart
│   │   ├── app_database_user_crud.dart
│   │   ├── app_database_admin_crud.dart
│   │   ├── app_database_fooditem_crud.dart
│   │   ├── app_database_foodstore_crud.dart
│   │   ├── app_database_storefooditem_crud.dart
│   │   └── app_database_pricesubmission_crud.dart
│   └── models/                            # Data models
│       ├── model_user.dart
│       ├── model_admin.dart
│       ├── model_foodItem.dart
│       ├── model_foodstore.dart
│       ├── model_storefooditem.dart
│       └── model_pricesubmission.dart
├── test/                                  # Unit tests
├── pubspec.yaml                           # Project dependencies
└── README.md                              # This file
```

## 🎨 Design

BargainBite uses a modern Material Design 3 interface with a consistent green color scheme:
- Primary Color: Sea Green (#2E8B57)
- Secondary Color: Teal (#4CB0AF)
- Tertiary Color: Steel Blue (#3A6EA5)

## 🤝 Contributing

We welcome contributions to BargainBite! Here's how you can help:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/amazing-feature
   ```
3. **Commit your changes**
   ```bash
   git commit -m 'Add some amazing feature'
   ```
4. **Push to the branch**
   ```bash
   git push origin feature/amazing-feature
   ```
5. **Open a Pull Request**

### Coding Guidelines

- Follow Flutter best practices and style guide
- Use meaningful variable and function names
- Add comments for complex logic
- Write tests for new features
- Ensure all tests pass before submitting PR

## 📝 License

This project is part of an academic initiative. Please contact the repository owner for licensing information.

## 👥 Authors

- **Chavez-N** - [GitHub Profile](https://github.com/Chavez-N)

## 🙏 Acknowledgments

- CSUN Computer Science Department
- Flutter Community
- Google Maps Platform
- PostgreSQL Community

---

**Happy Savings with BargainBite! 🛒💚**
