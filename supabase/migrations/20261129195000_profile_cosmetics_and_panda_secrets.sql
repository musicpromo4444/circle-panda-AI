-- Circle Panda profile cosmetics and anonymous secret inbox
alter table public.profiles add column if not exists profile_avatar text not null default '🐼';
create table if not exists public.panda_secrets (
 id uuid primary key default gen_random_uuid(),
 recipient_id uuid not null references public.profiles(id) on delete cascade,
 sender_id uuid references public.profiles(id) on delete set null,
 body text not null check (length(trim(body)) between 1 and 1000),
 secret_type text not null default 'received' check (secret_type in ('received','written')),
 created_at timestamptz not null default now()
);
alter table public.panda_secrets enable row level security;
drop policy if exists panda_secrets_recipient_read on public.panda_secrets;
create policy panda_secrets_recipient_read on public.panda_secrets for select to authenticated using (recipient_id=auth.uid());
drop policy if exists panda_secrets_sender_read on public.panda_secrets;
create policy panda_secrets_sender_read on public.panda_secrets for select to authenticated using (sender_id=auth.uid());
drop policy if exists panda_secrets_authenticated_insert on public.panda_secrets;
create policy panda_secrets_authenticated_insert on public.panda_secrets for insert to authenticated with check (sender_id=auth.uid() and recipient_id<>auth.uid());
grant select,insert on public.panda_secrets to authenticated;
