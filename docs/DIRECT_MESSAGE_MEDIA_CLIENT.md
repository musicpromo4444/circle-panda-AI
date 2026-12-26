# Direct-message media client integration

The Messages composer supports image, video and audio attachments in the private `direct-message-media` bucket.

## Upload and send
- Files are limited to 50 MiB and the same MIME allowlist as the storage migration.
- Object keys follow `<sender UUID>/<conversation UUID>/<random filename>`.
- The object is uploaded before calling `send_dm_message`; the RPC receives `p_media_path`, `p_media_type`, and the existing idempotency key.
- If the RPC fails, the just-uploaded object is removed best-effort so an orphan is not left behind.

## Retrieval
- Attachments are opened on demand with a five-minute signed URL.
- The storage policy must authorize the signed-URL request for a persisted non-view-once message and current conversation membership.
- This client intentionally does not send or open view-once DM attachments. They require a separate atomic claim/expiry flow.

## Required rollout order
1. Review and merge the sender ownership and private storage migrations in PRs #22 and #23.
2. Confirm the migrations are present on the designated Supabase project.
3. Merge this client integration.
4. Test sender upload, recipient read, unrelated-user denial, membership-removal denial, and failed-send cleanup with two authenticated accounts.

No public bucket or public URL is used. The migrations are not applied by this client change.
