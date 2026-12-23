-- Apply to an existing Laporin database with report_status_logs already created.
-- Existing report-status RLS policy remains in place.
ALTER TABLE public.report_status_logs ENABLE ROW LEVEL SECURITY;

GRANT INSERT (user_id, judul, lokasi, deskripsi, foto_url)
  ON TABLE public.reports TO authenticated;
GRANT UPDATE (
  status,
  judul,
  lokasi,
  deskripsi,
  foto_url,
  foto_selesai_url
)
  ON TABLE public.reports TO authenticated;
GRANT DELETE ON TABLE public.reports TO authenticated;
GRANT SELECT, INSERT ON TABLE public.report_status_logs TO authenticated;

DROP POLICY IF EXISTS "Laporin pelapor update own pending report"
  ON public.reports;
CREATE POLICY "Laporin pelapor update own pending report"
  ON public.reports FOR UPDATE
  TO authenticated
  USING (
    auth.uid() = user_id
    AND status = 'menunggu'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'pelapor'
    )
  )
  WITH CHECK (
    auth.uid() = user_id
    AND status = 'menunggu'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'pelapor'
    )
  );

DROP POLICY IF EXISTS "Laporin pelapor delete own pending report"
  ON public.reports;
CREATE POLICY "Laporin pelapor delete own pending report"
  ON public.reports FOR DELETE
  TO authenticated
  USING (
    auth.uid() = user_id
    AND status = 'menunggu'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'pelapor'
    )
  );

DROP POLICY IF EXISTS "Laporin petugas delete completed report"
  ON public.reports;
CREATE POLICY "Laporin petugas delete completed report"
  ON public.reports FOR DELETE
  TO authenticated
  USING (
    status = 'selesai'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'petugas'
    )
  );

DROP POLICY IF EXISTS "Laporin read report status logs"
  ON public.report_status_logs;
CREATE POLICY "Laporin read report status logs"
  ON public.report_status_logs FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "Laporin insert report status logs"
  ON public.report_status_logs;
CREATE POLICY "Laporin insert report status logs"
  ON public.report_status_logs FOR INSERT
  TO authenticated
  WITH CHECK (
    changed_by = auth.uid()
    AND changed_at IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.profiles AS profile
      JOIN public.reports AS report
        ON report.id = report_status_logs.report_id
      WHERE profile.id = auth.uid()
        AND profile.nama_lengkap = report_status_logs.changed_by_name
        AND report.status = report_status_logs.status_baru
        AND (
          (
            profile.role = 'pelapor'
            AND report.user_id = auth.uid()
            AND report_status_logs.status_lama IS NULL
            AND report_status_logs.status_baru = 'menunggu'
          )
          OR (
            profile.role = 'petugas'
            AND (
              (
                report_status_logs.status_lama = 'menunggu'
                AND report_status_logs.status_baru = 'diproses'
              )
              OR (
                report_status_logs.status_lama = 'diproses'
                AND report_status_logs.status_baru = 'selesai'
              )
            )
          )
        )
    )
  );
