-- Functions and triggers

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end; $function$;

CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$function$;

CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin new.updated_at = now(); return new; end; $function$;

CREATE OR REPLACE FUNCTION public.place_order(p_address_id bigint, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := auth.uid();
  v_addr public.addresses%rowtype;
  v_set public.store_settings%rowtype;
  v_prod public.products%rowtype;
  v_subtotal numeric(10,2) := 0;
  v_fee numeric(10,2);
  v_order bigint;
  r record;
begin
  if v_uid is null then raise exception 'Please sign in'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Your cart is empty';
  end if;
  select * into v_addr from public.addresses where id = p_address_id and user_id = v_uid;
  if not found then raise exception 'Address not found'; end if;
  if v_addr.pincode not like '462%' then raise exception 'We deliver only within Bhopal'; end if;
  select * into v_set from public.store_settings where id = 1;

  for r in
    select e->>'slug' as slug, sum((e->>'qty')::int) as qty
    from jsonb_array_elements(p_items) e group by 1
  loop
    if r.qty < 1 or r.qty > 100 then raise exception 'Invalid quantity'; end if;
    select * into v_prod from public.products
      where slug = r.slug and is_active and price is not null for share;
    if not found then raise exception 'An item in your cart is no longer available'; end if;
    if v_prod.stock_qty < r.qty then raise exception 'Not enough stock for %', v_prod.name; end if;
    v_subtotal := v_subtotal + v_prod.price * r.qty;
  end loop;

  if v_subtotal < v_set.min_order then
    raise exception 'Minimum order is Rs %', v_set.min_order;
  end if;
  v_fee := case when v_set.free_delivery_above is not null
                 and v_subtotal >= v_set.free_delivery_above
                then 0 else v_set.delivery_fee end;

  insert into public.orders (user_id, subtotal, delivery_fee, total, ship_name, ship_phone,
    ship_house, ship_street, ship_landmark, ship_pincode, ship_city, ship_lat, ship_lng)
  values (v_uid, v_subtotal, v_fee, v_subtotal + v_fee, v_addr.full_name, v_addr.phone,
    v_addr.house, v_addr.street, v_addr.landmark, v_addr.pincode, v_addr.city, v_addr.lat, v_addr.lng)
  returning id into v_order;

  for r in
    select e->>'slug' as slug, sum((e->>'qty')::int) as qty
    from jsonb_array_elements(p_items) e group by 1
  loop
    select * into v_prod from public.products where slug = r.slug;
    insert into public.order_items (order_id, product_id, name, unit_price, gst_percent, qty)
    values (v_order, v_prod.id, v_prod.name, v_prod.price, v_prod.gst_percent, r.qty);
  end loop;

  return jsonb_build_object('order_id', v_order, 'total', v_subtotal + v_fee);
end; $function$;

CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
CREATE TRIGGER orders_updated_at BEFORE UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER products_updated_at BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
