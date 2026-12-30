import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');

test('administrator sign-in verifies the authenticated identity before entering the control room', () => {
  const start = app.indexOf('if (adminLoginMode) {');
  const end = app.indexOf("setNotice('You are signed in.')", start);
  assert.ok(start >= 0 && end > start, 'admin sign-in branch must exist');
  const flow = app.slice(start, end);
  assert.match(flow, /supabase\.auth\.getUser\(\)/);
  assert.match(flow, /from\(['"]user_roles['"]\)/);
  assert.match(flow, /\.eq\(['"]user_id['"],\s*signedIn\.user\.id\)/);
  assert.match(flow, /\.eq\(['"]role['"],\s*['"]admin['"]\)/);
  assert.match(flow, /if \(roleError\)\s*\{\s*await supabase\.auth\.signOut\(\)/);
  assert.match(flow, /if \(!role\)\s*\{\s*await supabase\.auth\.signOut\(\)/);
  assert.match(flow, /setSection\(['"]Admin['"]\)/);
  assert.ok(flow.indexOf('if (roleError)') < flow.indexOf("setSection('Admin')"));
  assert.ok(flow.indexOf('if (!role)') < flow.indexOf("setSection('Admin')"));
});

test('administrator lookup failure and missing role both fail closed with no admin navigation', () => {
  const start = app.indexOf('if (adminLoginMode) {');
  const end = app.indexOf("setNotice('You are signed in.')", start);
  const flow = app.slice(start, end);
  const roleErrorBranch = flow.slice(flow.indexOf('if (roleError)'), flow.indexOf('if (!role)'));
  const missingRoleBranch = flow.slice(flow.indexOf('if (!role)'), flow.indexOf("setSection('Admin')"));
  assert.match(roleErrorBranch, /await supabase\.auth\.signOut\(\)/);
  assert.match(missingRoleBranch, /await supabase\.auth\.signOut\(\)/);
  assert.match(roleErrorBranch, /throw new Error/);
  assert.match(missingRoleBranch, /throw new Error/);
});

test('regular member sign-in remains separate from administrator role verification', () => {
  const start = app.indexOf('if (adminLoginMode) {');
  const end = app.indexOf("setNotice('You are signed in.')", start);
  const flow = app.slice(start, end);
  assert.match(flow, /\} else \{\s*setNotice\(['"]You are signed in\.['"]\)/);
});
