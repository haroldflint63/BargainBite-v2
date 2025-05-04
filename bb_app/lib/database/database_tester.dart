import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? connection;

  AppDatabase() {
    connection = PostgreSQLConnection(
      // for external device like mobile phone use domain.com or
      // your computer machine IP address (i.e,192.168.0.1,etc)
      // when using AVD add this IP 10.0.2.2 if ping 10.0.2.2 works in AVD
      // AVD = Android Virtual Device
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

Future<void> main() async {
  AppDatabase db = AppDatabase();
  bool result = await db.testConnection();
  if (result) {
    print('Database connection test succeeded.');
  } else {
    print('Database connection test failed.');
  }
}
