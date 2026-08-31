-- ============================================================
-- ShopWave — Supabase Initial Schema
-- Run this in: Supabase Dashboard → SQL Editor
-- ============================================================

-- ── 1. profiles table (linked to auth.users) ─────────────
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  name        text not null default '',
  email       text not null default '',
  created_at  timestamptz not null default now()
);

-- Automatically create profile when a new user signs up
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ── 2. products table ───────────────────────────────────
create table if not exists public.products (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  description text not null default '',
  price       numeric(10,2) not null check (price >= 0),
  stock       int not null default 10 check (stock >= 0),
  image_url   text not null default '',
  category    text not null default '',
  created_at  timestamptz not null default now()
);

-- ── 3. orders table ────────────────────────────────────
create table if not exists public.orders (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  status      text not null default 'pending'
                check (status in ('pending','processing','shipped','delivered','cancelled')),
  total       numeric(10,2) not null check (total >= 0),
  created_at  timestamptz not null default now()
);

-- ── 4. order_items table ───────────────────────────────
create table if not exists public.order_items (
  id                uuid primary key default gen_random_uuid(),
  order_id          uuid not null references public.orders(id) on delete cascade,
  product_id        uuid references public.products(id) on delete set null,
  product_name      text not null,
  quantity          int  not null check (quantity > 0),
  price_at_purchase numeric(10,2) not null check (price_at_purchase >= 0)
);

-- ── 5. Row Level Security (RLS) ──────────────────────────

-- profiles
alter table public.profiles enable row level security;
create policy "Users can view own profile"
  on public.profiles for select using (auth.uid() = id);
create policy "Users can update own profile"
  on public.profiles for update using (auth.uid() = id);

-- products — public read, write restricted to service role
alter table public.products enable row level security;
create policy "Anyone can view products"
  on public.products for select using (true);

-- orders — user restricted policies
alter table public.orders enable row level security;
create policy "Users can view own orders"
  on public.orders for select using (auth.uid() = user_id);
create policy "Users can insert own orders"
  on public.orders for insert with check (auth.uid() = user_id);
create policy "Users can update own orders"
  on public.orders for update using (auth.uid() = user_id);
create policy "Users can delete own orders"
  on public.orders for delete using (auth.uid() = user_id);

-- order_items — order owner access policies
alter table public.order_items enable row level security;
create policy "Users can view own order items"
  on public.order_items for select
  using (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and orders.user_id = auth.uid()
    )
  );
create policy "Users can insert own order items"
  on public.order_items for insert
  with check (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and orders.user_id = auth.uid()
    )
  );
create policy "Users can update own order items"
  on public.order_items for update
  using (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and orders.user_id = auth.uid()
    )
  );
create policy "Users can delete own order items"
  on public.order_items for delete
  using (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and orders.user_id = auth.uid()
    )
  );

-- ── 6. Atomic, Secure, and Stock-Validated Order Function (RPC) ─────
create or replace function public.place_order(p_items jsonb)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_order_id uuid;
  v_total numeric(10,2) := 0;
  v_item jsonb;
  v_product_id uuid;
  v_quantity int;
  v_price numeric(10,2);
  v_stock int;
  v_name text;
begin
  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'Cart items cannot be empty';
  end if;

  -- 1. Calculate server-side total price and validate stock availability
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_product_id := (v_item->>'product_id')::uuid;
    v_quantity := (v_item->>'quantity')::int;

    if v_quantity is null or v_quantity <= 0 then
      raise exception 'Invalid quantity';
    end if;

    select name, price, stock into v_name, v_price, v_stock
    from public.products
    where id = v_product_id;

    if v_price is null then
      raise exception 'Product not found: %', v_product_id;
    end if;

    if v_stock < v_quantity then
      raise exception 'Insufficient stock for product "%" (Available: %, Requested: %)', v_name, v_stock, v_quantity;
    end if;

    v_total := v_total + (v_price * v_quantity);
  end loop;

  -- 2. Create order record
  insert into public.orders (user_id, total)
  values (auth.uid(), v_total)
  returning id into v_order_id;

  -- 3. Decrement stock and insert order items using authoritative product details
  for v_item in select * from jsonb_array_elements(p_items) loop
    v_product_id := (v_item->>'product_id')::uuid;
    v_quantity := (v_item->>'quantity')::int;

    update public.products
    set stock = stock - v_quantity
    where id = v_product_id;

    insert into public.order_items (order_id, product_id, product_name, quantity, price_at_purchase)
    select
      v_order_id,
      p.id,
      p.name,
      v_quantity,
      p.price
    from public.products p
    where p.id = v_product_id;
  end loop;

  return v_order_id;
end;
$$;

-- ── 7. Sample product data  ──────────────────
insert into public.products (name, description, price, stock, image_url, category) values
  ('Wireless Headphones', 'Premium noise-cancelling headphones', 149.99, 15, 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400', 'Electronics'),
  ('Running Shoes', 'Lightweight performance running shoes', 89.99, 25, 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=400', 'Sports'),
  ('Coffee Maker', 'Programmable 12-cup coffee maker', 59.99, 8, 'https://images.unsplash.com/photo-1510017803434-a899398421b3?w=400', 'Kitchen'),
  ('Leather Wallet', 'Slim minimalist genuine leather wallet', 34.99, 30, 'https://images.unsplash.com/photo-1627123424574-724758594e93?w=400', 'Accessories'),
  ('Yoga Mat', 'Non-slip eco-friendly yoga mat', 45.00, 3, 'https://images.unsplash.com/photo-1545205597-3d9d02c29597?w=400', 'Sports'),
  ('Desk Lamp', 'LED adjustable desk lamp with USB port', 29.99, 0, 'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=400', 'Home')
on conflict do nothing;
