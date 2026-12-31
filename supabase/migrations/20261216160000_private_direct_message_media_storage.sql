-- Private attachment storage for direct and dating conversations.
-- View-once attachments remain unreadable through this general policy until
-- the dedicated one-time claim flow authorizes them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'direct-message-media',
  'direct-message-media',
  false,
  52428800,
  array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','audio/mpeg','audio/mp4','audio/ogg','audio/webm']
)
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "DM members upload their own attachments" on storage.objects;
create policy "DM members upload their own attachments"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'direct-message-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (
    select 1
    from public.conversation_members cm
    join public.conversations c on c.id = cm.conversation_id
    where cm.user_id = (select auth.uid())
      and c.id::text = (storage.foldername(name))[2]
      and c.conversation_type in ('direct','dating')
  )
);

drop policy if exists "DM participants read sent non-view-once attachments" on storage.objects;
create policy "DM participants read sent non-view-once attachments"
on storage.objects for select to authenticated
using (
  bucket_id = 'direct-message-media'
  and exists (
    select 1
    from public.messages m
    join public.conversations c on c.id = m.conversation_id
    join public.conversation_members cm on cm.conversation_id = c.id
    where m.media_path = storage.objects.name
      and c.id::text = (storage.foldername(storage.objects.name))[2]
      and c.conversation_type in ('direct','dating')
      and coalesce(m.view_once, false) = false
      and cm.user_id = (select auth.uid())
  )
);

drop policy if exists "DM senders delete their own attachments" on storage.objects;
create policy "DM senders delete their own attachments"
on storage.objects for delete to authenticated
using (
  bucket_id = 'direct-message-media'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  -- Permit cleanup of failed-send orphans, but never let a sender revoke
  -- media already referenced by a persisted message.
  and not exists (
    select 1
    from public.messages m
    where m.media_path = storage.objects.name
  )
);
