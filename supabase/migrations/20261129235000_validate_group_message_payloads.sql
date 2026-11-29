create or replace function public.validate_group_message_payload()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_group_id uuid;
begin
  select c.context_id
    into v_group_id
  from public.conversations c
  where c.id = new.conversation_id
    and c.conversation_type = 'group';

  if v_group_id is null then
    return new;
  end if;

  if length(coalesce(new.body, '')) > 4000 then
    raise exception 'Group messages cannot exceed 4,000 characters';
  end if;

  if length(trim(coalesce(new.body, ''))) = 0
     and coalesce(trim(new.media_path), '') = '' then
    raise exception 'Write a message or attach media';
  end if;

  if new.media_type is not null
     and new.media_type not in ('image', 'video', 'audio') then
    raise exception 'Unsupported group media type';
  end if;

  if new.media_path is not null then
    if new.media_type is null
       or new.media_path not like new.sender_id::text || '/' || v_group_id::text || '/%' then
      raise exception 'Invalid group media path';
    end if;
  elsif new.media_type is not null then
    raise exception 'A media file is required for this media type';
  end if;

  if coalesce(new.view_once, false) and new.media_path is null then
    raise exception 'View-once can only be used with attached media';
  end if;

  if new.reply_to_message_id is not null
     and not exists (
       select 1
       from public.messages reply
       where reply.id = new.reply_to_message_id
         and reply.conversation_id = new.conversation_id
     ) then
    raise exception 'Reply target is not in this group';
  end if;

  return new;
end;
$function$;

revoke all on function public.validate_group_message_payload() from public, anon, authenticated;

drop trigger if exists validate_group_message_payload_trigger on public.messages;
create trigger validate_group_message_payload_trigger
before insert or update of body, media_type, media_path, view_once, reply_to_message_id
on public.messages
for each row
execute function public.validate_group_message_payload();
