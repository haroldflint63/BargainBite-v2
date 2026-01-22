import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? connection;

  AppDatabase() {
    // TODO: Replace with your database credentials
    connection = PostgreSQLConnection(
      'YOUR_DB_HOST',
      5432,
      'YOUR_DB_NAME',
      username: 'YOUR_DB_USERNAME',
      password: 'YOUR_DB_PASSWORD',
      timeoutInSeconds: 30,
      queryTimeoutInSeconds: 30,
      timeZone: 'UTC',
      useSSL: false,
      isUnixSocket: false,
    );
  }

  Future<bool> testConnection() async {
    try {
      await connection!.open();
      bool isOpen = !connection!.isClosed;
      await connection!.close();
      return isOpen;
    } catch (e) {
      print('Connection test failed: $e');
      return false;
    }
  }
}
