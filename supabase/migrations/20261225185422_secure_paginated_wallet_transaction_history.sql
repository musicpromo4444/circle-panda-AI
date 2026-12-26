-- Secure, keyset-paginated wallet history for the signed-in member.
create index if not exists wallet_transactions_user_created_id_idx
  on public.wallet_transactions (user_id, created_at desc, id desc);

create or replace function public.get_my_wallet_transactions(
  p_before_created_at timestamptz default null,
  p_before_id uuid default null,
  p_limit integer default 20
)
returns table (
  id uuid,
  currency text,
  amount bigint,
  reason text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select wt.id, wt.currency, wt.amount, wt.reason, wt.created_at
  from public.wallet_transactions wt
  where auth.uid() is not null
    and wt.user_id = (select auth.uid())
    and (
      (p_before_created_at is null and p_before_id is null)
      or (p_before_created_at is not null and p_before_id is not null
          and (wt.created_at, wt.id) < (p_before_created_at, p_before_id))
    )
  order by wt.created_at desc, wt.id desc
  limit greatest(1, least(coalesce(p_limit, 20), 50));
$$;

revoke all on function public.get_my_wallet_transactions(timestamptz, uuid, integer) from public, anon;
grant execute on function public.get_my_wallet_transactions(timestamptz, uuid, integer) to authenticated;
