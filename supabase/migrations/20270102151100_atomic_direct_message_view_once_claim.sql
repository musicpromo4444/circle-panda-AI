-- Atomic recipient claim for one-time direct/dating message media.
-- This records one successful claim per recipient. Clients must request a
-- short-lived (<= 60 second) signed URL only after the claim returns true.
create table if not exists public.direct_message_media_views (
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  claimed_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

alter table public.direct_message_media_views enable row level security;
revoke all on table public.direct_message_media_views from public, anon, authenticated;
grant select on table public.direct_message_media_views to authenticated;
create policy "Members read only their own one-time media claims"
on public.direct_message_media_views for select to authenticated
using (user_id = (select auth.uid()));

create or replace function public.claim_direct_message_media_view_once(p_message_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_sender uuid;
  v_conversation_id uuid;
  v_path text;
  v_view_once boolean;
  v_inserted integer;
begin
  if v_uid is null then
    raise exception 'Sign in is required';
  end if;

  select m.sender_id, m.conversation_id, m.media_path, m.view_once
    into v_sender, v_conversation_id, v_path, v_view_once
  from public.messages m
  join public.conversations c on c.id = m.conversation_id
  where m.id = p_message_id
    and c.conversation_type in ('direct', 'dating');

  if not found or not coalesce(v_view_once, false) or v_path is null then
    raise exception 'One-time message media not found';
  end if;
  if v_sender = v_uid then
    raise exception 'Senders cannot claim their own one-time media';
  end if;
  if not exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = v_conversation_id and cm.user_id = v_uid
  ) then
    raise exception 'Conversation membership is required';
  end if;

  insert into public.direct_message_media_views(message_id, user_id)
  values (p_message_id, v_uid)
  on conflict (message_id, user_id) do nothing;
  get diagnostics v_inserted = row_count;
  return v_inserted = 1;
end;
$function$;

revoke all on function public.claim_direct_message_media_view_once(uuid) from public, anon;
grant execute on function public.claim_direct_message_media_view_once(uuid) to authenticated;

drop policy if exists "Claimed recipients read one-time DM attachments" on storage.objects;
create policy "Claimed recipients read one-time DM attachments"
on storage.objects for select to authenticated
using (
  bucket_id = 'direct-message-media'
  and exists (
    select 1
    from public.messages m
    join public.direct_message_media_views v on v.message_id = m.id
    where m.media_path = storage.objects.name
      and m.view_once = true
      and m.sender_id <> (select auth.uid())
      and v.user_id = (select auth.uid())
      and v.claimed_at > now() - interval '60 seconds'
  )
);
