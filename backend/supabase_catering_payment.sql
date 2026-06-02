-- OccasionHub catering + payment database setup.
-- Run this in Supabase SQL editor after confirming the users table already exists.

create extension if not exists pgcrypto;

create table if not exists public.catering_packages (
  id uuid primary key default gen_random_uuid(),
  vendor_id text not null,
  package_name text not null,
  event_type text,
  food_type text default 'mixed',
  people_count integer default 0,
  price numeric(12, 2) default 0,
  description text,
  image_url text,
  created_at timestamptz default now()
);

alter table public.catering_packages add column if not exists vendor_id text;
alter table public.catering_packages add column if not exists package_name text;
alter table public.catering_packages add column if not exists event_type text;
alter table public.catering_packages add column if not exists food_type text default 'mixed';
alter table public.catering_packages add column if not exists people_count integer default 0;
alter table public.catering_packages add column if not exists price numeric(12, 2) default 0;
alter table public.catering_packages add column if not exists description text;
alter table public.catering_packages add column if not exists image_url text;
alter table public.catering_packages add column if not exists created_at timestamptz default now();

update public.catering_packages
set food_type = case
  when regexp_replace(lower(coalesce(food_type, '')), '[\s-]+', '', 'g') = 'veg' then 'veg'
  when regexp_replace(lower(coalesce(food_type, '')), '[\s-]+', '', 'g') = 'nonveg' then 'nonveg'
  else 'mixed'
end
where food_type is not null;

alter table public.catering_packages drop constraint if exists catering_packages_food_type_check;
alter table public.catering_packages add constraint catering_packages_food_type_check
check (
  regexp_replace(lower(coalesce(food_type, '')), '[\s-]+', '', 'g')
  in ('veg', 'nonveg', 'mixed', 'both', 'veg&nonveg')
);

create table if not exists public.catering_menu (
  id uuid primary key default gen_random_uuid(),
  vendor_id text not null,
  item_name text not null,
  price numeric(12, 2) default 0,
  type text default 'mixed',
  is_popular boolean default false,
  created_at timestamptz default now()
);

alter table public.catering_menu add column if not exists vendor_id text;
alter table public.catering_menu add column if not exists item_name text;
alter table public.catering_menu add column if not exists price numeric(12, 2) default 0;
alter table public.catering_menu add column if not exists type text default 'mixed';
alter table public.catering_menu add column if not exists is_popular boolean default false;
alter table public.catering_menu add column if not exists created_at timestamptz default now();

update public.catering_menu
set type = case
  when regexp_replace(lower(coalesce(type, '')), '[\s-]+', '', 'g') = 'veg' then 'veg'
  when regexp_replace(lower(coalesce(type, '')), '[\s-]+', '', 'g') = 'nonveg' then 'nonveg'
  else 'mixed'
end
where type is not null;

alter table public.catering_menu drop constraint if exists catering_menu_type_check;
alter table public.catering_menu add constraint catering_menu_type_check
check (
  regexp_replace(lower(coalesce(type, '')), '[\s-]+', '', 'g')
  in ('veg', 'nonveg', 'mixed', 'both', 'veg&nonveg')
);

create table if not exists public.catering_posts (
  id uuid primary key default gen_random_uuid(),
  vendor_id text not null,
  title text,
  image_url text not null,
  created_at timestamptz default now()
);

alter table public.catering_posts add column if not exists vendor_id text;
alter table public.catering_posts add column if not exists title text;
alter table public.catering_posts add column if not exists image_url text default '';
alter table public.catering_posts add column if not exists created_at timestamptz default now();

create table if not exists public.catering_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  user_name text default 'Customer',
  rating integer not null check (rating between 1 and 5),
  comment text not null,
  created_at timestamptz default now(),
  updated_at timestamptz
);

alter table public.catering_reviews add column if not exists user_id text;
alter table public.catering_reviews add column if not exists user_name text default 'Customer';
alter table public.catering_reviews add column if not exists rating integer;
alter table public.catering_reviews add column if not exists comment text;
alter table public.catering_reviews add column if not exists created_at timestamptz default now();
alter table public.catering_reviews add column if not exists updated_at timestamptz;

create table if not exists public.catering_bookings (
  id uuid primary key default gen_random_uuid(),
  package_id uuid references public.catering_packages(id) on delete set null,
  package_name text,
  vendor_id text not null,
  user_id text not null,
  event_type text,
  guest_count integer default 0,
  event_date timestamptz not null,
  total_amount numeric(12, 2) default 0,
  advance_percent numeric(5, 2) default 25,
  refund_percent numeric(5, 2) default 0,
  refund_amount numeric(12, 2) default 0,
  status text default 'pending' check (status in ('pending', 'approved', 'rejected', 'cancelled')),
  created_at timestamptz default now(),
  updated_at timestamptz
);

alter table public.catering_bookings add column if not exists package_id uuid;
alter table public.catering_bookings add column if not exists package_name text;
alter table public.catering_bookings add column if not exists vendor_id text;
alter table public.catering_bookings add column if not exists user_id text;
alter table public.catering_bookings add column if not exists event_type text;
alter table public.catering_bookings add column if not exists guest_count integer default 0;
alter table public.catering_bookings add column if not exists event_date timestamptz;
alter table public.catering_bookings add column if not exists total_amount numeric(12, 2) default 0;
alter table public.catering_bookings add column if not exists advance_percent numeric(5, 2) default 25;
alter table public.catering_bookings add column if not exists refund_percent numeric(5, 2) default 0;
alter table public.catering_bookings add column if not exists refund_amount numeric(12, 2) default 0;
alter table public.catering_bookings add column if not exists status text default 'pending';
alter table public.catering_bookings add column if not exists created_at timestamptz default now();
alter table public.catering_bookings add column if not exists updated_at timestamptz;

create unique index if not exists catering_one_approved_booking_per_vendor_date
on public.catering_bookings (vendor_id, event_date)
where status = 'approved';

create index if not exists catering_bookings_user_idx
on public.catering_bookings (user_id, created_at desc);

create index if not exists catering_bookings_vendor_status_idx
on public.catering_bookings (vendor_id, status, event_date);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  payment_id text unique not null,
  booking_id text,
  booking_table text,
  module text,
  user_id text not null,
  vendor_id text,
  customer_name text,
  vendor_name text,
  event_name text,
  event_date timestamptz,
  total numeric(12, 2) default 0,
  advance_percent numeric(5, 2) default 25,
  advance_paid numeric(12, 2) default 0,
  refund_percent numeric(5, 2) default 0,
  refund_amount numeric(12, 2) default 0,
  refund_until timestamptz,
  balance_due numeric(12, 2) default 0,
  payment_method text default 'Free Manual Confirmation',
  payment_status text default 'pending',
  pdf_url text,
  created_at timestamptz default now()
);

alter table public.payments add column if not exists payment_id text;
alter table public.payments add column if not exists booking_id text;
alter table public.payments add column if not exists booking_table text;
alter table public.payments add column if not exists module text;
alter table public.payments add column if not exists user_id text;
alter table public.payments add column if not exists vendor_id text;
alter table public.payments add column if not exists customer_name text;
alter table public.payments add column if not exists vendor_name text;
alter table public.payments add column if not exists event_name text;
alter table public.payments add column if not exists event_date timestamptz;
alter table public.payments add column if not exists total numeric(12, 2) default 0;
alter table public.payments add column if not exists advance_percent numeric(5, 2) default 25;
alter table public.payments add column if not exists advance_paid numeric(12, 2) default 0;
alter table public.payments add column if not exists refund_percent numeric(5, 2) default 0;
alter table public.payments add column if not exists refund_amount numeric(12, 2) default 0;
alter table public.payments add column if not exists refund_until timestamptz;
alter table public.payments add column if not exists balance_due numeric(12, 2) default 0;
alter table public.payments add column if not exists payment_method text default 'Free Manual Confirmation';
alter table public.payments add column if not exists payment_status text default 'pending';
alter table public.payments add column if not exists pdf_url text;
alter table public.payments add column if not exists created_at timestamptz default now();

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  invoice_id text unique not null,
  payment_id text,
  booking_id text,
  booking_table text,
  module text,
  user_id text not null,
  vendor_id text,
  customer_name text,
  vendor_name text,
  event_name text,
  event_date timestamptz,
  total numeric(12, 2) default 0,
  advance_percent numeric(5, 2) default 25,
  advance_paid numeric(12, 2) default 0,
  refund_percent numeric(5, 2) default 0,
  refund_amount numeric(12, 2) default 0,
  refund_until timestamptz,
  balance_due numeric(12, 2) default 0,
  payment_method text default 'Free Manual Confirmation',
  payment_status text default 'pending',
  pdf_url text,
  created_at timestamptz default now()
);

alter table public.invoices add column if not exists invoice_id text;
alter table public.invoices add column if not exists payment_id text;
alter table public.invoices add column if not exists booking_id text;
alter table public.invoices add column if not exists booking_table text;
alter table public.invoices add column if not exists module text;
alter table public.invoices add column if not exists user_id text;
alter table public.invoices add column if not exists vendor_id text;
alter table public.invoices add column if not exists customer_name text;
alter table public.invoices add column if not exists vendor_name text;
alter table public.invoices add column if not exists event_name text;
alter table public.invoices add column if not exists event_date timestamptz;
alter table public.invoices add column if not exists total numeric(12, 2) default 0;
alter table public.invoices add column if not exists advance_percent numeric(5, 2) default 25;
alter table public.invoices add column if not exists advance_paid numeric(12, 2) default 0;
alter table public.invoices add column if not exists refund_percent numeric(5, 2) default 0;
alter table public.invoices add column if not exists refund_amount numeric(12, 2) default 0;
alter table public.invoices add column if not exists refund_until timestamptz;
alter table public.invoices add column if not exists balance_due numeric(12, 2) default 0;
alter table public.invoices add column if not exists payment_method text default 'Free Manual Confirmation';
alter table public.invoices add column if not exists payment_status text default 'pending';
alter table public.invoices add column if not exists pdf_url text;
alter table public.invoices add column if not exists created_at timestamptz default now();

alter table public.catering_packages enable row level security;
alter table public.catering_menu enable row level security;
alter table public.catering_posts enable row level security;
alter table public.catering_reviews enable row level security;
alter table public.catering_bookings enable row level security;
alter table public.payments enable row level security;
alter table public.invoices enable row level security;

alter table public.users enable row level security;

drop policy if exists "app can read users" on public.users;
create policy "app can read users"
on public.users for select
using (true);

drop policy if exists "app can upsert users" on public.users;
create policy "app can upsert users"
on public.users for all
using (true)
with check (true);

drop policy if exists "read catering packages" on public.catering_packages;
create policy "read catering packages"
on public.catering_packages for select
using (true);

drop policy if exists "manage own catering packages" on public.catering_packages;
create policy "manage own catering packages"
on public.catering_packages for all
using (true)
with check (true);

drop policy if exists "read catering menu" on public.catering_menu;
create policy "read catering menu"
on public.catering_menu for select
using (true);

drop policy if exists "manage own catering menu" on public.catering_menu;
create policy "manage own catering menu"
on public.catering_menu for all
using (true)
with check (true);

drop policy if exists "read catering posts" on public.catering_posts;
create policy "read catering posts"
on public.catering_posts for select
using (true);

drop policy if exists "manage own catering posts" on public.catering_posts;
create policy "manage own catering posts"
on public.catering_posts for all
using (true)
with check (true);

drop policy if exists "read catering reviews" on public.catering_reviews;
create policy "read catering reviews"
on public.catering_reviews for select
using (true);

drop policy if exists "manage own catering reviews" on public.catering_reviews;
create policy "manage own catering reviews"
on public.catering_reviews for all
using (true)
with check (true);

drop policy if exists "read own catering bookings" on public.catering_bookings;
create policy "read own catering bookings"
on public.catering_bookings for select
using (true);

drop policy if exists "create own catering bookings" on public.catering_bookings;
create policy "create own catering bookings"
on public.catering_bookings for insert
with check (true);

drop policy if exists "vendors update own catering bookings" on public.catering_bookings;
create policy "vendors update own catering bookings"
on public.catering_bookings for update
using (true)
with check (true);

drop policy if exists "read own payments" on public.payments;
create policy "read own payments"
on public.payments for select
using (true);

drop policy if exists "create own payments" on public.payments;
create policy "create own payments"
on public.payments for insert
with check (true);

drop policy if exists "update own payments" on public.payments;
create policy "update own payments"
on public.payments for update
using (true)
with check (true);

drop policy if exists "read own invoices" on public.invoices;
create policy "read own invoices"
on public.invoices for select
using (true);

drop policy if exists "create own invoices" on public.invoices;
create policy "create own invoices"
on public.invoices for insert
with check (true);

drop policy if exists "update own invoices" on public.invoices;
create policy "update own invoices"
on public.invoices for update
using (true)
with check (true);

insert into storage.buckets (id, name, public)
values ('catering-media', 'catering-media', true)
on conflict (id) do nothing;

drop policy if exists "public read catering media" on storage.objects;
create policy "public read catering media"
on storage.objects for select
using (bucket_id = 'catering-media');

drop policy if exists "public upload catering media" on storage.objects;
create policy "public upload catering media"
on storage.objects for insert
with check (bucket_id = 'catering-media');

drop policy if exists "public update catering media" on storage.objects;
create policy "public update catering media"
on storage.objects for update
using (bucket_id = 'catering-media')
with check (bucket_id = 'catering-media');

drop policy if exists "public delete catering media" on storage.objects;
create policy "public delete catering media"
on storage.objects for delete
using (bucket_id = 'catering-media');
