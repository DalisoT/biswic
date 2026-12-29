'use client';

import { useState, useTransition } from 'react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { CheckCircle2, AlertCircle } from 'lucide-react';
import { changePasswordAction } from '@/server/actions/profile';

/**
 * Self-service password change for a signed-in member. The server action
 * updates the password through the member's own Supabase session.
 */
export function ChangePasswordForm() {
  const [pending, startTransition] = useTransition();
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const handleSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setMsg(null);
    const form = e.currentTarget;
    const fd = new FormData(form);
    startTransition(async () => {
      const res = await changePasswordAction(fd);
      if (res?.error) {
        setMsg({ ok: false, text: res.error });
        return;
      }
      form.reset();
      setMsg({ ok: true, text: res?.message ?? 'Your password has been changed.' });
    });
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div className="space-y-2">
        <Label htmlFor="newPassword">New password</Label>
        <Input
          id="newPassword"
          name="newPassword"
          type="password"
          minLength={8}
          required
          autoComplete="new-password"
          disabled={pending}
        />
      </div>
      <div className="space-y-2">
        <Label htmlFor="confirmPassword">Confirm new password</Label>
        <Input
          id="confirmPassword"
          name="confirmPassword"
          type="password"
          minLength={8}
          required
          autoComplete="new-password"
          disabled={pending}
        />
      </div>
      <p className="text-xs text-muted-foreground">Minimum 8 characters.</p>

      {msg && (
        <div
          className={
            msg.ok
              ? 'flex items-start gap-2 p-3 rounded-md text-sm bg-emerald-50 text-emerald-700'
              : 'flex items-start gap-2 p-3 rounded-md text-sm bg-destructive/10 text-destructive'
          }
        >
          {msg.ok ? (
            <CheckCircle2 className="h-4 w-4 mt-0.5 shrink-0" />
          ) : (
            <AlertCircle className="h-4 w-4 mt-0.5 shrink-0" />
          )}
          <span>{msg.text}</span>
        </div>
      )}

      <Button type="submit" disabled={pending}>
        {pending ? 'Saving…' : 'Change password'}
      </Button>
    </form>
  );
}
