import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');

test('direct-message attachments upload only to the private DM bucket using the sender/conversation key', () => {
  assert.match(app, /from\('direct-message-media'\)\.upload\(uploadedPath/);
  assert.match(app, /uploadedPath = userId \+ '\/' \+ openConversation \+ '\/'/);
  assert.match(app, /mediaFile\.size > 50 \* 1024 \* 1024/);
});

test('message attachment metadata is persisted through the authorized send RPC', () => {
  assert.match(app, /p_media_path: uploadedPath \|\| null/);
  assert.match(app, /p_media_type: mediaType/);
  assert.match(app, /p_idempotency_key: messageIdempotencyKey\.current/);
});

test('failed message sends remove the uploaded object and view-once media is not exposed', () => {
  assert.match(app, /if \(uploadedPath\) await supabase\.storage\.from\('direct-message-media'\)\.remove/);
  assert.match(app, /if \(!supabase \|\| !message\.media_path \|\| message\.view_once\) return/);
});

test('private attachment retrieval uses short-lived signed URLs, never public URLs', () => {
  assert.match(app, /createSignedUrl\(message\.media_path, 300\)/);
  assert.doesNotMatch(app, /from\('direct-message-media'\)\.getPublicUrl/);
});

test('signed attachment URLs are refreshed after their five-minute lifetime', () => {
  assert.match(app, /expiresAt: Date\.now\(\) \+ 295_000/);
  assert.match(app, /cached\.expiresAt > Date\.now\(\)/);
  assert.match(app, /mediaUrls\[m\.id\]\?\.expiresAt > Date\.now\(\)/);
  assert.match(app, /Refresh private attachment/);
});

test('closing a conversation clears cached private attachment URLs', () => {
  assert.match(app, /setOpenConversation\(null\);setMessages\(\[\]\);setMediaUrls\(\{\}\)/);
});
