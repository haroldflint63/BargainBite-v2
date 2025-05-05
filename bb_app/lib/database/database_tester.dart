import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? connection;

  AppDatabase() {
    connection = PostgreSQLConnection(
      '192.168.1.125',
      5432,
      'local_BB',
      username: 'postgres',
      password: 'tiredspider',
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
