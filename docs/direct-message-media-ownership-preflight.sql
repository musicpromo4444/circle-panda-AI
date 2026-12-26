-- Read-only preflight for direct-message attachment ownership.
-- Run against the designated Circle Panda rebuild project only.
select
  p.oid::regprocedure as function_signature,
  pg_get_functiondef(p.oid) as function_definition,
  (pg_get_functiondef(p.oid) ~* 'media_path[^;]*(auth\.uid|v_uid|sender_id)') as contains_media_owner_guard
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname = 'send_dm_message';

select id, name, public
from storage.buckets
where id ilike '%message%' or id ilike '%media%'
order by id;

select policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname = 'storage'
  and tablename = 'objects'
  and (
    coalesce(qual, '') ilike '%direct%'
    or coalesce(with_check, '') ilike '%direct%'
    or policyname ilike '%message%'
    or policyname ilike '%direct%'
  )
order by policyname;

select
  has_function_privilege('authenticated', 'public.send_dm_message(uuid,text,text,text,text)', 'EXECUTE') as authenticated_can_send,
  has_function_privilege('anon', 'public.send_dm_message(uuid,text,text,text,text)', 'EXECUTE') as anon_can_send;
