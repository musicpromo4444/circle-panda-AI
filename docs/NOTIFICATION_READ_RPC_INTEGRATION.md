# Notification read RPC integration

The notification inbox must not update `public.notifications.read_at` directly from the browser.

## Frontend contract

- Single-row action calls `mark_notifications_read({ p_notification_id: notification.id })`.
- Mark-all action calls `mark_notifications_read({ p_notification_id: null })`.
- The RPC returns the number of rows actually changed. Update local state only when that value is positive.
- If the RPC returns zero or errors, reload the notification list and unread count from Postgres rather than showing optimistic success.
- Keep notification reads owner-scoped through the caller identity; never pass a user ID from the client.

## Existing backend contract

Read-only inspection of Supabase project `chcyncvieekjousgzlrg` confirmed `public.mark_notifications_read(uuid)`:
- is SECURITY INVOKER (not SECURITY DEFINER);
- has an empty search path;
- derives the actor from `auth.uid()`;
- updates only rows belonging to that actor where `read_at IS NULL`;
- optionally limits the update to the supplied notification UUID;
- returns the affected-row count;
- is the intended authenticated write boundary.

Migration `20261115074835_secure_notification_read_state` is already present in the designated project's migration ledger. This change does not add or apply a migration.

## Rollout

Deploy the frontend branch, then verify with two signed-in accounts that each user can mark only their own notifications read, including mark-all. Verify unread count and Realtime updates across two tabs. No production permission changes are included here.
