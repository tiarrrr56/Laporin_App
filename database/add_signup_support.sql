-- Apply once to an existing Laporin database to create a pelapor profile
-- automatically for existing Auth users and whenever a user signs up.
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
WHERE NOT EXISTS (
  SELECT 1 FROM public.profiles
  WHERE profiles.id = users.id
)
ON CONFLICT (id) DO NOTHING;
