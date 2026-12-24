import 'package:postgres/postgres.dart';

import 'app_database_admin_crud.dart';
import 'app_database_fooditem_crud.dart';
import 'app_database_foodstore_crud.dart';
import 'app_database_pricesubmission_crud.dart';
import 'app_database_storefooditem_crud.dart';
import 'app_database_user_crud.dart';

import '../models/model_admin.dart';
import '../models/model_food_item.dart';
import '../models/model_foodstore.dart';
import '../models/model_pricesubmission.dart';
import '../models/model_user.dart';
import '../models/model_storefooditem.dart';
import '../models/model_storefooditemid.dart';

class DatabaseTesterExtended {
  final PostgreSQLConnection connection;
  late final AppDatabaseAdminCrud adminCrud;
  late final AppDatabaseFoodItemCrud foodItemCrud;
  late final AppDatabaseFoodStoreCrud foodStoreCrud;
  late final AppDatabasePriceSubmissionCrud priceSubmissionCrud;
  late final AppDatabaseStoreFoodItemCrud storeFoodItemCrud;
  late final AppDatabaseUserCrud userCrud;

  DatabaseTesterExtended(this.connection) {
    adminCrud = AppDatabaseAdminCrud(connection);
    foodItemCrud = AppDatabaseFoodItemCrud(connection);
    foodStoreCrud = AppDatabaseFoodStoreCrud(connection);
    priceSubmissionCrud = AppDatabasePriceSubmissionCrud(connection);
    storeFoodItemCrud = AppDatabaseStoreFoodItemCrud(connection);
    userCrud = AppDatabaseUserCrud(connection);
  }

  Future<void> resetSequences() async {
    // Reset sequence for users table
    await connection.query(
        "SELECT setval('users_user_id_seq', (SELECT COALESCE(MAX(user_id), 0) FROM users));");
    // Reset sequence for food_items table
    await connection.query(
        "SELECT setval('food_items_food_id_seq', (SELECT COALESCE(MAX(food_id), 0) FROM food_items));");
    // Reset sequence for food_stores table
    await connection.query(
        "SELECT setval('food_stores_store_id_seq', (SELECT COALESCE(MAX(store_id), 0) FROM food_stores));");
    // Reset sequence for price_submissions table
    await connection.query(
        "SELECT setval('price_submissions_submission_id_seq', (SELECT COALESCE(MAX(submission_id), 0) FROM price_submissions));");
    print('Sequences reset to max values in tables');
  }

  Future<void> insertAdmin() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final admin = Admin(
      username: 'testuser$timestamp',
      email: 'testuser$timestamp@example.com',
      password: 'password123',
      createdAt: DateTime.now(),
    );
    await adminCrud.insertAdmin(admin);
    print('Inserted Admin entry');
  }

  Future<void> insertUser() async {
    await resetSequences();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final user = User(
      username: 'testuser$timestamp',
      email: 'testuser$timestamp@example.com',
      password: 'password123',
      createdAt: DateTime.now(),
    );
    await userCrud.insertUser(user);
    print('Inserted User entry');
  }

  Future<void> insertFoodItem() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final foodItem = FoodItem(
      id: null,
      name: 'Test Food Item $timestamp',
      description: 'A test food item description',
      createdAt: DateTime.now(),
      calories: 100,
      carbohydrates: 20,
      fat: 5,
      isVegan: true,
      protein: 10.5,
      ingredientsList: 'Ingredient1, Ingredient2',
      nutrition: 'Nutrition info',
    );
    await foodItemCrud.insertFoodItem(foodItem);
    print('Inserted FoodItem entry');
  }

  Future<void> insertFoodStore() async {
    final foodStore = FoodStore(
      name: 'Test Food Store',
      location: '123 Test St',
      opening: '08:00:00',
      closing: '22:00:00',
      daysOpen: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      daysClosed: ['Saturday', 'Sunday'],
    );
    await foodStoreCrud.insertFoodStore(foodStore);
    print('Inserted FoodStore entry');
  }

  Future<void> insertPriceSubmission() async {
    final priceSubmission = PriceSubmission(
      id: null,
      food: FoodItem(id: 1, name: 'Test Food Item'),
      store: FoodStore(id: 1, name: 'Test Food Store'),
      submittedPrice: 9.99,
      comment: 'Test price submission',
      submittedAt: DateTime.now(),
      status: 'pending',
      reviewedBy: null,
      reviewedAt: null,
      reviewComment: null,
      submittedBy: 'tester',
    );
    await priceSubmissionCrud.insertPriceSubmission(priceSubmission);
    print('Inserted PriceSubmission entry');
  }

  Future<void> readFirst3Admins() async {
    final results = await connection.query(
      'SELECT admin_id, username, email, password, created_at FROM public.admin LIMIT 3',
    );
    print('First 3 Admins:');
    for (final row in results) {
      print({
        'id': row[0] ?? 'null',
        'username': row[1] ?? 'null',
        'email': row[2] ?? 'null',
        'password': row[3] ?? 'null',
        'createdAt': row[4]?.toString() ?? 'null',
      });
    }
  }

  Future<void> readFirst3Users() async {
    final results = await connection.query(
      'SELECT user_id, username, email, password, created_at FROM public.users LIMIT 3',
    );
    print('First 3 Users:');
    for (final row in results) {
      print({
        'id': row[0] ?? 'null',
        'username': row[1] ?? 'null',
        'email': row[2] ?? 'null',
        'password': row[3] ?? 'null',
        'createdAt': row[4]?.toString() ?? 'null',
      });
    }
  }

  Future<void> readFirst3FoodItems() async {
    final results = await connection.query(
      'SELECT food_id, name, description, created_at, calories, carbohydrates, fat, is_vegan, protein, ingredients_list, nutrition FROM public.food_items LIMIT 3',
    );
    print('First 3 FoodItems:');
    for (final row in results) {
      print({
        'id': row[0] ?? 'null',
        'name': row[1] ?? 'null',
        'description': row[2] ?? 'null',
        'createdAt': row[3]?.toString() ?? 'null',
        'calories': row[4] ?? 'null',
        'carbohydrates': row[5] ?? 'null',
        'fat': row[6] ?? 'null',
        'isVegan': row[7] ?? 'null',
        'protein': row[8] ?? 'null',
        'ingredientsList': row[9] ?? 'null',
        'nutrition': row[10] ?? 'null',
      });
    }
  }

  Future<void> readFirst3FoodStores() async {
    final results = await connection.query(
      'SELECT store_id, name, location, opening, closing, days_open, days_closed FROM public.food_stores LIMIT 3',
    );
    print('First 3 FoodStores:');
    for (final row in results) {
      print({
        'id': row[0] ?? 'null',
        'name': row[1] ?? 'null',
        'location': row[2] ?? 'null',
        'opening': row[3]?.toString() ?? 'null',
        'closing': row[4]?.toString() ?? 'null',
        'daysOpen': row[5] != null ? List<String>.from(row[5]) : 'null',
        'daysClosed': row[6] != null ? List<String>.from(row[6]) : 'null',
      });
    }
  }

  Future<void> readFirst3PriceSubmissions() async {
    final results = await connection.query(
      'SELECT submission_id, food_id, store_id, submitted_price, comment, submitted_at, status, reviewed_by, reviewed_at, review_comment, submitted_by FROM public.price_submissions LIMIT 3',
    );
    print('First 3 PriceSubmissions:');
    for (final row in results) {
      print({
        'id': row[0] ?? 'null',
        'foodId': row[1] ?? 'null',
        'storeId': row[2] ?? 'null',
        'submittedPrice': row[3] ?? 'null',
        'comment': row[4] ?? 'null',
        'submittedAt': row[5]?.toString() ?? 'null',
        'status': row[6] ?? 'null',
        'reviewedBy': row[7] ?? 'null',
        'reviewedAt': row[8]?.toString() ?? 'null',
        'reviewComment': row[9] ?? 'null',
        'submittedBy': row[10] ?? 'null',
      });
    }
  }

  Future<void> runAllReads() async {
    await readFirst3Admins();
    await readFirst3Users();
    await readFirst3FoodItems();
    await readFirst3FoodStores();
    await readFirst3PriceSubmissions();
    await readFirst3StoreFoodItems();
  }

  Future<void> insertStoreFoodItem() async {
    final storeFoodItem = StoreFoodItem(
      id: StoreFoodItemId(1, 1),
      store: FoodStore(id: 1, name: 'Test Food Store'),
      food: FoodItem(id: 1, name: 'Test Food Item'),
      price: 5.99,
      quantity: 10,
      available: true,
    );
    await storeFoodItemCrud.insertStoreFoodItem(storeFoodItem);
    print('Inserted StoreFoodItem entry');
  }

  Future<void> readFirst3StoreFoodItems() async {
    final results = await connection.query(
      'SELECT store_id, food_id, price, quantity, available FROM public.store_food_items LIMIT 3',
    );
    print('First 3 StoreFoodItems:');
    for (final row in results) {
      print({
        'storeId': row[0] ?? 'null',
        'foodId': row[1] ?? 'null',
        'price': row[2] ?? 'null',
        'quantity': row[3] ?? 'null',
        'available': row[4] ?? 'null',
      });
    }
  }
}

Future<void> main() async {
  // TODO: Replace with your database credentials
  final connection = PostgreSQLConnection(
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

  try {
    await connection.open();
    final tester = DatabaseTesterExtended(connection);
    //--Insert functions are prone to sync errors which can be resolved with Queries.
    await tester.insertAdmin();
    await tester.insertUser();
    await tester.insertFoodItem();
    await tester.insertFoodStore();
    await tester.insertPriceSubmission();
    await tester.insertStoreFoodItem();
    await tester.runAllReads();
  } catch (e) {
    print('Error running database tests: $e');
  } finally {
    await connection.close();
  }
}
