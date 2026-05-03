# BargainBite Database Setup

## Populating the Database with Food Items

This guide will help you populate your BargainBite database with real food items from CSUN campus locations.

### Prerequisites

- PostgreSQL installed on your system
- Database `local_BB` already created
- Database connection details:
  - Host: `192.168.1.125`
  - Port: `5432`
  - Database: `local_BB`
  - User: `postgres`
  - Password: `tiredspider`

### Method 1: Using the Shell Script (Recommended)

```bash
cd /Users/harold/BargainBite-6-1
./run_population_script.sh
```

### Method 2: Using psql Command Directly

```bash
PGPASSWORD=YOUR_DB_PASSWORD psql -h YOUR_DB_HOST -p 5432 -U YOUR_DB_USERNAME -d YOUR_DB_NAME -f populate_food_items.sql
```

### Method 3: Using a Database Client

If you have a database client (like DBeaver, pgAdmin, or TablePlus):

1. Connect to your database using the credentials above
2. Open the file `populate_food_items.sql`
3. Execute the SQL script

## What Gets Added

The script adds:

### 🍔 Food Items (30+ items)
- **Burgers**: Classic Burger, Veggie Burger, Bacon Cheeseburger, Chicken Burger
- **Pizza**: Cheese, Pepperoni, Veggie slices
- **Mexican**: Burritos, Tacos, Burrito Bowls
- **Sandwiches**: Turkey, BLT, Wraps
- **Salads**: Caesar, Garden, Chicken, Greek
- **Breakfast**: Breakfast Burrito, Pancakes, Egg Sandwiches
- **Sides**: French Fries, Sweet Potato Fries, Onion Rings
- **Drinks**: Fountain Soda, Iced Coffee, Juice, Water
- **Desserts**: Cookies, Brownies, Fruit

### 🏪 Food Stores (6 locations)
- The Arbor Grill
- Sierra Center
- Freudian Sip
- El Pollo Loco
- The Arbor Market
- Subway

### 💰 Prices & Availability
Each food item is linked to stores with realistic prices ranging from $1.29 to $8.99.

## Verifying the Data

After running the script, you can verify the data was inserted:

```sql
SELECT f.name as food_item, fs.name as store, sfi.price, sfi.available
FROM store_food_item sfi
JOIN food_item f ON sfi.food_id = f.id
JOIN food_store fs ON sfi.store_id = fs.id
ORDER BY fs.name, f.name
LIMIT 20;
```

## Using the App

After populating the database:

1. Open the BargainBite app
2. Go to the **Search** tab
3. Search for items like:
   - "burger"
   - "pizza"
   - "burrito"
   - "salad"
   - "coffee"

You should now see real food items with prices from multiple campus locations!

## Troubleshooting

### Connection Error
If you get a connection error, verify:
- PostgreSQL is running
- The database exists
- Your IP address hasn't changed
- Credentials are correct

### Permission Error
```bash
chmod +x run_population_script.sh
```

### Duplicate Key Errors
The script uses `ON CONFLICT DO NOTHING` to safely handle existing data. If items already exist, they won't be duplicated.

## Notes

- All prices include tax
- Nutritional information is approximate
- Items marked as `available = true` by default
- Real CSUN campus coordinates are used for each location
