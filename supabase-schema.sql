-- KREAP Business OS 2.0 — Supabase PostgreSQL schema
-- Apply in a fresh project. Review policies and have legal/accounting review before production.
create extension if not exists pgcrypto;
do $$ begin create type public.app_role as enum ('customer','staff','investor','admin'); exception when duplicate_object then null; end $$;
do $$ begin create type public.account_type as enum ('asset','liability','equity','revenue','expense'); exception when duplicate_object then null; end $$;
do $$ begin create type public.entry_status as enum ('draft','posted','void'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles(
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null,
 role public.app_role not null default 'customer',
 created_at timestamptz not null default now()
);
-- Role must be granted by an admin through a trusted server process, never by public signup.
create table if not exists public.products(
 id bigint generated always as identity primary key, sku text unique, name text not null,
 category text not null, description text, price numeric(14,2) not null default 0 check(price>=0),
 stock integer not null default 0 check(stock>=0), image_url text, active boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.orders(
 id uuid primary key default gen_random_uuid(), order_code text unique not null,
 customer_id uuid not null references public.profiles(id), fulfilment text not null check(fulfilment in ('delivery','pickup')),
 recipient_name text not null, delivery_address text, customer_note text,
 subtotal numeric(14,2) not null check(subtotal>=0), shipping_fee numeric(14,2) not null default 0 check(shipping_fee>=0),
 total numeric(14,2) not null check(total>=0), status text not null default 'pending_payment',
 created_at timestamptz not null default now(), check(fulfilment='pickup' or delivery_address is not null)
);
create table if not exists public.order_items(
 id bigint generated always as identity primary key, order_id uuid not null references public.orders(id) on delete cascade,
 product_id bigint references public.products(id), product_name text not null,
 quantity integer not null check(quantity>0), unit_price numeric(14,2) not null check(unit_price>=0),
 line_total numeric(14,2) generated always as (quantity*unit_price) stored
);
create table if not exists public.payment_transactions(
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id),
 provider text not null, provider_reference text unique, amount numeric(14,2) not null,
 status text not null default 'pending', qr_payload text, expires_at timestamptz,
 paid_at timestamptz, provider_response jsonb, created_at timestamptz not null default now()
);
create table if not exists public.custom_requests(
 id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.profiles(id),
 product_type text not null, dimensions text, color_pattern text, budget numeric(14,2),
 details text not null, status text not null default 'review', quote_amount numeric(14,2), created_at timestamptz not null default now()
);
create table if not exists public.accounts(
 id bigint generated always as identity primary key, code text unique not null, name text not null,
 account_type public.account_type not null, normal_side text not null check(normal_side in ('debit','credit')),
 active boolean not null default true
);
create table if not exists public.journal_entries(
 id uuid primary key default gen_random_uuid(), entry_no text unique not null,
 entry_date date not null, description text not null, status public.entry_status not null default 'draft',
 created_by uuid references public.profiles(id), posted_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists public.journal_lines(
 id bigint generated always as identity primary key,
 journal_entry_id uuid not null references public.journal_entries(id) on delete cascade,
 account_id bigint not null references public.accounts(id),
 debit numeric(14,2) not null default 0 check(debit>=0), credit numeric(14,2) not null default 0 check(credit>=0),
 check(not(debit>0 and credit>0)), check(debit+credit>0)
);
create table if not exists public.fiscal_periods(
 id bigint generated always as identity primary key, period_name text not null,
 start_date date not null, end_date date not null, is_closed boolean not null default false,
 check(end_date>=start_date)
);
create table if not exists public.inventory_movements(
 id uuid primary key default gen_random_uuid(), product_id bigint not null references public.products(id),
 movement_type text not null check(movement_type in ('purchase','sale','adjustment','return')),
 quantity integer not null check(quantity>0), unit_cost numeric(14,2) not null default 0,
 source_ref text, created_by uuid references public.profiles(id), created_at timestamptz not null default now()
);
create table if not exists public.investor_simulations(
 id uuid primary key default gen_random_uuid(), investor_id uuid not null references public.profiles(id),
 amount numeric(14,2) not null check(amount>0), assumed_valuation numeric(14,2) not null check(assumed_valuation>0),
 estimated_ownership numeric(8,5) not null, created_at timestamptz not null default now()
);

-- SECURITY: start deny-by-default. Add reviewed role-aware policies or use server-only RPCs.
-- Customers can read active products and only their own records; staff/admin operations should
-- be mediated by verified role claims and/or server-side service-role functions.
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payment_transactions enable row level security;
alter table public.custom_requests enable row level security;
alter table public.accounts enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_lines enable row level security;
alter table public.fiscal_periods enable row level security;
alter table public.inventory_movements enable row level security;
alter table public.investor_simulations enable row level security;

create policy "active products are publicly readable" on public.products for select using (active=true);
create policy "profile owner reads own profile" on public.profiles for select to authenticated using (id=auth.uid());
-- Profile changes are intentionally server-mediated so a user cannot alter their role.
create policy "customer reads own orders" on public.orders for select to authenticated using (customer_id=auth.uid());
create policy "customer reads own custom requests" on public.custom_requests for select to authenticated using (customer_id=auth.uid());
create policy "customer creates own custom requests" on public.custom_requests for insert to authenticated with check (customer_id=auth.uid());
create policy "investor reads own simulations" on public.investor_simulations for select to authenticated using (investor_id=auth.uid());
create policy "investor creates own simulations" on public.investor_simulations for insert to authenticated with check (investor_id=auth.uid());
-- Deliberately no browser-side INSERT policy for payments/journals/orders. Implement trusted Edge
-- Functions for checkout, gateway callbacks, journal posting and stock updates with service role.
-- Add investor read-only financial views only after access rules and disclosure requirements reviewed.

insert into public.accounts(code,name,account_type,normal_side) values
('101','Kas','asset','debit'),('102','Bank','asset','debit'),('103','Piutang Usaha','asset','debit'),('120','Persediaan','asset','debit'),('150','Peralatan','asset','debit'),
('201','Utang Usaha','liability','credit'),('202','Utang Lainnya','liability','credit'),('301','Modal Pemilik','equity','credit'),('302','Saldo Laba','equity','credit'),
('401','Penjualan Produk','revenue','credit'),('402','Pendapatan Custom','revenue','credit'),('501','Harga Pokok Penjualan','expense','debit'),('601','Beban Operasional','expense','debit'),('602','Beban Pemasaran','expense','debit')
on conflict(code) do nothing;
