-- Made-up demo rows, not the shop's real catalogue or prices
insert into public.store_settings (id, delivery_fee, free_delivery_above, min_order)
values (1, 40, 500, 0);

insert into public.categories (name, slug, sort_order)
values ('Pens', 'pens', 1), ('Notebooks', 'notebooks', 2), ('Art Supplies', 'art-supplies', 3);

insert into public.products (name, slug, category_id, price, stock_qty, is_active)
select v.name, v.slug, c.id, v.price, v.stock, true
from (values
  ('Blue Ball Pen',       'blue-ball-pen',     'pens',          10, 200),
  ('Black Gel Pen',       'black-gel-pen',     'pens',          20, 120),
  ('Ruled Notebook A4',   'ruled-notebook-a4', 'notebooks',     60,  80),
  ('Spiral Notebook A5',  'spiral-notebook-a5','notebooks',     45,   4),
  ('Sketch Pens (12)',    'sketch-pens-12',    'art-supplies',  90,  30),
  ('Water Colour Set',    'water-colour-set',  'art-supplies', 150,   0)
) as v(name, slug, cat, price, stock)
join public.categories c on c.slug = v.cat;
