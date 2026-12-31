-- 0016 - Revoke PUBLIC execute on the 0015 RLS helpers
-- Apply in the Supabase SQL Editor (project ecazhcauszvmcttmpalu), after 0015.
--
-- 0015 created two SECURITY DEFINER helpers without revoking the default PUBLIC execute
-- privilege, so PostgREST RPC still let anon call can_read_learning_module(uuid), which
-- reads LearningModule past RLS. Every policy that calls either helper is to authenticated.
-- The app reads through Prisma as the table owner, and nothing in this repository calls the
-- two helpers directly. service_role also loses EXECUTE through this revoke; it does not
-- call them either.
-- =============================================================================

revoke execute on function public.is_committee_officer() from public;
revoke execute on function public.can_read_learning_module(uuid) from public;
grant execute on function public.is_committee_officer() to authenticated;
grant execute on function public.can_read_learning_module(uuid) to authenticated;
