-- Expose only the two public OAuth availability flags through a narrow view.
-- The view owner reads economy_settings; API roles cannot read that source table.
create or replace view public.public_auth_provider_settings
with (security_barrier = true)
as
select
  coalesce(max(es.numeric_value) filter (where es.setting_key = 'google_auth_enabled'), 0) = 1 as google_enabled,
  coalesce(max(es.numeric_value) filter (where es.setting_key = 'apple_auth_enabled'), 0) = 1 as apple_enabled
from public.economy_settings es;

revoke all on table public.public_auth_provider_settings from public;
grant select on table public.public_auth_provider_settings to anon, authenticated;

-- Keep the existing RPC contract, but remove SECURITY DEFINER privileges.
create or replace function public.get_public_auth_provider_settings()
returns table(google_enabled boolean, apple_enabled boolean)
language sql
stable
security invoker
set search_path = ''
as $function$
  select s.google_enabled, s.apple_enabled
  from public.public_auth_provider_settings s;
$function$;

revoke all on function public.get_public_auth_provider_settings() from public;
grant execute on function public.get_public_auth_provider_settings() to anon, authenticated;
