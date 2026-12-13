-- Tables, constraints and indexes (PostgreSQL on Supabase; auth.users is provided by Supabase)

create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text,
  phone       text,
  role        text not null default 'customer' check (role in ('customer','admin')),
  created_at  timestamptz not null default now()
);

create table public.categories (
  id          bigint generated always as identity primary key,
  name        text not null,
  slug        text not null unique,
  parent_id   bigint references public.categories(id) on delete set null,
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now()
);

create table public.products (
  id           bigint generated always as identity primary key,
  name         text not null,
  slug         text not null unique,
  category_id  bigint references public.categories(id) on delete set null,
  brand        text,
  unit         text,
  description  text,
  price        numeric check (price is null or price >= 0),
  gst_percent  numeric check (gst_percent is null or gst_percent >= 0),
  hsn          text,
  stock_qty    integer not null default 0 check (stock_qty >= 0),
  is_active    boolean not null default false,
  source_name  text unique,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  check (not is_active or price is not null)   -- nothing goes on sale without a price
);

create table public.product_images (
  id          bigint generated always as identity primary key,
  product_id  bigint not null references public.products(id) on delete cascade,
  url         text not null,
  alt         text,
  sort_order  integer not null default 0
);

create table public.addresses (
  id          bigint generated always as identity primary key,
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  full_name   text not null,
  phone       text not null check (phone ~ '^[6-9][0-9]{9}$'),
  house       text not null,
  street      text not null,
  landmark    text,
  pincode     text not null check (pincode ~ '^[0-9]{6}$'),
  city        text not null default 'Bhopal',
  lat         double precision not null check (lat between -90 and 90),
  lng         double precision not null check (lng between -180 and 180),
  created_at  timestamptz not null default now()
);

create table public.store_settings (
  id                   integer primary key default 1 check (id = 1),  -- single-row table
  delivery_fee         numeric not null default 40 check (delivery_fee >= 0),
  free_delivery_above  numeric,
  min_order            numeric not null default 0
);

-- Delivery address is copied into the order, so later edits don't rewrite history
create table public.orders (
  id             bigint generated always as identity primary key,
  user_id        uuid not null references auth.users(id) on delete restrict,
  status         text not null default 'pending_payment'
                 check (status in ('pending_payment','paid','confirmed','out_for_delivery','delivered','cancelled')),
  subtotal       numeric not null,
  delivery_fee   numeric not null,
  total          numeric not null,
  ship_name      text not null,
  ship_phone     text not null,
  ship_house     text not null,
  ship_street    text not null,
  ship_landmark  text,
  ship_pincode   text not null,
  ship_city      text not null,
  ship_lat       double precision not null,
  ship_lng       double precision not null,
  payment_ref    text,
  paid_at        timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

-- Name and price are copied at purchase time for the same reason
create table public.order_items (
  id           bigint generated always as identity primary key,
  order_id     bigint not null references public.orders(id) on delete cascade,
  product_id   bigint references public.products(id) on delete set null,
  name         text not null,
  unit_price   numeric not null,
  gst_percent  numeric,
  qty          integer not null check (qty > 0)
);

create index addresses_user_id_idx         on public.addresses (user_id);
create index orders_user_id_idx            on public.orders (user_id);
create index order_items_order_id_idx      on public.order_items (order_id);
create index product_images_product_id_idx on public.product_images (product_id);
create index products_category_id_idx      on public.products (category_id);
