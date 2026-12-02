-- Make the projection view honor caller permissions and RLS.
-- Anonymous callers may see only the two provider-enabled settings.
drop policy if exists "public auth provider flags are readable" on public.economy_settings;
create policy "public auth provider flags are readable"
on public.economy_settings
for select
to anon
using (setting_key in ('google_auth_enabled', 'apple_auth_enabled'));

grant select (setting_key, numeric_value) on public.economy_settings to anon;

create or replace view public.public_auth_provider_settings
with (security_invoker = true, security_barrier = true)
as
select
  coalesce(max(es.numeric_value) filter (where es.setting_key = 'google_auth_enabled'), 0) = 1 as google_enabled,
  coalesce(max(es.numeric_value) filter (where es.setting_key = 'apple_auth_enabled'), 0) = 1 as apple_enabled
from public.economy_settings es;

revoke all on table public.public_auth_provider_settings from public;
grant select on table public.public_auth_provider_settings to anon, authenticated;
