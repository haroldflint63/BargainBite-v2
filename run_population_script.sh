#!/bin/bash

# Script to populate the BargainBite database with food items
# Make sure you have PostgreSQL installed and the database is running

# TODO: Update these with your database credentials
DB_HOST="YOUR_DB_HOST"
DB_PORT="5432"
DB_NAME="YOUR_DB_NAME"
DB_USER="YOUR_DB_USERNAME"
DB_PASSWORD="YOUR_DB_PASSWORD"

echo "Populating BargainBite database with food items..."
echo "Database: $DB_NAME on $DB_HOST:$DB_PORT"

# Run the SQL script
PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -f populate_food_items.sql

if [ $? -eq 0 ]; then
    echo "✅ Database populated successfully!"
    echo ""
    echo "You can now search for these items in the app:"
    echo "  - Burgers (Classic, Veggie, Bacon Cheeseburger, Chicken)"
    echo "  - Pizza Slices (Cheese, Pepperoni, Veggie)"
    echo "  - Mexican Food (Burritos, Tacos, Bowls)"
    echo "  - Sandwiches & Wraps"
    echo "  - Salads (Caesar, Garden, Chicken, Greek)"
    echo "  - Breakfast Items"
    echo "  - Sides & Drinks"
else
    echo "❌ Error populating database. Please check the error messages above."
    exit 1
fi
