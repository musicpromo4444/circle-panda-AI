-- Scope message retry keys to a sender within a single conversation.
-- This prevents a retry in one chat from returning a message ID from another chat.
drop index if exists public.messages_sender_idempotency_key_idx;
create unique index messages_conversation_sender_idempotency_key_idx
  on public.messages (conversation_id, sender_id, idempotency_key)
  where idempotency_key is not null;

create or replace function public.send_dm_message(
  p_thread_id uuid,
  p_body text,
  p_media_path text default null,
  p_media_type text default null,
  p_idempotency_key text default null
) returns uuid
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_type text;
  v_message uuid;
  v_other uuid;
begin
  if v_uid is null then raise exception 'Sign in is required'; end if;
  if length(coalesce(p_body,'')) > 4000 then raise exception 'Message is too long'; end if;
  if length(trim(coalesce(p_body,''))) = 0 and coalesce(trim(p_media_path),'') = '' then
    raise exception 'Write a message or attach media';
  end if;
  if p_media_type is not null and p_media_type not in ('image','video','audio','voice','file') then
    raise exception 'Unsupported message attachment type';
  end if;

  select c.conversation_type into v_type
  from public.conversations c
  where c.id = p_thread_id
    and exists (select 1 from public.conversation_members cm where cm.conversation_id=c.id and cm.user_id=v_uid);
  if v_type is null then raise exception 'Conversation not found or access denied'; end if;
  if v_type not in ('direct','dating') then raise exception 'This conversation does not accept direct messages'; end if;

  select cm.user_id into v_other from public.conversation_members cm
  where cm.conversation_id=p_thread_id and cm.user_id<>v_uid limit 1;
  if v_other is null then raise exception 'Conversation recipient not found'; end if;
  if exists(select 1 from public.user_blocks b where
    (b.blocker_id=v_uid and b.blocked_id=v_other) or (b.blocker_id=v_other and b.blocked_id=v_uid)) then
    raise exception 'Messaging is unavailable for this conversation';
  end if;

  if p_idempotency_key is not null then
    select id into v_message from public.messages
    where conversation_id=p_thread_id and sender_id=v_uid and idempotency_key=p_idempotency_key limit 1;
    if v_message is not null then return v_message; end if;
  end if;

  insert into public.messages(conversation_id,sender_id,body,media_path,media_type,idempotency_key)
  values(p_thread_id,v_uid,trim(coalesce(p_body,'')),p_media_path,p_media_type,p_idempotency_key)
  on conflict (conversation_id,sender_id,idempotency_key) where idempotency_key is not null do nothing
  returning id into v_message;

  if v_message is null and p_idempotency_key is not null then
    select id into v_message from public.messages
    where conversation_id=p_thread_id and sender_id=v_uid and idempotency_key=p_idempotency_key limit 1;
  end if;
  return v_message;
end;
$function$;

create or replace function public.send_group_message(
  p_group_id uuid,
  p_body text,
  p_media_type text default null,
  p_media_path text default null,
  p_reply_to_id uuid default null,
  p_view_once boolean default false,
  p_idempotency_key text default null
) returns uuid
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_conversation uuid;
  v_message uuid;
  v_count integer;
  v_vip boolean;
  v_open timestamptz;
begin
  if v_uid is null then raise exception 'Sign in is required'; end if;
  if length(coalesce(p_body,'')) > 4000 then raise exception 'Message is too long'; end if;
  if length(trim(coalesce(p_body,'')))=0 and coalesce(trim(p_media_path),'')='' then
    raise exception 'Write a message or attach media';
  end if;
  if p_media_type is not null and p_media_type not in ('image','video','audio') then
    raise exception 'Unsupported group media type';
  end if;
  if p_media_path is not null and (p_media_type is null or p_media_path not like v_uid::text||'/'||p_group_id::text||'/%') then
    raise exception 'Invalid group media path';
  end if;
  if not exists(select 1 from public.group_members where group_id=p_group_id and user_id=v_uid) then
    raise exception 'Join this group before messaging';
  end if;

  select id into v_conversation from public.conversations
  where conversation_type='group' and context_id=p_group_id limit 1;
  if v_conversation is null then raise exception 'Group conversation is unavailable'; end if;

  select is_vip,activated_at into v_vip,v_open from public.chat_groups where id=p_group_id;
  select count(*)::integer into v_count from public.group_members where group_id=p_group_id;
  if not coalesce(v_vip,false) and (v_count<3 or v_open is null) then
    raise exception 'This group opens when it has three members';
  end if;
  if exists(select 1 from public.group_settings where group_id=p_group_id and send_messages=false) then
    raise exception 'Group admins have paused messages';
  end if;
  if p_reply_to_id is not null and not exists(
    select 1 from public.messages where id=p_reply_to_id and conversation_id=v_conversation
  ) then raise exception 'Reply target is not in this group'; end if;

  if p_idempotency_key is not null then
    select id into v_message from public.messages
    where conversation_id=v_conversation and sender_id=v_uid and idempotency_key=p_idempotency_key limit 1;
    if v_message is not null then return v_message; end if;
  end if;

  insert into public.messages(conversation_id,sender_id,body,media_type,media_path,view_once,reply_to_message_id,idempotency_key)
  values(v_conversation,v_uid,trim(coalesce(p_body,'')),p_media_type,p_media_path,coalesce(p_view_once,false),p_reply_to_id,p_idempotency_key)
  on conflict (conversation_id,sender_id,idempotency_key) where idempotency_key is not null do nothing
  returning id into v_message;

  if v_message is null and p_idempotency_key is not null then
    select id into v_message from public.messages
    where conversation_id=v_conversation and sender_id=v_uid and idempotency_key=p_idempotency_key limit 1;
  end if;
  return v_message;
end;
$function$;

revoke all on function public.send_dm_message(uuid,text,text,text,text) from public, anon;
grant execute on function public.send_dm_message(uuid,text,text,text,text) to authenticated, service_role;
revoke all on function public.send_group_message(uuid,text,text,text,uuid,boolean,text) from public, anon;
grant execute on function public.send_group_message(uuid,text,text,text,uuid,boolean,text) to authenticated, service_role;
