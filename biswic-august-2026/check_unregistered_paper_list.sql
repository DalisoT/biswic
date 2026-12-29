-- check_unregistered_paper_list.sql
-- Identifies which paper-list members are NOT yet registered in the app.
-- =============================================================================

WITH paper_list AS (
  SELECT unnest(ARRAY[
    -- July list (49 entries)
    '106147', '106302', '105638', '106759', '104797', '104905', '104879',
    '105079', '105370', '104760', '104865', '105257', '105358', '106180',
    '105725', '106481', '105734', '106366', '105046', '106708', '106788',
    '105600', '106312', '105242', '104784', '105801', '105716', '106593',
    '106108', '106324', '106641', '105065', '106809', '106075', '105346',
    '104914', '106529', '105152', '105399', '105099', '105636', '104969',
    '106633', '106288', '106000', '105294', '106140', '104916',
    -- August list unique adds (Siwale/Suchilila 106708 already in July, but
    -- no other August-only entries beyond the 2 K200 catch-ups 106010 and 105469)
    '106010', '105469'
  ]) AS svc
)
SELECT pl.svc AS missing_service_number
FROM paper_list pl
LEFT JOIN "User" u ON u."serviceNumber" = pl.svc
WHERE u.id IS NULL
ORDER BY pl.svc::int;
