-- Bind direct-message attachments to an object owned by the authenticated sender.
-- The check is bucket-agnostic because the current project has no dedicated DM bucket;
-- ownership is verified against Supabase Storage metadata rather than guessed path segments.
create or replace function public.send_dm_message(
  p_thread_id uuid,
  p_body text,
  p_media_path text default null,
  p_media_type text default null,
  p_idempotency_key text default null
) returns uuid
language plpgsql
security definer
set search_path = ''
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

  if p_media_path is not null then
    if not exists (
      select 1
      from storage.objects so
      where so.name = p_media_path
        and (so.owner = v_uid or so.owner_id = v_uid::text)
    ) then
      raise exception 'Attachment must be an uploaded object owned by the sender';
    end if;
  end if;

  select c.conversation_type into v_type
  from public.conversations c
  where c.id = p_thread_id
    and exists (
      select 1 from public.conversation_members cm
      where cm.conversation_id=c.id and cm.user_id=v_uid
    );
  if v_type is null then raise exception 'Conversation not found or access denied'; end if;
  if v_type not in ('direct','dating') then raise exception 'This conversation does not accept direct messages'; end if;

  select cm.user_id into v_other
  from public.conversation_members cm
  where cm.conversation_id=p_thread_id and cm.user_id<>v_uid limit 1;
  if v_other is null then raise exception 'Conversation recipient not found'; end if;
  if exists (
    select 1 from public.user_blocks b
    where (b.blocker_id=v_uid and b.blocked_id=v_other)
       or (b.blocker_id=v_other and b.blocked_id=v_uid)
  ) then raise exception 'Messaging is unavailable for this conversation'; end if;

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

revoke all on function public.send_dm_message(uuid,text,text,text,text) from public, anon;
grant execute on function public.send_dm_message(uuid,text,text,text,text) to authenticated;
