-- 1. Active and in-stock products per category (keeps empty categories)
select c.name,
       count(p.id) filter (where p.is_active)                     as active_products,
       count(p.id) filter (where p.is_active and p.stock_qty > 0) as in_stock
from categories c
left join products p on p.category_id = c.id
group by c.id, c.name, c.sort_order
order by c.sort_order;

-- 2. Product search
select p.name, p.price, c.name as category
from products p
left join categories c on c.id = p.category_id
where p.is_active and p.name ilike '%pen%'
order by p.name
limit 20;

-- 3. Low stock
select name, stock_qty
from products
where is_active and stock_qty < 5
order by stock_qty, name;

-- 4. Order history with items
select o.id, o.status, o.total, o.created_at,
       json_agg(json_build_object('item', i.name, 'qty', i.qty, 'price', i.unit_price) order by i.id) as items
from orders o
join order_items i on i.order_id = o.id
group by o.id
order by o.created_at desc;

-- 5. Daily revenue with running total (IST)
with daily as (
  select (paid_at at time zone 'Asia/Kolkata')::date as day, sum(total) as revenue
  from orders
  where paid_at is not null and status <> 'cancelled'
  group by 1
)
select day, revenue, sum(revenue) over (order by day) as running_total
from daily
order by day;

-- 6. Top 3 sellers in each category
with sales as (
  select p.category_id, p.name, sum(i.qty) as units
  from order_items i
  join orders o   on o.id = i.order_id and o.status <> 'cancelled'
  join products p on p.id = i.product_id
  group by p.category_id, p.id, p.name
), ranked as (
  select *, dense_rank() over (partition by category_id order by units desc) as rnk
  from sales
)
select c.name as category, r.name as product, r.units
from ranked r
join categories c on c.id = r.category_id
where r.rnk <= 3
order by c.name, r.rnk;

-- 7. Products never ordered
select p.name
from products p
where p.is_active
  and not exists (select 1 from order_items i where i.product_id = p.id)
order by p.name;
