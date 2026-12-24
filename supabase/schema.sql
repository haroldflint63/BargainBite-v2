-- BargainBite schema. Run once in the Supabase SQL editor.
-- Every table has row-level security: deals are read-only to clients, and
-- users can only touch their own schedule and meal logs.

create table if not exists deals (
  id            text primary key,
  name          text not null,
  store_id      text not null,
  price         numeric not null check (price > 0),
  regular_price numeric,
  calories      int,
  protein       int,
  emoji         text,
  image_url     text,
  badges        text[] not null default '{}',
  ai_reasoning  text,
  created_at    timestamptz not null default now()
);

create table if not exists user_classes (
  id         text not null,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  label      text not null,
  day        int not null check (day between 0 and 6),
  start_hour int not null,
  end_hour   int not null check (end_hour > start_hour),
  location   text not null,
  primary key (user_id, id)
);

create table if not exists meal_logs (
  id             bigint generated always as identity primary key,
  user_id        uuid not null default auth.uid() references auth.users(id) on delete cascade,
  venue_id       text,
  deal_id        text,
  spent          numeric not null check (spent >= 0),
  dining_dollars boolean not null default false,
  logged_at      timestamptz not null default now()
);

alter table deals        enable row level security;
alter table user_classes enable row level security;
alter table meal_logs    enable row level security;

drop policy if exists "deals are public" on deals;
create policy "deals are public" on deals
  for select using (true);

drop policy if exists "own classes" on user_classes;
create policy "own classes" on user_classes
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own meal logs" on meal_logs;
create policy "own meal logs" on meal_logs
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

insert into deals
  (id, name, store_id, price, regular_price, calories, protein, emoji, badges, ai_reasoning)
values
  ('mercado_burrito', 'Bean & Rice Burrito',   'matador_mercado',    4.25, 5.50,  720, 22, '🌯', '{cheapestNearby,bestValue}', 'Cheapest hot meal in the list.'),
  ('mercado_eggs',    'Breakfast Eggs Plate',  'matador_mercado',    3.95, null,  540, 28, '🍳', '{highProtein,cheapestNearby}', '28g protein for under $4.'),
  ('usu_rice_bowl',   'Teriyaki Chicken Bowl', 'usu_food_court',     8.50, 10.50, 780, 42, '🍱', '{highProtein,bestValue}', '42g protein in one bowl.'),
  ('freudian_drip',   'Drip Coffee 16 oz',     'freudian_sip',       2.25, 3.10,    5,  0, '☕', '{cheapestNearby}', 'Cheapest caffeine in the list.'),
  ('geronimos_taco',  'Two-Taco Plate',        'geronimos',          6.95, null,  680, 32, '🌮', '{bestValue,highProtein}', 'Two tacos with rice and beans.'),
  ('arbor_burger',    'Matador Burger Combo',  'arbor_grill',        9.25, 11.50, 980, 36, '🍔', '{bulkDeal}', 'Combo includes fries and a drink.'),
  ('sierra_yogurt',   'Greek Yogurt Cup',      'sierra_marketplace', 2.79, null,  150, 17, '🥛', '{highProtein,bestValue}', '17g protein for $2.79.'),
  ('sierra_banana',   'Banana',                'sierra_marketplace', 0.59, null,  105,  1, '🍌', '{cheapestNearby}', 'Cheapest fruit in the list.')
on conflict (id) do nothing;
