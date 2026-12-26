-- Circle Panda user_xp write-access preflight
-- Read-only: run in the SQL editor on project chcyncvieekjousgzlrg.
-- This script deliberately does not revoke grants or alter policies.

-- 1. Table RLS state and browser-role table grants.
select c.relname as table_name,
       c.relrowsecurity as rls_enabled,
       c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'user_xp';

select grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'public'
  and table_name = 'user_xp'
  and grantee in ('anon', 'authenticated', 'service_role')
order by grantee, privilege_type;

-- 2. Policies: preserve the owner-scoped read boundary.
select polname,
       polcmd,
       polroles::regrole[] as roles,
       pg_get_expr(polqual, polrelid) as using_expression,
       pg_get_expr(polwithcheck, polrelid) as check_expression
from pg_policy
where polrelid = 'public.user_xp'::regclass
order by polname;

-- 3. Functions whose definitions reference user_xp. Review every writer
-- before removing browser-role mutation privileges.
select p.proname,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prosecdef as security_definer,
       p.proconfig as function_settings,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_execute,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon_execute
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.prokind = 'f'
  and pg_get_functiondef(p.oid) ilike '%user_xp%'
order by p.proname;

-- 4. Trigger entry points on public tables. Inspect their function bodies
-- separately if they call an XP writer indirectly.
select t.tgname,
       c.relname as table_name,
       p.proname as trigger_function,
       pg_get_triggerdef(t.oid) as trigger_definition,
       p.prosecdef as trigger_function_security_definer,
       p.proconfig as trigger_function_settings
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
join pg_proc p on p.oid = t.tgfoid
where not t.tgisinternal
  and n.nspname = 'public'
order by c.relname, t.tgname;

-- 5. Direct mutation capability (ACL only; does not attempt a write).
select has_table_privilege('authenticated', 'public.user_xp', 'INSERT') as authenticated_can_insert,
       has_table_privilege('authenticated', 'public.user_xp', 'UPDATE') as authenticated_can_update,
       has_table_privilege('authenticated', 'public.user_xp', 'DELETE') as authenticated_can_delete,
       has_table_privilege('anon', 'public.user_xp', 'INSERT') as anon_can_insert,
       has_table_privilege('anon', 'public.user_xp', 'UPDATE') as anon_can_update,
       has_table_privilege('anon', 'public.user_xp', 'DELETE') as anon_can_delete;
