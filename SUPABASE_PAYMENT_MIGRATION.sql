
-- Shubh Vivah Studio: additive compatibility migration for payment + portal columns.
-- BACK UP Supabase before running. Does not drop tables or delete customer rows.
-- Supports both legacy column naming styles used by the existing project.

begin;

alter table public.orders
  add column if not exists customer_id uuid references auth.users(id) on delete cascade,
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists package_name text,
  add column if not exists amount_paise integer not null default 0,
  add column if not exists currency text not null default 'INR',
  add column if not exists status text not null default 'pending',
  add column if not exists order_status text not null default 'pending',
  add column if not exists payment_status text not null default 'unpaid',
  add column if not exists razorpay_order_id text,
  add column if not exists razorpay_payment_id text;

-- Keep both owner columns in sync for old portal code and the payment Edge Functions.
update public.orders set customer_id = coalesce(customer_id,user_id), user_id = coalesce(user_id,customer_id)
where customer_id is null or user_id is null;

create unique index if not exists orders_razorpay_order_id_uidx
  on public.orders (razorpay_order_id) where razorpay_order_id is not null;
create index if not exists orders_customer_created_idx
  on public.orders (customer_id, created_at desc);
create index if not exists orders_user_created_idx
  on public.orders (user_id, created_at desc);

-- The existing project has used several payment_status CHECK lists. Replace only
-- CHECK constraints on this column so the Edge Function's 'unpaid' state is allowed.
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.orders'::regclass and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%payment_status%'
  loop
    execute format('alter table public.orders drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.orders add constraint svs_orders_payment_status_check
  check (payment_status in ('unpaid','pending','created','paid','failed','refunded'));

-- Do not create broad browser UPDATE permissions for payment fields.
commit;

-- Edge Functions must be deployed from supabase/functions/.
-- Required server-side secrets: RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET.
-- Never place the Razorpay secret or Supabase service-role key in config.js.
