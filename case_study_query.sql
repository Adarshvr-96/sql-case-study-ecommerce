create database case_study;
alter DATABASE case_study to ecommerce_casestudy

drop table if exists customers;

create table customers (
    customer_id INT PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL,
    city TEXT NOT NULL,
    signup_date TIMESTAMP NOT NULL
);


drop table if exists orders;

create table orders (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date TIMESTAMP NOT NULL,
    order_status TEXT NOT NULL,

    constraint fk_customer
        foreign key (customer_id)
        references customers (customer_id)
);

drop table if exists products;
create table products (
    product_id INT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category TEXT NOT NULL,
    price FLOAT8 NOT NULL,
    in_stock INT NOT NULL
);

drop table if exists orders_item;
create table orders_item (
    order_item_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price FLOAT8 NOT NULL,

    CONSTRAINT fk_order
        FOREIGN KEY (order_id)
        REFERENCES orders (order_id),

    CONSTRAINT fk_product
        FOREIGN KEY (product_id)
        REFERENCES products (product_id)
);

drop table if exists payments;
CREATE TABLE payments (
    payment_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    payment_date TIMESTAMP NOT NULL,
    amount FLOAT8 NOT NULL,
    payment_method TEXT NOT NULL,

    CONSTRAINT fk_payment_order
        FOREIGN KEY (order_id)
        REFERENCES orders (order_id)
);


Select * from customers
Select * from products
Select * from orders_item
Select * from orders
Select * from payments

--/---------------------------------------------------------------------------/--

Q1 -- What is the total revenue from all orders?

Select sum(unit_price) as total_revenue
from orders_item

Q2 -- How many total orders were placed?

select 
count(distinct order_id) as total_orders
from orders

Q3 -- What are the top 5 products by revenue?

Select p.product_name, sum(oi.unit_price) as revenue 
from products p 
join orders_item oi 
on p.product_id = oi.product_id
group by p.product_name
order by revenue desc limit 5

Q4 -- What is the average order value (AOV)?

Select 
sum(unit_price) / count(distinct order_id) as AOV
from orders_item

Q5 -- How many unique customers placed orders, and how many were ordered more than one?

select  
count(distinct customer_id) as total_unique_customers,
count(*) - count(distinct customer_id) as repeated_customers
from (
      select customer_id, count(order_id) as total_orders
	  from orders
	  group by customer_id 
	  having count(order_id) > 1
) as repeated

Q6 -- What is the monthly trend of total revenue?

SELECT 
    DATE_TRUNC('month', o.order_date) AS month,
    SUM(oi.unit_price) AS monthly_revenue
FROM orders o
JOIN orders_item oi ON o.order_id = oi.order_id
GROUP BY month
ORDER BY month;


Q7 -- What is the payment method distribution in percentage?

Select 
payment_method, count(*) as total_payments,
ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM payments
GROUP BY payment_method;

Q8 -- Who are the top 5 customers by total spend?

Select c.customer_id, c.first_name, sum(oi.unit_price) as total_spend
from customers c
join orders o
on o.customer_id = c.customer_id
join orders_item oi
on o.order_id = oi.order_id 
group by c.customer_id
order by total_spend desc
limit 5

Q9 -- What are the most frequently ordered 5 products?

SELECT 
    p.product_name,
    COUNT(*) AS order_count
FROM orders_item oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_name
ORDER BY order_count DESC
LIMIT 5;


Q10 -- How many orders fall into each order status?

Select distinct order_status from orders

Select 
    order_status,
    count(*) as total_orders
from orders
group by order_status;


Q11 --What is the daily number of orders in the last 30 days?

Select order_date::date AS date,
count(*) as orders
from orders
where order_date >= current_date - interval '30 days'
group by date
order by date;

Q12 --List customers who haven’t placed an order in the last 6 months.

select c.customer_id, c.first_name
from customers c
left join orders o on c.customer_id = o.customer_id 
group by c.customer_id 
having max(o.order_date) < current_date - INTERVAL '6 months' or max(o.order_date) is null
order by c.customer_id;

Q13 --What is the average number of items per order?

Select avg(quantity) as avg_items_per_order
from (
select order_id, quantity
from orders_item 
group by order_id, quantity
order by quantity desc
) as order_items_count;

select * from orders_item

Q14 --Which product category has the highest number of orders?

Select p.category, count(oi.order_item_id) total_orders
from products p
join orders_item oi on p.product_id = oi.product_id
group by p.category
order by total_orders desc
limit 1

Q15 --Which day of the week sees the highest number of orders?

Select TO_CHAR(order_date, 'Day') as Day_of_the_week, count(*) as total_orders
from orders
group by Day_of_the_week
order by total_orders desc
limit 1

Q16 --Find the month with the highest total revenue.

Select TO_CHAR(o.order_date, 'month') as month_, 
sum(oi.unit_price) as revenue
from orders o
join orders_item oi on o.order_id = oi.order_id
group by month_
order by revenue desc
limit 1

Q17 --What are the 5 most cancelled products?

Select distinct order_status from orders


Select p.product_name, count(*) as count_of_cancell
from products p 
join orders_item oi on p.product_id = oi.product_id
join orders o on oi.order_id = o.order_id 
where order_status = 'Cancelled'
group by p.product_name
order by count_of_cancell desc
limit 1

Q18 --What is the average delivery time (delivered_date - order_date)?

Select 
    avg(delivered_date - order_date) as avg_delivery_days
from orders
where delivered_date is not null;

Q19 --What is the cancellation rate by month?

Select DATE_TRUNC('month', order_date) as month,
count(*) filter(where order_status = 'Cancelled')*100.0/count(*) as cancellation_rate
from orders
group by month
order by cancellation_rate desc 

Q20 --Percentage of customers who made only one purchase

WITH order_counts AS (
    SELECT customer_id, COUNT(*) AS order_count
    FROM orders
    GROUP BY customer_id
)
SELECT 
    COUNT(*) FILTER (WHERE order_count = 1) * 100.0 / COUNT(*) AS one_time_customer_pct
FROM order_counts;

Q21 --Find customers whose total spend is above the overall average spend.

Select customer_id, total_spend
from (
      select o.customer_id,
	  sum(oi.unit_price) as total_spend
	  from orders o
	  join orders_item oi on oi.order_id = o.order_id
	  group by o.customer_id
) as customer_spend
where total_spend > (
      select avg(total_spend)
	  from(
      select
	  o.customer_id, 
	  sum(oi.unit_price) as total_spend
	  from orders o
	  join orders_item oi ON o.order_id = oi.order_id
      group by o.customer_id
) as avg_spend
) order by total_spend desc;

Q22 --List products that were never ordered.

Select product_id, product_name
from products 
where product_id not in(
      select product_id 
	  from orders_item
)

Q23 --Find customers who placed the highest number of orders in a single month.

Select customer_id, order_month, order_count
from (
     select
      customer_id, 
	  DATE_TRUNC('month', order_date) as order_month,
	  count(*) as order_count,
	  rank() over(order by count(*) desc) as rnk
	  from orders
	  group by customer_id, order_month
) as monthly_orders
where rnk = 1;

Q24 --Which orders contain more than 3 items?

Select order_id
from orders
group by order_id
having count(*) > 3

Q25 --Find the average order value by product category.

Select 
  p.category, 
  avg(oi.unit_price) as AOV_Cat
from products p
join orders_item oi on oi.product_id = p.product_id
group by p.category
order by AOV_Cat Desc

Q26 --Which customers spent more than the top 10% of all customers?

With customer_spend as (
  Select o.customer_id, sum(oi.unit_price) as total_spent
from orders o
  join orders_item oi on o.order_id = oi.order_id
  group by o.customer_id
)
select *
from customer_spend
where total_spent > (
    select percentile_cont(0.9) within group (order by total_spent)
    from customer_spend
);
 
Q27 --List customers who placed an order but didn’t make a payment (if data has such cases).

Select distinct o.customer_id
from orders o
left join payments p on o.order_id = p.order_id
where p.order_id is null;

Q28 --Find products that were ordered in every month of the last 6 months.

---find last 6 month
---product ordered in last 6 months

with months as(
Select 
    distinct DATE_TRUNC('month', order_date) as order_month
    from orders
    where order_date >= current_date - INTERVAL '6 months'
),
product_month as(
select 
    oi.product_id,
    DATE_TRUNC('month', o.order_date) as order_month
	from orders_item oi 
	join orders o on o.order_id = oi.order_id 
	where o.order_date >= current_date - INTERVAL '6 months'
	group by oi.product_id, order_month
)
Select p.product_id, p.product_name
  from products p 
  join product_month pm 
  on p.product_id = pm.product_id
  group by p.product_id, p.product_name
  having count(distinct pm.order_month) = (select count(*) from months);

Q29 --Find the average number of days between a customer's first and last order.

Select 
   avg(last_order - first_order) as avg_day_diff
   from (
   select customer_id,
          min(order_date) as first_order,
		  max(order_date) as last_order
	from orders 
	group by customer_id 
	having count(*) > 1
   ) as order_diff

Q30 --Find products whose revenue is below the average revenue of their category.
--products revenue
--avg revenue of category

with product_rev as(
select 
    p.product_id, 
	p.product_name,
	p.category,
	sum(oi.unit_price) as total_revenue
from products p
    join orders_item oi 
	on p.product_id = oi.product_id
group by 
      p.product_id, 
	  p.product_name,
	  p.category
),
avg_rev_cat as(
select 
      category,
	  avg(total_revenue) as avg_rev_cat
from product_rev
     group by category
)
Select pr.product_id, 
       pr.product_name,
	   pr.category,
	   pr.total_revenue
from product_rev pr
join avg_rev_cat ca on ca.category = pr.category
where pr.total_revenue < ca.avg_rev_cat

Q31 --Use a CTE to find the first purchase date of each customer.

with purchase_date as (
     select customer_id, 
	        min(order_date) as first_order_date
	from orders 
	group by customer_id
	order by customer_id
)
select c.first_name,
	   p.customer_id,
       p.first_order_date
from purchase_date p
 join customers c 
  on c.customer_id = p.customer_id
group by p.customer_id, c.first_name, p.first_order_date
order by p.customer_id asc

Q32 --Use a CTE to find the lifetime value (LTV) of each customer.

WITH customer_ltv AS (
    SELECT 
        o.customer_id,
        SUM(oi.unit_price) AS total_spent
    FROM orders o
    JOIN orders_item oi ON o.order_id = oi.order_id
    GROUP BY o.customer_id
)
SELECT c.first_name, cl.total_spent AS lifetime_value
FROM customer_ltv cl
JOIN customers c ON cl.customer_id = c.customer_id
ORDER BY lifetime_value DESC;

Q33 --Use a CTE to rank customers based on order frequency.

with total_orders as (
     select 
	    customer_id, 
		count(*) as order_count 
	 from orders 
	 group by customer_id
)
select 
     c.first_name, 
	 t.order_count,
rank() over(order by t.order_count desc) as customer_rank 
from total_orders t
join customers c  
     on c.customer_id = t.customer_id

Q34 --Use a CTE to find top 3 products by monthly revenue.

with monthly_rev as (
     select 
	       oi.product_id,
	       sum(oi.unit_price) as rev,
	       DATE_TRUNC('month', o.order_date) as order_month
		from orders_item oi
		join orders o
		     on o.order_id = oi.order_id
	group by order_month, oi.product_id
),
ranked_products as (
       select 
	         mr.*,
			 rank() over (partition by order_month order by rev desc) as rnk
		from monthly_rev mr
)
select 
     p.product_name, 
	 r.order_month,
	 r.rev
from ranked_products r 
     join products p 
	      on p.product_id = r.product_id 
		where rnk <= 3
	order by r.order_month, r.rnk
  

Q35 --Use a CTE to show customer retention by cohort (e.g., month of first order).

with customer_cohort as (
     select customer_id,
	        MIN(DATE_TRUNC('month', order_date)) as cohort_month
	 from orders 
	 group by customer_id
),
monthly_orders as (
        select customer_id, 
		       DATE_TRUNC('month', order_date) as order_month
		from orders 
		group by customer_id, order_month
), 
cohort_analysis as (
select 
      c.cohort_month,
	  m.order_month,
	  count(distinct(m.customer_id)) as active_customers
from monthly_orders m
      join customer_cohort c
	  on c.customer_id = m.customer_id
group by 
      c.cohort_month, 
      m.order_month
)
select * from cohort_analysis 
order by cohort_month, order_month

Q36 --Use a CTE to compare average revenue before and after a specific date (e.g., campaign launch).

WITH order_revenue AS (
    SELECT 
        o.order_id,
        o.order_date,
        SUM(oi.unit_price) AS revenue
    FROM orders o
    JOIN orders_item oi ON o.order_id = oi.order_id
    GROUP BY o.order_id, o.order_date
),
split_periods AS (
    SELECT 
        CASE 
            WHEN order_date < DATE '2025-01-01' THEN 'before_campaign'
            ELSE 'after_campaign'
        END AS period,
        AVG(revenue) AS avg_revenue
    FROM order_revenue
    GROUP BY period
)
SELECT * FROM split_periods;

Q37 --Use a CTE to calculate order counts, average value, and total revenue per customer.

with customer_matrics as (
     select 
	    o.customer_id,
		count(oi.order_id) as order_count,
		sum(oi.unit_price) as total_rev,
		avg(oi.unit_price) as avg_value
	from orders_item oi 
	join orders o 
	on o.order_id = oi.order_id
  group by o.customer_id
)
select c.first_name, cm.* 
   from customer_matrics cm
 join customers c 
  on c.customer_id = cm.customer_id
order by cm.customer_id
  
Q38 --Use a CTE to detect duplicate customer records (e.g., same email or phone).

with dup_record as (
     select email 
	 from customers
	 group by email
	 having count(email) >1
)
select * from customers
where email in (select email from dup_record)
order by email

Q39 --Use a CTE to return products with increasing monthly sales trend.

with monthly_sales as (
     select 
	   oi.product_id,
	   DATE_TRUNC('month', o.order_date) as month,
	   sum(oi.quantity) as total_sold
	 from orders o 
	 join orders_item oi
	 on oi.order_id = o.order_id
	      group by oi.product_id, month
),
ranked_sales as (
     select *,
	  row_number() over (partition by product_id order by month) as rn
	 from monthly_sales
),
sales_diff as (
     select 
	    rs.product_id,
		rs.month,
		rs.total_sold,
		rs.total_sold - coalesce(rs.total_sold, 0) as pm_sales_diff
	 from ranked_sales rs
       left join ranked_sales rs2
	   on rs.product_id = rs2.product_id and rs.rn = rs2.rn+1
)
select product_id,pm_sales_diff, count(*) as increasing_months
from sales_diff
where pm_sales_diff > 0
group by product_id, pm_sales_diff
having count(*) >=1;

Q40 --Use a CTE to build a product performance summary (orders, units sold, revenue).

with product_summary as (
    select 
        product_id,
        count(distinct order_id) as total_orders,
        sum(quantity) as units_sold,
        sum(unit_price) as total_revenue
    from orders_item
    group by product_id
)
select ps.*, p.product_name
from product_summary ps
join products p on ps.product_id = p.product_id
order by total_revenue desc;

Q41 --Show the top 3 selling products by revenue in each month using RANK().

with product_matrics as (
select 
   oi.product_id,
   DATE_TRUNC('month', o.order_date) as order_month,
   sum(oi.unit_price) as rev
 from orders_item oi join orders o 
   on o.order_id = oi.order_id
group by oi.product_id, order_month
),
ranked_products as (
  select *,
   rank() over(partition by order_month order by rev desc) as rank
  from product_matrics
)
select * from ranked_products 
where rank < 4

Q42 --Show the cumulative revenue per customer over time using SUM() OVER().

select 
   o.customer_id,
   DATE_TRUNC('month', o.order_date) as order_month,
   sum(oi.unit_price) as rev,
   sum(sum(oi.unit_price)) over(partition by customer_id order by o.order_date) as cumulative_rev
from orders_item oi join
    orders o on o.order_id = oi.order_id
group by o.customer_id, 
         order_date
		 
Q43 --Show each customer's first and last order date using ROW_NUMBER() or MIN/MAX() OVER().

with order_date as (
select 
    c.customer_id,
    first_name,
    order_id,
    order_date,
    min(order_date) over (partition by c.customer_id) as first_order_date,
    max(order_date) over (partition by c.customer_id) as last_order_date
from customers c
join orders o on c.customer_id = o.customer_id
order by c.customer_id, order_date
),
rn as(
   select *,
     row_number() over(partition by customer_id) as rn
	from order_date 
)
select 
  * from rn
 where rn  < 2

Q44 --Compute the running total of monthly revenue.

with total_rev as (
select 
    DATE_TRUNC('month', o.order_date) as month,
	sum(oi.unit_price * oi.quantity) as rev
from orders o 
 join orders_item oi on o.order_id = oi.order_id
group by DATE_TRUNC('month', o.order_date)
)
select month,
    rev,
    sum(rev) over(order by month) as running_total
from total_rev

Q45 --Show the difference in revenue compared to the previous month (LAG() function).

with total_rev as (
select 
    DATE_TRUNC('month', o.order_date) as month,
	sum(oi.unit_price * oi.quantity) as rev
from orders o 
 join orders_item oi on o.order_id = oi.order_id
group by DATE_TRUNC('month', o.order_date)
)
select 
     month,
	 rev,
     lag(rev) over(order by month) as pre_month_total,
	 rev - lag(rev) over(order by month) as rev_change
 from total_rev
 order by month;
 
Q46 --Calculate the average order value for each customer and compare with the overall average.

with customer_orders as (
    select 
        c.customer_id,
        c.first_name,
        o.order_id,
        sum(oi.unit_price * oi.quantity) as order_value
    from customers c
    join orders o on c.customer_id = o.customer_id
    join orders_item oi on o.order_id = oi.order_id
    group by c.customer_id, c.first_name, o.order_id
),
customer_avg as (
    select 
        customer_id,
        first_name,
        avg(order_value) as customer_aov
    from customer_orders
    group by customer_id, first_name
),
overall_avg as (
    select avg(order_value) as overall_aov
    from customer_orders
)
select 
    ca.customer_id,
    ca.first_name,
    ca.customer_aov,
    ca.customer_aov - oa.overall_aov AS difference_from_overall
from customer_avg ca
cross join overall_avg oa
order by difference_from_overall desc;

Q47 --Show how each customer’s order value ranks among all their own orders.

with cust_ov as (
select 
  o.customer_id,
  oi.order_id,
  sum(oi.quantity * oi.unit_price) as order_value
 from orders o  
  join orders_item oi on o.order_id = oi.order_id
group by o.customer_id, oi.order_id
)
select *,
  row_number() over(partition by customer_id order by order_value desc) as rn
from cust_ov

Q48 --Identify "VIP" customers who have consistently ranked in the top 10% of spenders over 3+ months.

WITH monthly_spending AS (
    SELECT 
        c.customer_id,
        DATE_TRUNC('month', o.order_date) AS month,
        SUM(oi.unit_price * oi.quantity) AS total_spent
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN orders_item oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id, DATE_TRUNC('month', o.order_date)
),
ranked_spending AS (
    SELECT *,
           NTILE(10) OVER (PARTITION BY month ORDER BY total_spent DESC) AS spending_decile
    FROM monthly_spending
),
top_spenders AS (
    SELECT customer_id, month
    FROM ranked_spending
    WHERE spending_decile = 1 
),
vip_customers AS (
    SELECT customer_id, COUNT(DISTINCT month) AS top_months
    FROM top_spenders
    GROUP BY customer_id
    HAVING COUNT(DISTINCT month) >= 3
)
SELECT c.customer_id, cu.first_name, top_months
FROM vip_customers c
JOIN customers cu ON c.customer_id = cu.customer_id
ORDER BY top_months DESC;

Q49 --Use NTILE() to group customers into 4 revenue quartiles.

with customer_revenue as (
    select 
        c.customer_id,
        c.first_name,
        sum(oi.unit_price * oi.quantity) as total_revenue
    from customers c
    join orders o on c.customer_id = o.customer_id
    join orders_item oi on o.order_id = oi.order_id
    group by c.customer_id, c.first_name
),
quartile_assignment as (
select *, 
 ntile(4) over(order by total_revenue desc) as rev_quartile
  from customer_revenue
)
select 
    customer_id,
    first_name,
    total_revenue,
    rev_quartile
from quartile_assignment
order by rev_quartile, total_revenue desc;

Q50 --Compare each order's value to the customer's average order value using window functions.

select 
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date,
    sum(oi.unit_price * oi.quantity) as order_value,
    avg(sum(oi.unit_price * oi.quantity)) over (partition by c.customer_id) as customer_avg_order_value,
    sum(oi.unit_price * oi.quantity) - 
    avg(sum(oi.unit_price * oi.quantity)) over (partition by c.customer_id) as difference_from_avg
from customers c
join orders o on c.customer_id = o.customer_id
join orders_item oi on o.order_id = oi.order_id
group by c.customer_id, c.first_name, o.order_id, o.order_date
order by c.customer_id, o.order_date;

--CTE TO PRACTICE--

1. --Total revenue per product (using CTE)
   --Use a CTE to calculate revenue for each product and display the top 10 by revenue.

With revenue as (
  select
     product_id,
     sum(unit_price) as total_rev
	 from orders_item
	 group by product_id
)
select pr.product_id, p.product_name, pr.total_rev
       from revenue pr
	   join products p on p.product_id = pr.product_id
	   order by pr.total_rev desc 
	   limit 10
 

2. --Customers with more than 2 orders
   --Use a CTE to count the number of orders per customer and filter for those with more than 2 orders.

With orders as (
 select customer_id, count(*) as order_count
        from orders
		group by customer_id
)
select o.customer_id, c.customer_id, o.order_count
       from orders o
	   join customers c on c.customer_id = o.customer_id
	 where order_count >2;
	 
3. --Monthly revenue
   --Use a CTE to group total revenue by month from order_date.

with monthly_rev as (
     select DATE_TRUNC('month', o.order_date) as order_month,
	 sum(oi.unit_price) as total_rev
	 from orders o 
	 join orders_item oi on o.order_id = oi.order_id
	 group by order_month
)
Select * from monthly_rev 
order by order_month

4. --Top 5 orders by total order value
   --Use a CTE to compute revenue per order and return the top 5 highest-value orders.

With order_rev as (
     select order_id, 
	        sum(unit_price) as rev 
	from orders_item 
	group by order_id
)
select * from order_rev
order by rev desc
limit 5

5. --Total items sold per category
   --Use a CTE to sum quantity from order_item grouped by product category.

with total_sold_cat as (
     select p.category, sum(oi.quantity) as total_quan
	 from orders_item oi
	 join products p on 
	      p.product_id = oi.product_id
	group by p.category
)
select * from total_sold_cat

6. --Customers with total spend > 500
   --Use a CTE to calculate total spend per customer and filter where spend is over 500.

with total_spend as (
     select c.customer_id, 
	        sum(oi.unit_price) as total_price
			from orders_item oi
			join orders o 
			on o.order_id = oi.order_id
			join customers c 
			on c.customer_id = o.customer_id
			group by c.customer_id
)
select t.customer_id, t.total_price
from total_spend t
where total_price > 500;

7. --Product performance summary
   --Use a CTE to calculate number of times each product was sold, total units, and total revenue.

with product_summary as (
     select 
	       product_id,
		   count(order_id) as order_count,
		   sum(quantity) as total_units,
		   sum(unit_price) as total_rev
		from orders_item 
		group by product_id
		order by product_id
)
select 
  ps.product_id, 
  p.product_name, 
  ps.order_count, 
  ps.total_units, 
  ps.total_rev
    from product_summary ps
		 join products p 
		 on p.product_id = ps.product_id
group by ps.product_id, p.product_name, ps.order_count, ps.total_units, ps.total_rev
order by product_id asc

8. --Number of orders each customer placed in each month
   --Use a CTE to group order counts per customer per month.

with customer_monthly_orders as (
     select 
	       customer_id,
		   DATE_TRUNC('month', order_date) as month,
		   count(*) as order_count
		from orders
		group by customer_id, month
)
select * from customer_monthly_orders 
order by month asc

9. --Average delivery time per order (if delivered_date exists)
   --Use a CTE to calculate delivered_date - order_date per order and find the average.

WITH delivery_times AS (
    SELECT 
        order_id,
        delivered_date - order_date AS delivery_days
    FROM orders
    WHERE delivered_date IS NOT NULL
)
SELECT 
    AVG(delivery_days) AS avg_delivery_time_in_days
FROM delivery_times;


10. --Order value vs. average order value
    --Use a CTE to calculate order values, then compare each one to the overall average.

with order_total as (
     select order_id, 
	        sum(unit_price) as order_value
	from orders_item
	group by order_id
),
avg_val as (
        select avg(order_value) as avg_order_value
		from order_total
)
select 
     ot.order_id,
	 ot.order_value,
	 avg.avg_order_value,
	 ot.order_value - avg.avg_order_value as diff
from order_total ot, avg_val avg
order by diff desc

1-- Running total of order value per customer

select 
  o.customer_id,
  o.order_id,
  sum(oi.unit_price) over (partition by o.customer_id order by o.order_date) as running_total
from orders o
join orders_item oi on o.order_id = oi.order_id 

2-- Rank customers by total spend

select 
 o.customer_id,
 sum(oi.unit_price) as total_spent,
 rank() over(order by sum(oi.unit_price) desc) as spend_rank
from orders o
  join orders_item oi on 
   o.order_id = oi.order_id
 group by o.customer_id;

3-- Find the most expensive item per order

select 
  order_id,
  product_id,
  unit_price,
  rank() over(partition by order_id order by unit_price desc) as price_rank
 from orders_item;

4-- Calculate average spend per customer and compare it with each order
 
WITH order_totals AS (
    SELECT o.order_id, o.customer_id, SUM(oi.unit_price) AS order_value
    FROM orders o
    JOIN orders_item oi ON o.order_id = oi.order_id
    GROUP BY o.order_id, o.customer_id
)
SELECT *,
    AVG(order_value) OVER (PARTITION BY customer_id) AS avg_customer_order_value
FROM order_totals;

5-- Show each product’s sales compared to the top-selling product

WITH product_sales AS (
    SELECT product_id, SUM(quantity) AS total_units
    FROM orders_item
    GROUP BY product_id
)
SELECT *,
    MAX(total_units) OVER () AS max_units,
    total_units * 1.0 / MAX(total_units) OVER () AS pct_of_top
FROM product_sales;

6-- Difference between each customer’s current and previous order amount

with customer_orders as (
  select 
    o.customer_id,
	o.order_id,
	o.order_date,
	sum(oi.unit_price) as order_total
from orders_item oi join orders o
    on o.order_id = oi.order_id
group by o.customer_id, 
         o.order_id, o.order_date
)
select *, 
   order_total - lag(order_total, 1, 0) over(partition by customer_id order by order_date) as diff_previous_month
 from customer_orders;

7-- For each customer, find their first order date

with first_order_date as (
select 
  customer_id,
  order_id,
  order_date,
min(order_date) over(partition by customer_id order by customer_id) as first_order_date_
from orders
),
row_no as(
select *,
  row_number() over(partition by customer_id order by customer_id ) as rn
from first_order_date
)
select customer_id,
       order_id,
	   first_order_date_
	from row_no 
where rn < 2;

8-- Find products that were not the most sold in any order

WITH product_rank AS (
    SELECT 
        order_id,
        product_id,
        quantity,
        RANK() OVER (PARTITION BY order_id ORDER BY quantity DESC) AS qty_rank
    FROM orders_item
)
SELECT * 
FROM product_rank
WHERE qty_rank > 1;

9-- Calculate cumulative revenue by date

select o.order_date,
       sum(unit_price) as daily_rev,
	   sum(sum(unit_price)) over (order by o.order_date) as cumulative_rev
from orders o
join orders_item oi 
on o.order_id = oi.order_id 
group by o.order_date;

10-- Flag the most recent order per customer

with ranked_orders as (
 select *,
  row_number() over(partition by customer_id order by order_date desc) as rn
 from orders
)
select * from ranked_orders 
where rn = 1;






