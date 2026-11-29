create or replace function public.release_group_media_view_once(p_message_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare v_uid uuid:=auth.uid(); v_rows integer;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 delete from public.group_media_views
 where message_id=p_message_id and user_id=v_uid
   and opened_at > now()-interval '30 seconds'
   and exists(
     select 1 from public.messages m
     join public.conversations c on c.id=m.conversation_id
     where m.id=p_message_id and c.conversation_type='group'
       and m.view_once=true
       and exists(select 1 from public.group_members gm where gm.group_id=c.context_id and gm.user_id=v_uid)
   );
 get diagnostics v_rows=row_count;
 return v_rows=1;
end;
$$;
revoke all on function public.release_group_media_view_once(uuid) from public,anon;
grant execute on function public.release_group_media_view_once(uuid) to authenticated;
