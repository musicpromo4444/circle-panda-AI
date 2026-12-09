-- Report effective VIP access in the administrator member list.
-- A stored VIP flag with an elapsed expiry is not an active membership.
create or replace function public.admin_list_vip_members()
returns table(
  user_id uuid,
  email text,
  display_name text,
  username text,
  is_vip boolean,
  vip_expires_at timestamptz
)
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if auth.uid() is null or not exists (
    select 1
      from public.user_roles r
     where r.user_id = auth.uid()
       and r.role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;

  return query
    select
      u.id,
      u.email::text,
      p.display_name,
      p.username,
      (
        coalesce(p.is_vip, false)
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
      ) as is_vip,
      p.vip_expires_at
    from auth.users u
    left join public.profiles p on p.id = u.id
    order by
      (
        coalesce(p.is_vip, false)
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
      ) desc,
      lower(coalesce(p.display_name, p.username, u.email)) asc
    limit 200;
end;
$function$;

revoke all on function public.admin_list_vip_members() from public, anon;
grant execute on function public.admin_list_vip_members() to authenticated, service_role;
