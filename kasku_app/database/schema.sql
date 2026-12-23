-- Laporin schema for Supabase.
-- WARNING: Running this script deletes existing reports and KasKu data.
DROP TABLE IF EXISTS public.reports;
DROP TABLE IF EXISTS public.transactions;
DROP TABLE IF EXISTS public.dues_payments;
DROP TABLE IF EXISTS public.monthly_dues;
DROP TABLE IF EXISTS public.profiles;

CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  nama_lengkap TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'pelapor'
    CHECK (role IN ('petugas', 'pelapor')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  judul TEXT NOT NULL,
  lokasi TEXT NOT NULL,
  deskripsi TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'menunggu'
    CHECK (status IN ('menunggu', 'diproses', 'selesai')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE OR REPLACE FUNCTION public.handle_new_laporin_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, nama_lengkap, role)
  VALUES (
    NEW.id,
    COALESCE(
      NULLIF(BTRIM(NEW.raw_user_meta_data ->> 'nama_lengkap'), ''),
      NULLIF(SPLIT_PART(COALESCE(NEW.email, ''), '@', 1), ''),
      'Pelapor'
    ),
    'pelapor'
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_laporin_user()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_laporin_user_created ON auth.users;
CREATE TRIGGER on_laporin_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_laporin_user();

INSERT INTO public.profiles (id, nama_lengkap, role)
SELECT
  users.id,
  COALESCE(
    NULLIF(BTRIM(users.raw_user_meta_data ->> 'nama_lengkap'), ''),
    NULLIF(SPLIT_PART(COALESCE(users.email, ''), '@', 1), ''),
    'Pelapor'
  ),
  'pelapor'
FROM auth.users AS users
ON CONFLICT (id) DO NOTHING;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read their own profile"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Authenticated users can read reports"
  ON public.reports FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Users can create their own reports"
  ON public.reports FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Only petugas can update report status"
  ON public.reports FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'petugas'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'petugas'
    )
  );

REVOKE ALL ON TABLE public.profiles FROM PUBLIC, anon, authenticated;
REVOKE ALL ON TABLE public.reports FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT ON TABLE public.profiles TO authenticated;
GRANT SELECT ON TABLE public.reports TO authenticated;
GRANT INSERT (user_id, judul, lokasi, deskripsi)
  ON TABLE public.reports TO authenticated;
GRANT UPDATE (status) ON TABLE public.reports TO authenticated;
