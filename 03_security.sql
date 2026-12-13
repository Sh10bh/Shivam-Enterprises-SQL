-- Row Level Security: enforced by the database, not only the app

alter table public.addresses enable row level security;
alter table public.categories enable row level security;
alter table public.order_items enable row level security;
alter table public.orders enable row level security;
alter table public.product_images enable row level security;
alter table public.products enable row level security;
alter table public.profiles enable row level security;
alter table public.store_settings enable row level security;

create policy "own addresses add" on public.addresses
  for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "own addresses read" on public.addresses
  for select to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "own addresses edit" on public.addresses
  for update to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id))
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "own addresses delete" on public.addresses
  for delete to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "admin manage categories" on public.categories
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "read categories" on public.categories
  for select to anon, authenticated
  using (true);

create policy "own items read" on public.order_items
  for select to authenticated
  using ((EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND ((o.user_id = ( SELECT auth.uid() AS uid)) OR public.is_admin())))));

create policy "admin update orders" on public.orders
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "own orders read" on public.orders
  for select to authenticated
  using (((( SELECT auth.uid() AS uid) = user_id) OR public.is_admin()));

create policy "read images of active products" on public.product_images
  for select to anon, authenticated
  using ((EXISTS ( SELECT 1
   FROM products p
  WHERE ((p.id = product_images.product_id) AND p.is_active))));

create policy "admin manage images" on public.product_images
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "read active products" on public.products
  for select to anon, authenticated
  using (is_active);

create policy "admin manage products" on public.products
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "read own profile" on public.profiles
  for select to authenticated
  using ((( SELECT auth.uid() AS uid) = id));

create policy "update own profile" on public.profiles
  for update to authenticated
  using ((( SELECT auth.uid() AS uid) = id))
  with check ((( SELECT auth.uid() AS uid) = id));

create policy "admin edit settings" on public.store_settings
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create policy "read settings" on public.store_settings
  for select to anon, authenticated
  using (true);

-- RLS limits rows, not columns: stop users changing their own role
revoke update on public.profiles from anon, authenticated;
grant update (full_name, phone) on public.profiles to authenticated;
