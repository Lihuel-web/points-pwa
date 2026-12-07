-- ================================================================
-- Migration: 10_allow_negative_local_remaining.sql
-- Remove GREATEST(..., 0) clamp in team_local_remaining so negative
-- local balances display across leaderboards and panels.
-- ================================================================

CREATE OR REPLACE VIEW public.team_local_remaining
WITH (security_invoker = on)
AS
SELECT
  lt.id                  AS local_team_id,
  pg.id                  AS pool_team_id,
  COALESCE(pb.points, 0) AS pool_points,
  COALESCE(ls.spent, 0)  AS spent_by_local,
  (
    COALESCE(pb.points, 0)
    + COALESCE(
        (SELECT SUM(t.delta)
         FROM   public.team_pool_tx t
         WHERE  t.local_team_id = lt.id
           AND  t.tx_type       = 'local_earn'),
        0
      )
  ) - COALESCE(ls.spent, 0) AS pool_remaining
FROM      public.teams lt
JOIN      public.teams pg
      ON  pg.id    = lt.parent_global_id
     AND  lt.scope = 'local'
     AND  pg.scope = 'global'
LEFT JOIN public.team_pool_balances pb
      ON  pb.pool_team_id = pg.id
LEFT JOIN public.team_local_spend ls
      ON  ls.local_team_id = lt.id;

ALTER VIEW public.team_local_remaining OWNER TO postgres;
