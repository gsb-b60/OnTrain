-- Deliver new notifications to subscribed clients.
--
-- Postgres only streams changes for tables that belong to the
-- `supabase_realtime` publication. The app subscribes to INSERT events on
-- `public.notifications` filtered by `user_id` (see
-- lib/repo/notificationRepository.dart), so the table must be a member.
--
-- Idempotent: safe to run on a project where realtime was already enabled
-- through the dashboard.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
      FROM pg_publication_tables
     WHERE pubname = 'supabase_realtime'
       AND schemaname = 'public'
       AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END
$$;
