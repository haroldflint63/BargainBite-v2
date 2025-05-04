/*import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? connection;

  AppDatabase() {
    connection = (connection == null || connection!.isClosed == true
        ? PostgreSQLConnection(
            // for external device like mobile phone use domain.com or
            // your computer machine IP address (i.e,192.168.0.1,etc)
            // when using AVD add this IP 10.0.2.2
            '192.168.1.125.',
            5432,
            'local_BB',
            username: 'postgres',
            password: 'tiredspider',
            timeoutInSeconds: 30,
            queryTimeoutInSeconds: 30,
            timeZone: 'UTC',
            useSSL: false,
            isUnixSocket: false,
          )
        : connection);

    fetchDataFuture = [];
  }

  // Fetch Data Section
  List<dynamic> fetchDataFuture = [];
}*/

import 'package:postgres/postgres.dart';

class AppDatabase {
  PostgreSQLConnection? _connection;

  AppDatabase() {
    _connection = _getConnection();
  }

  PostgreSQLConnection _getConnection() {
    if (_connection == null || _connection!.isClosed) {
      return PostgreSQLConnection(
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
    return _connection!;
  }

  // Fetch Data Section
  List<dynamic> _fetchDataFuture = [];

  Future<void> init() async {
    _connection ??= _getConnection();
  }
}
