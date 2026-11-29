create or replace function public.get_my_blocked_users()
returns table(blocked_id uuid, username text, display_name text, blocked_at timestamptz)
language sql stable security definer set search_path = ''
as $$
 select b.blocked_id,p.username,p.display_name,b.created_at
 from public.user_blocks b join public.profiles p on p.id=b.blocked_id
 where b.blocker_id=(select auth.uid())
 order by b.created_at desc
$$;
create or replace function public.unblock_user_secure(p_user_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $$
begin
 if auth.uid() is null then raise exception 'Sign in is required'; end if;
 delete from public.user_blocks where blocker_id=auth.uid() and blocked_id=p_user_id;
 return true;
end
$$;
revoke all on function public.get_my_blocked_users() from public,anon;
grant execute on function public.get_my_blocked_users() to authenticated;
revoke all on function public.unblock_user_secure(uuid) from public,anon;
grant execute on function public.unblock_user_secure(uuid) to authenticated;
