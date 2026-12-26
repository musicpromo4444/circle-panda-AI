-- Read-only audit for the designated Circle Panda database.
select p.proname as function_name, pg_get_function_identity_arguments(p.oid) as identity_arguments,
 p.prosecdef as security_definer, coalesce(array_to_string(p.proconfig, ','), '') as function_settings,
 pg_get_userbyid(p.proowner) as function_owner
from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname in ('award_xp_for_activity','claim_economy_reward_internal','handle_new_user','log_activity_and_reward')
order by p.proname;

select c.relname as source_table, t.tgname as trigger_name, p.proname as trigger_function, t.tgenabled as trigger_enabled
from pg_catalog.pg_trigger t join pg_catalog.pg_class c on c.oid=t.tgrelid
join pg_catalog.pg_namespace n on n.oid=c.relnamespace join pg_catalog.pg_proc p on p.oid=t.tgfoid
where not t.tgisinternal and n.nspname='public' and p.proname='log_activity_and_reward'
order by c.relname,t.tgname;

select grantee, privilege_type, is_grantable
from information_schema.role_table_grants
where table_schema='public' and table_name='user_xp' and grantee in ('anon','authenticated')
order by grantee,privilege_type;
