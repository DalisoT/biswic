/**
 * Every exported function in a 'use server' file is a public HTTP endpoint:
 * Next.js gives each one an action id and accepts a POST for it. A helper that
 * was never meant to be called by a browser (createNotification,
 * getMonthlyContributionStats) therefore became one, with no auth check.
 *
 * This test fails the build when an export in src/server/actions has no auth
 * call, so a helper cannot be added to a server-action file by accident again.
 */

import { describe, it, expect } from 'vitest';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const ACTIONS_DIR = join(process.cwd(), 'src', 'server', 'actions');

/** Public by design: they run before a member is signed in, or read the session directly. */
const PUBLIC_BY_DESIGN = new Set([
  'signInAction',
  'signOutAction',
  'requestPasswordResetAction',
  'acceptTermsAction',
]);

const AUTH_CALLS = ['requireUser(', 'requireUserOrError(', 'requireLearningEditor('];

function exportedActions(source: string): { name: string; body: string }[] {
  const starts: { name: string; index: number }[] = [];
  const re = /export async function (\w+)\s*\(/g;
  let match: RegExpExecArray | null;
  while ((match = re.exec(source))) {
    starts.push({ name: match[1], index: match.index });
  }
  return starts.map((start, i) => ({
    name: start.name,
    body: source.slice(start.index, i + 1 < starts.length ? starts[i + 1].index : source.length),
  }));
}

describe('server actions check their caller', () => {
  const files = readdirSync(ACTIONS_DIR).filter((f) => f.endsWith('.ts'));

  it('finds the action files', () => {
    expect(files.length).toBeGreaterThan(10);
  });

  for (const file of files) {
    const source = readFileSync(join(ACTIONS_DIR, file), 'utf8');
    for (const action of exportedActions(source)) {
      if (PUBLIC_BY_DESIGN.has(action.name)) continue;
      it(`${file}: ${action.name} authenticates`, () => {
        expect(AUTH_CALLS.some((call) => action.body.includes(call))).toBe(true);
      });
    }
  }
});
