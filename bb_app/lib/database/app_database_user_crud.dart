import 'package:postgres/postgres.dart';
import '../models/model_user.dart';

class AppDatabaseUserCrud {
  final PostgreSQLConnection connection;

  AppDatabaseUserCrud(this.connection);

  Future<void> insertUser(User user) async {
    await connection.query('''
      INSERT INTO public.users (username, email, password, created_at)
      VALUES (@username, @email, @password, @createdAt)
    ''', substitutionValues: {
      'username': user.username,
      'email': user.email,
      'password': user.password,
      'createdAt': user.createdAt.toIso8601String(),
    });
  }

  Future<void> updateUser(User user) async {
    if (user.id == null) {
      throw ArgumentError('User id is required for update');
    }
    await connection.query('''
      UPDATE public.users
      SET username = @username,
          email = @email,
          password = @password,
          created_at = @createdAt
      WHERE user_id = @id
    ''', substitutionValues: {
      'username': user.username,
      'email': user.email,
      'password': user.password,
      'createdAt': user.createdAt.toIso8601String(),
      'id': user.id,
    });
  }

  Future<void> deleteUser(int id) async {
    await connection.query('DELETE FROM public.users WHERE user_id = @id',
        substitutionValues: {'id': id});
  }

  Future<User?> getUserById(int id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT user_id, username, email, password, created_at FROM public.users WHERE user_id = @id',
      substitutionValues: {'id': id},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'user_id': row[0],
      'username': row[1],
      'email': row[2],
      'password': row[3],
      'created_at': row[4]?.toString(),
    };
    return User.fromJson(json);
  }

  Future<User?> getUserByUsernameAndPassword(
      String username, String password) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT user_id, username, email, password, created_at FROM public.users WHERE username = @username AND password = @password',
      substitutionValues: {'username': username, 'password': password},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'user_id': row[0],
      'username': row[1],
      'email': row[2],
      'password': row[3],
      'created_at': row[4]?.toString(),
    };
    return User.fromJson(json);
  }

  Future<List<User>> getAllUsers() async {
    List<List<dynamic>> results = await connection.query(
      'SELECT user_id, username, email, password, created_at FROM public.users',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'user_id': row[0],
        'username': row[1],
        'email': row[2],
        'password': row[3],
        'created_at': row[4]?.toString(),
      };
      return User.fromJson(json);
    }).toList();
  }
}
