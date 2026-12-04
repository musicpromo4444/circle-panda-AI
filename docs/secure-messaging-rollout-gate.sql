-- Circle Panda secure messaging rollout gate.
-- Run after the secure messaging frontend is deployed and before/after
-- migration 20261114082500_require_secure_message_rpc_writes.
-- Read-only: this script does not change grants, policies, data, or migrations.

-- 1) Browser-role write access to messages. Expected after rollout: all false.
select
  'public.messages' as object_name,
  has_table_privilege('anon', 'public.messages', 'INSERT') as anon_insert,
  has_table_privilege('anon', 'public.messages', 'UPDATE') as anon_update,
  has_table_privilege('anon', 'public.messages', 'DELETE') as anon_delete,
  has_table_privilege('authenticated', 'public.messages', 'INSERT') as authenticated_insert,
  has_table_privilege('authenticated', 'public.messages', 'UPDATE') as authenticated_update,
  has_table_privilege('authenticated', 'public.messages', 'DELETE') as authenticated_delete;

-- 2) Secure send RPC inventory. Expected: both functions exist; authenticated
-- can execute; anon and PUBLIC cannot. Review proconfig for an empty search_path.
select
  p.oid::regprocedure::text as function_signature,
  p.prosecdef as security_definer,
  p.proconfig as function_settings,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_execute,
  has_function_privilege('anon', p.oid, 'EXECUTE') as anon_execute,
  exists (
    select 1
    from aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
    where acl.grantee = 0 and acl.privilege_type = 'EXECUTE'
  ) as public_execute
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('send_dm_message', 'send_group_message')
order by p.proname, p.oid::regprocedure::text;

-- 3) Secure-write migration ledger state. Expected after rollout: one row.
select version, name
from supabase_migrations.schema_migrations
where version = '20261114082500'
  and name = 'require_secure_message_rpc_writes';
