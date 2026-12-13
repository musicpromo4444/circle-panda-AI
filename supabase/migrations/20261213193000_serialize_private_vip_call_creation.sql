-- Serialize private-call creation per conversation and reject group conversations.
create or replace function public.start_vip_private_call(p_thread_id uuid,p_call_type text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_other uuid;
  v_id uuid;
  v_member_count integer;
begin
  if v_uid is null then raise exception 'Sign in is required'; end if;
  if p_thread_id is null then raise exception 'A conversation is required'; end if;
  if p_call_type not in ('voice','video') then raise exception 'Unsupported call type'; end if;

  select pg_catalog.count(*) into v_member_count
  from public.conversation_members cm
  where cm.conversation_id = p_thread_id;

  if v_member_count <> 2 or not exists (
    select 1 from public.conversation_members own
    where own.conversation_id = p_thread_id and own.user_id = v_uid
  ) then
    raise exception 'Private calls require a two-member conversation';
  end if;

  select cm.user_id into v_other
  from public.conversation_members cm
  where cm.conversation_id = p_thread_id and cm.user_id <> v_uid;

  if v_other is null then
    raise exception 'Call recipient is not in this conversation';
  end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = v_uid and p.is_vip = true
      and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
  ) then raise exception 'An active VIP pass is required to call'; end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = v_other and p.is_vip = true
      and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
  ) then raise exception 'VIP calls are available only between active VIP members'; end if;

  -- Serialize the active-call check and insert for this conversation.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_thread_id::text, 0));

  if exists (
    select 1 from public.vip_private_calls c
    where c.thread_id = p_thread_id and c.status in ('ringing','active')
  ) then raise exception 'A call is already active for this conversation'; end if;

  insert into public.vip_private_calls(thread_id,caller_id,recipient_id,call_type)
  values(p_thread_id,v_uid,v_other,p_call_type)
  returning id into v_id;

  return pg_catalog.jsonb_build_object('id',v_id,'status','ringing');
end;
$function$;

revoke all on function public.start_vip_private_call(uuid,text) from public, anon;
grant execute on function public.start_vip_private_call(uuid,text) to authenticated;
