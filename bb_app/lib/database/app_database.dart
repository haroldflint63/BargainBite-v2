import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? _connection;

  AppDatabase() {
    _connection = _getConnection();
  }

  PostgreSQLConnection get connection {
    if (_connection == null || _connection!.isClosed) {
      // TODO: Replace with your database credentials
      _connection = PostgreSQLConnection(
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
    return _connection!;
  }

  PostgreSQLConnection _getConnection() {
    if (_connection == null || _connection!.isClosed) {
      // TODO: Replace with your database credentials
      return PostgreSQLConnection(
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
    return _connection!;
  }

  // Open the database connection
  Future<void> open() async {
    _connection ??= _getConnection();
    if (_connection!.isClosed) {
      try {
        await _connection!.open();
        print('Database connection established successfully.');
      } catch (e) {
        print('Failed to establish database connection: \$e');
        rethrow;
      }
    }
  }

  // Close the database connection
  Future<void> close() async {
    if (_connection != null && !_connection!.isClosed) {
      await _connection!.close();
    }
  }

  Future<void> init() async {
    _connection ??= _getConnection();
  }
}
