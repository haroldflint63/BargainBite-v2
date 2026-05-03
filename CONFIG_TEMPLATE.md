# BargainBite Configuration Guide

This file contains all the configuration values you need to set up before running the app.

## ⚠️ IMPORTANT: Do NOT commit actual credentials to version control

## 🗺️ Google Maps API Key

You need a Google Maps API key to use the map features.

### How to Get a Google Maps API Key:

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select an existing one
3. Enable these APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
4. Go to "Credentials" → "Create Credentials" → "API Key"
5. Copy your API key

### Where to Add It:

**For iOS** - [bb_app/ios/Runner/AppDelegate.swift](bb_app/ios/Runner/AppDelegate.swift):
```swift
GMSServices.provideAPIKey("YOUR_ACTUAL_API_KEY_HERE")
```

**For Android** - [bb_app/android/app/src/main/AndroidManifest.xml](bb_app/android/app/src/main/AndroidManifest.xml):
```xml
<meta-data android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_ACTUAL_API_KEY_HERE"/>
```

---

## 🗄️ Database Configuration

You need a PostgreSQL database to store food items and user data.

### Database Requirements:
- PostgreSQL 12 or higher
- Network accessible from your development machine

### Configuration Values:

| Setting | Placeholder | Your Value |
|---------|-------------|------------|
| Host | `YOUR_DB_HOST` | e.g., `localhost` or `192.168.1.100` |
| Port | `5432` | Usually `5432` |
| Database Name | `YOUR_DB_NAME` | e.g., `bargainbite_db` |
| Username | `YOUR_DB_USERNAME` | e.g., `postgres` |
| Password | `YOUR_DB_PASSWORD` | Your secure password |

### Where to Update Database Config:

Replace placeholders in these files:

1. **[bb_app/lib/database/app_database.dart](bb_app/lib/database/app_database.dart)**
   - Lines 7-11 (first connection)
   - Lines 30-34 (second connection)

2. **[bb_app/lib/search_page.dart](bb_app/lib/search_page.dart)**
   - Lines 165-171

3. **[bb_app/lib/login_page.dart](bb_app/lib/login_page.dart)**
   - Lines 36-42

4. **[bb_app/lib/database/database_tester_connection.dart](bb_app/lib/database/database_tester_connection.dart)**
   - Lines 7-16

5. **[bb_app/lib/database/database_tester.dart](bb_app/lib/database/database_tester.dart)**
   - Lines 6-11

6. **[bb_app/lib/database/database_tester_extended_complex.dart](bb_app/lib/database/database_tester_extended_complex.dart)**
   - Lines 261-266

### Database Population Script:

Update [run_population_script.sh](run_population_script.sh) with your credentials:
```bash
DB_HOST="your_host"
DB_PORT="5432"
DB_NAME="your_database"
DB_USER="your_username"
DB_PASSWORD="your_password"
```

Then run:
```bash
chmod +x run_population_script.sh
./run_population_script.sh
```

---

## 🔒 Security Best Practices

### For Development:
- Use environment variables for sensitive data
- Add a `.env` file to store credentials (add `.env` to `.gitignore`)
- Never commit actual API keys or passwords to version control

### For Production:
- Use secure secret management (AWS Secrets Manager, Azure Key Vault, etc.)
- Rotate credentials regularly
- Use SSL/TLS for database connections
- Set `useSSL: true` in PostgreSQL connection

---

## ✅ Verification Checklist

Before running the app, verify:

- [ ] Google Maps API key added to iOS `AppDelegate.swift`
- [ ] Google Maps API key added to Android `AndroidManifest.xml`
- [ ] Database credentials updated in all Dart files
- [ ] PostgreSQL server is running and accessible
- [ ] Database schema is created (see `Database Schema` file)
- [ ] Sample data populated (run SQL script)
- [ ] Network connectivity between app and database verified

---

## 🚀 Quick Start After Configuration

1. **Start PostgreSQL server**
2. **Populate database**:
   ```bash
   ./run_population_script.sh
   ```
3. **Run the app**:
   ```bash
   cd bb_app
   flutter run
   ```

---

## 🆘 Troubleshooting

### "Map not showing"
- Verify API key is correctly added
- Check that Maps SDK is enabled in Google Cloud Console
- Rebuild the app after adding API key

### "Cannot connect to database"
- Check network connectivity
- Verify PostgreSQL is running: `pg_isready -h YOUR_HOST`
- Test credentials: `psql -h YOUR_HOST -U YOUR_USER -d YOUR_DB`
- Check firewall rules allow port 5432

### "No food items showing"
- Verify database was populated
- Check database connection in app logs
- Sample data is shown even without database (15 items)

---

## 📝 Notes

- The app will show 15 sample food items even without database connection
- Database connection enables full functionality (user login, price submissions, etc.)
- All food item data is open and non-copyrighted (sample menu items)
- CSUN campus locations are publicly available information

