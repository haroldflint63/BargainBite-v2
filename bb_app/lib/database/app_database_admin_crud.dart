import 'package:postgres/postgres.dart';
import '../models/model_admin.dart';

class AppDatabaseAdminCrud {
  final PostgreSQLConnection connection;

  AppDatabaseAdminCrud(this.connection);

  Future<void> insertAdmin(Admin admin) async {
    await connection.query('''
      INSERT INTO public.admin (username, email, password, created_at)
      VALUES (@username, @email, @password, @createdAt)
    ''', substitutionValues: {
      'username': admin.username,
      'email': admin.email,
      'password': admin.password,
      'createdAt': admin.createdAt.toIso8601String(),
    });
  }

  Future<void> updateAdmin(Admin admin) async {
    if (admin.id == null) {
      throw ArgumentError('Admin id is required for update');
    }
    await connection.query('''
      UPDATE public.admin
      SET username = @username,
          email = @email,
          password = @password,
          created_at = @createdAt
      WHERE admin_id = @id
    ''', substitutionValues: {
      'username': admin.username,
      'email': admin.email,
      'password': admin.password,
      'createdAt': admin.createdAt.toIso8601String(),
      'id': admin.id,
    });
  }

  Future<void> deleteAdmin(int id) async {
    await connection.query('DELETE FROM public.admin WHERE admin_id = @id',
        substitutionValues: {'id': id});
  }

  Future<Admin?> getAdminById(int id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT admin_id, username, email, password, created_at FROM public.admin WHERE admin_id = @id',
      substitutionValues: {'id': id},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': row[0],
      'username': row[1],
      'email': row[2],
      'password': row[3],
      'createdAt': row[4].toString(),
    };
    return Admin.fromJson(json);
  }

  Future<Admin?> getAdminByUsernameAndPassword(
      String username, String password) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT admin_id, username, email, password, created_at FROM public.admin WHERE username = @username AND password = @password',
      substitutionValues: {'username': username, 'password': password},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': row[0],
      'username': row[1],
      'email': row[2],
      'password': row[3],
      'createdAt': row[4].toString(),
    };
    return Admin.fromJson(json);
  }

  Future<List<Admin>> getAllAdmins() async {
    List<List<dynamic>> results = await connection.query(
      'SELECT admin_id, username, email, password, created_at FROM public.admin',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'id': row[0],
        'username': row[1],
        'email': row[2],
        'password': row[3],
        'createdAt': row[4].toString(),
      };
      return Admin.fromJson(json);
    }).toList();
  }
}
