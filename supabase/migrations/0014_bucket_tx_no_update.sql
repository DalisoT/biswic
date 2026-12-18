-- =============================================================================
-- 0014 - BucketTransaction: block UPDATE of ledger rows
-- =============================================================================
-- The money ledger is append-only at the application layer: rows are inserted,
-- and when a contribution is voided or reallocated the old rows are deleted
-- and new ones posted inside the same transaction (clearBucketAllocations).
-- No code path edits an amount in place.
--
-- This trigger guarantees it at the database layer too: an UPDATE is refused
-- outright, so the only way to change a posted figure is to delete it and
-- post a new row, both of which are written to the AuditLog.
--
-- DELETE is deliberately NOT blocked: clearing and re-posting a contribution's
-- allocations is a normal (audited) operation.
-- =============================================================================

create or replace function public.prevent_bucket_tx_update()
returns trigger
language plpgsql
as $$
begin
  raise exception 'BucketTransaction is append-only (operation: %)', tg_op
    using errcode = 'P0001';
end;
$$;

drop trigger if exists bucket_tx_no_update on public."BucketTransaction";
create trigger bucket_tx_no_update
  before update on public."BucketTransaction"
  for each row execute function public.prevent_bucket_tx_update();
