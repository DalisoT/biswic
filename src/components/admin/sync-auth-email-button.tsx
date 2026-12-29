'use client';

import { useState, useTransition } from 'react';
import { Button } from '@/components/ui/button';
import { CheckCircle2, AlertCircle, Loader2, RefreshCw } from 'lucide-react';
import { syncAuthEmailAction } from '@/server/actions/login-health';

interface Props {
  memberId: string;
  serviceNumber: string;
}

export function SyncAuthEmailButton({ memberId, serviceNumber }: Props) {
  const [pending, startTransition] = useTransition();
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const handleSync = () => {
    setMsg(null);
    const fd = new FormData();
    fd.set('memberId', memberId);
    startTransition(async () => {
      const res = await syncAuthEmailAction(fd);
      if (res?.error) {
        setMsg({ ok: false, text: res.error });
      } else {
        setMsg({ ok: true, text: res?.message ?? serviceNumber + ' is in sync.' });
      }
    });
  };

  return (
    <div className="flex flex-col items-start sm:items-end gap-1 shrink-0">
      <Button
        type="button"
        size="sm"
        variant="outline"
        onClick={handleSync}
        disabled={pending}
        className="border-emerald-300 text-emerald-800 hover:bg-emerald-50"
      >
        {pending ? (
          <Loader2 className="h-3.5 w-3.5 mr-1 animate-spin" />
        ) : (
          <RefreshCw className="h-3.5 w-3.5 mr-1" />
        )}
        Sync login email
      </Button>
      {msg && (
        <div className="flex items-center gap-1 text-xs">
          {msg.ok ? (
            <CheckCircle2 className="h-3 w-3 text-emerald-700" />
          ) : (
            <AlertCircle className="h-3 w-3 text-destructive" />
          )}
          <span className={msg.ok ? 'text-emerald-700' : 'text-destructive'}>{msg.text}</span>
        </div>
      )}
    </div>
  );
}
