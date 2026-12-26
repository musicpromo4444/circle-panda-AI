# Direct-message attachment ownership

## Change
The secure `public.send_dm_message` RPC now rejects a non-null media path unless a matching row exists in `storage.objects` and its `owner` or `owner_id` matches `auth.uid()`.

The designated project currently has no dedicated direct-message bucket. This migration therefore does not invent a bucket name or assume a folder convention. It uses the storage metadata columns verified in the live schema (`owner uuid`, `owner_id text`, `bucket_id text`, `name text`).

## Preserved behavior
- Authentication, conversation membership/type and blocking checks.
- Existing message length and attachment-type validation.
- Conversation-scoped idempotency.
- SECURITY DEFINER with an empty search_path.
- Authenticated-only RPC execution.

## Rollout
This migration is committed for review only and has not been applied to production. Before applying, deploy the matching messaging frontend and run authenticated two-account tests for text, image, video, audio, retries, and attempts to attach another user's object.

## Known separate concern
This change proves sender ownership at send time. It does not create recipient read access to private storage objects. The live bucket inventory contains `group-media` but no dedicated DM bucket or explicit DM read policy. Private DM media retrieval therefore requires a separate, explicit design and acceptance test; do not make the bucket public as a workaround.
