-- Grant only the photo-column privileges needed by the app.
-- Existing reports RLS policies continue to control which rows can be changed.
GRANT INSERT (foto_url)
  ON TABLE public.reports TO authenticated;

GRANT UPDATE (foto_selesai_url)
  ON TABLE public.reports TO authenticated;
