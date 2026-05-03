-- BargainBite Database Population Script
-- This script populates the database with real food items from CSUN campus locations

-- First, ensure we have food stores (if not already present)
INSERT INTO food_store (name, address, latitude, longitude) VALUES
('The Arbor Grill', 'CSUN Campus, University Student Union', 34.241235, -118.529778),
('Sierra Center', 'CSUN Campus, Sierra Hall', 34.23907, -118.53124),
('Freudian Sip', 'CSUN Campus, Oviatt Library', 34.24021, -118.52930),
('El Pollo Loco', 'CSUN Campus, Southwest Addition', 34.23957, -118.52704),
('The Arbor Market', 'CSUN Campus, University Student Union', 34.241235, -118.529778),
('Subway', 'CSUN Campus, CSUN Bookstore', 34.2374, -118.5279)
ON CONFLICT (name) DO NOTHING;

-- Insert real food items with nutritional information
INSERT INTO food_item (name, calories, protein, fat, carbohydrates, description) VALUES
-- Burgers
('Classic Burger', 650, 28, 35, 48, 'Juicy beef patty with lettuce, tomato, and special sauce'),
('Veggie Burger', 420, 18, 15, 52, 'Plant-based patty with fresh vegetables'),
('Bacon Cheeseburger', 780, 32, 45, 52, 'Double beef patty with bacon and cheese'),
('Chicken Burger', 580, 35, 24, 48, 'Grilled chicken breast with lettuce and mayo'),

-- Pizza
('Cheese Pizza Slice', 285, 12, 10, 36, 'Classic cheese pizza slice'),
('Pepperoni Pizza Slice', 310, 13, 13, 35, 'Pepperoni pizza slice'),
('Veggie Pizza Slice', 270, 11, 9, 38, 'Vegetable lovers pizza slice'),

-- Mexican Food
('Chicken Burrito', 580, 32, 18, 68, 'Grilled chicken with rice, beans, and salsa'),
('Carne Asada Burrito', 620, 35, 22, 65, 'Grilled steak burrito with fresh ingredients'),
('Chicken Burrito Bowl', 480, 30, 14, 58, 'Burrito bowl with chicken, rice, and beans'),
('Chicken Taco', 170, 12, 7, 18, 'Soft taco with grilled chicken'),
('Fish Taco', 190, 10, 9, 20, 'Battered fish with cabbage slaw'),

-- Sandwiches
('Turkey Sandwich', 420, 28, 12, 48, 'Fresh turkey with lettuce and tomato'),
('BLT Sandwich', 460, 18, 24, 42, 'Bacon, lettuce, and tomato classic'),
('Veggie Wrap', 380, 12, 14, 52, 'Fresh vegetables in a whole wheat wrap'),
('Chicken Caesar Wrap', 520, 32, 22, 48, 'Grilled chicken with Caesar dressing'),

-- Salads
('Caesar Salad', 350, 14, 24, 22, 'Romaine lettuce with Caesar dressing and croutons'),
('Garden Salad', 180, 8, 8, 24, 'Mixed greens with vegetables'),
('Chicken Salad', 420, 32, 18, 28, 'Grilled chicken over mixed greens'),
('Greek Salad', 320, 12, 22, 18, 'Feta cheese, olives, and vegetables'),

-- Sides
('French Fries', 380, 5, 18, 48, 'Crispy golden fries'),
('Sweet Potato Fries', 360, 4, 16, 52, 'Sweet and crispy fries'),
('Onion Rings', 410, 6, 22, 48, 'Crispy battered onion rings'),
('Side Salad', 120, 3, 6, 14, 'Small fresh salad'),

-- Drinks
('Fountain Soda', 150, 0, 0, 39, 'Soft drink - various flavors'),
('Iced Coffee', 120, 2, 3, 20, 'Cold brew coffee with ice'),
('Fresh Juice', 110, 1, 0, 28, 'Freshly squeezed orange juice'),
('Bottled Water', 0, 0, 0, 0, 'Refreshing water'),

-- Breakfast Items
('Breakfast Burrito', 520, 24, 26, 48, 'Eggs, cheese, and potatoes wrapped'),
('Pancakes', 420, 10, 8, 78, 'Stack of fluffy pancakes'),
('Egg & Cheese Sandwich', 380, 18, 16, 38, 'Scrambled eggs with cheese on bread'),

-- Desserts
('Chocolate Chip Cookie', 220, 3, 10, 32, 'Fresh baked cookie'),
('Brownie', 280, 4, 14, 38, 'Rich chocolate brownie'),
('Fruit Cup', 80, 1, 0, 20, 'Fresh seasonal fruit')
ON CONFLICT (name) DO NOTHING;

-- Link food items to stores with prices and availability
-- The Arbor Grill (Burgers, Fries, Drinks)
INSERT INTO store_food_item (store_id, food_id, price, available) 
SELECT 
    (SELECT id FROM food_store WHERE name = 'The Arbor Grill'),
    f.id,
    CASE 
        WHEN f.name = 'Classic Burger' THEN 5.99
        WHEN f.name = 'Veggie Burger' THEN 6.49
        WHEN f.name = 'Bacon Cheeseburger' THEN 7.99
        WHEN f.name = 'Chicken Burger' THEN 6.99
        WHEN f.name = 'French Fries' THEN 2.99
        WHEN f.name = 'Sweet Potato Fries' THEN 3.49
        WHEN f.name = 'Onion Rings' THEN 3.99
        WHEN f.name = 'Fountain Soda' THEN 1.99
        WHEN f.name = 'Iced Coffee' THEN 2.49
    END,
    true
FROM food_item f
WHERE f.name IN ('Classic Burger', 'Veggie Burger', 'Bacon Cheeseburger', 'Chicken Burger', 
                 'French Fries', 'Sweet Potato Fries', 'Onion Rings', 'Fountain Soda', 'Iced Coffee')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- Sierra Center (Mexican Food)
INSERT INTO store_food_item (store_id, food_id, price, available)
SELECT 
    (SELECT id FROM food_store WHERE name = 'Sierra Center'),
    f.id,
    CASE 
        WHEN f.name = 'Chicken Burrito' THEN 7.99
        WHEN f.name = 'Carne Asada Burrito' THEN 8.99
        WHEN f.name = 'Chicken Burrito Bowl' THEN 7.49
        WHEN f.name = 'Chicken Taco' THEN 3.25
        WHEN f.name = 'Fish Taco' THEN 3.75
        WHEN f.name = 'French Fries' THEN 2.49
        WHEN f.name = 'Fountain Soda' THEN 1.99
    END,
    true
FROM food_item f
WHERE f.name IN ('Chicken Burrito', 'Carne Asada Burrito', 'Chicken Burrito Bowl', 
                 'Chicken Taco', 'Fish Taco', 'French Fries', 'Fountain Soda')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- Freudian Sip (Salads, Sandwiches, Coffee)
INSERT INTO store_food_item (store_id, food_id, price, available)
SELECT 
    (SELECT id FROM food_store WHERE name = 'Freudian Sip'),
    f.id,
    CASE 
        WHEN f.name = 'Caesar Salad' THEN 6.99
        WHEN f.name = 'Garden Salad' THEN 5.49
        WHEN f.name = 'Chicken Salad' THEN 7.99
        WHEN f.name = 'Greek Salad' THEN 7.49
        WHEN f.name = 'Turkey Sandwich' THEN 6.49
        WHEN f.name = 'BLT Sandwich' THEN 5.99
        WHEN f.name = 'Veggie Wrap' THEN 5.49
        WHEN f.name = 'Chicken Caesar Wrap' THEN 6.99
        WHEN f.name = 'Iced Coffee' THEN 3.49
        WHEN f.name = 'Fresh Juice' THEN 3.99
        WHEN f.name = 'Bottled Water' THEN 1.49
    END,
    true
FROM food_item f
WHERE f.name IN ('Caesar Salad', 'Garden Salad', 'Chicken Salad', 'Greek Salad',
                 'Turkey Sandwich', 'BLT Sandwich', 'Veggie Wrap', 'Chicken Caesar Wrap',
                 'Iced Coffee', 'Fresh Juice', 'Bottled Water')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- El Pollo Loco (Chicken, Mexican)
INSERT INTO store_food_item (store_id, food_id, price, available)
SELECT 
    (SELECT id FROM food_store WHERE name = 'El Pollo Loco'),
    f.id,
    CASE 
        WHEN f.name = 'Chicken Burrito Bowl' THEN 8.99
        WHEN f.name = 'Chicken Taco' THEN 2.99
        WHEN f.name = 'Chicken Salad' THEN 7.49
        WHEN f.name = 'French Fries' THEN 2.99
        WHEN f.name = 'Fountain Soda' THEN 1.99
        WHEN f.name = 'Side Salad' THEN 2.49
    END,
    true
FROM food_item f
WHERE f.name IN ('Chicken Burrito Bowl', 'Chicken Taco', 'Chicken Salad', 
                 'French Fries', 'Fountain Soda', 'Side Salad')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- The Arbor Market (Pizza, Breakfast, Snacks)
INSERT INTO store_food_item (store_id, food_id, price, available)
SELECT 
    (SELECT id FROM food_store WHERE name = 'The Arbor Market'),
    f.id,
    CASE 
        WHEN f.name = 'Cheese Pizza Slice' THEN 3.49
        WHEN f.name = 'Pepperoni Pizza Slice' THEN 3.99
        WHEN f.name = 'Veggie Pizza Slice' THEN 3.99
        WHEN f.name = 'Breakfast Burrito' THEN 4.99
        WHEN f.name = 'Pancakes' THEN 5.49
        WHEN f.name = 'Egg & Cheese Sandwich' THEN 4.49
        WHEN f.name = 'Chocolate Chip Cookie' THEN 1.99
        WHEN f.name = 'Brownie' THEN 2.49
        WHEN f.name = 'Fruit Cup' THEN 3.49
        WHEN f.name = 'Fountain Soda' THEN 1.99
        WHEN f.name = 'Bottled Water' THEN 1.29
    END,
    true
FROM food_item f
WHERE f.name IN ('Cheese Pizza Slice', 'Pepperoni Pizza Slice', 'Veggie Pizza Slice',
                 'Breakfast Burrito', 'Pancakes', 'Egg & Cheese Sandwich',
                 'Chocolate Chip Cookie', 'Brownie', 'Fruit Cup',
                 'Fountain Soda', 'Bottled Water')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- Subway (Sandwiches, Salads)
INSERT INTO store_food_item (store_id, food_id, price, available)
SELECT 
    (SELECT id FROM food_store WHERE name = 'Subway'),
    f.id,
    CASE 
        WHEN f.name = 'Turkey Sandwich' THEN 6.99
        WHEN f.name = 'Veggie Wrap' THEN 5.99
        WHEN f.name = 'Chicken Caesar Wrap' THEN 7.49
        WHEN f.name = 'Garden Salad' THEN 5.99
        WHEN f.name = 'Chicken Salad' THEN 7.99
        WHEN f.name = 'Chocolate Chip Cookie' THEN 1.29
        WHEN f.name = 'Fountain Soda' THEN 1.99
        WHEN f.name = 'Bottled Water' THEN 1.49
    END,
    true
FROM food_item f
WHERE f.name IN ('Turkey Sandwich', 'Veggie Wrap', 'Chicken Caesar Wrap',
                 'Garden Salad', 'Chicken Salad', 'Chocolate Chip Cookie',
                 'Fountain Soda', 'Bottled Water')
ON CONFLICT (store_id, food_id) DO UPDATE SET price = EXCLUDED.price, available = EXCLUDED.available;

-- Verification query to check inserted data
-- SELECT f.name as food_item, fs.name as store, sfi.price, sfi.available
-- FROM store_food_item sfi
-- JOIN food_item f ON sfi.food_id = f.id
-- JOIN food_store fs ON sfi.store_id = fs.id
-- ORDER BY fs.name, f.name;
