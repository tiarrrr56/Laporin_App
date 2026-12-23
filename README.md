# Laporin

Aplikasi pelaporan fasilitas internal untuk **PT Bank Mandiri (Persero) Tbk Area Samarinda**. Sistem ini berfokus pada satu lokasi area kantor yang membawahi seluruh cabang di Area Samarinda, bukan pelaporan per cabang. Pengguna dapat mengirim laporan berisi judul, lokasi, dan deskripsi, sementara Tim General Affairs menindaklanjuti laporan melalui status.

## Role pengguna

- **Karyawan (`pelapor`)**: masuk, melihat semua laporan, membuat laporan, serta mengedit atau menghapus laporannya sendiri selama status masih *Menunggu*.
- **Tim General Affairs (`petugas`)**: masuk, melihat semua laporan, mengubah status dari *Menunggu* ke *Diproses* lalu *Selesai*, mencatat riwayat perubahannya, dan secara manual menghapus laporan berstatus *Selesai*.

## Teknologi

- Flutter dan Dart dengan Material 3.
- `image_picker` untuk memilih foto kerusakan dan foto bukti penyelesaian.
- Supabase Auth untuk login.
- Supabase PostgreSQL, Supabase Storage, dan Row Level Security (RLS) untuk profil dan laporan.

## Struktur aplikasi

- `lib/models/`: model profil dan laporan.
- `lib/services/supabase_service.dart`: autentikasi, akses data laporan, dan riwayat status Supabase.
- `lib/pages/`: login, beranda, form laporan, dan detail laporan.
- `lib/widgets/`: komponen status laporan.
- `database/schema.sql`: tabel dan kebijakan akses database.

## Menyiapkan Supabase

1. Buat proyek di [Supabase](https://supabase.com).
2. Buka **SQL Editor**, tinjau peringatan di awal `database/schema.sql`, lalu jalankan skema tersebut.
   **Skema ini bersifat reset dan menghapus data laporan serta tabel KasKu lama** (`transactions`, `monthly_dues`, dan `dues_payments`) juga data `profiles`. Akun di Supabase Auth tidak dihapus. Jangan jalankan pada database berisi data yang ingin dipertahankan.
3. Jika database Laporin sudah dibuat sebelumnya, jalankan `database/add_signup_support.sql` di SQL Editor. Skrip ini tidak menghapus data; skrip ini membuat profil untuk akun Auth yang belum memilikinya dan memasang trigger untuk pendaftaran baru.
4. Pengguna bisa mendaftar dari halaman login. Akun baru otomatis mendapat role `pelapor` (Karyawan). Untuk menjadikan akun sebagai `petugas` (Tim General Affairs), ubah role profil melalui SQL Editor setelah mendaftar:
   ```sql
   UPDATE public.profiles
   SET role = 'petugas'
   WHERE id = 'USER_UID_DARI_AUTHENTICATION';
   ```
   Untuk akun Auth lama yang belum memiliki profil, tambahkan baris `profiles` dengan `id` yang sama dengan UUID akun.
5. Nilai `supabaseUrl` dan key publik di `lib/main.dart` dipertahankan dari konfigurasi workspace. Untuk menggunakan proyek Supabase berbeda, sesuaikan dengan URL dan publishable/anon key proyek tersebut. Jangan masukkan `service_role` key ke aplikasi.
6. Buat bucket publik Supabase Storage bernama `report-photos`. Pastikan kebijakan Storage mengizinkan pengguna terautentikasi mengunggah foto; bucket publik mengizinkan URL foto dibaca, tetapi tidak otomatis memberi izin unggah. Foto disimpan di folder `before/` atau `after/`, lalu URL-nya dicatat pada kolom `foto_url` dan `foto_selesai_url` di tabel `reports`. Kedua kolom tersebut harus tersedia pada database.
7. Pada database yang sudah memiliki kedua kolom foto, jalankan `database/add_report_photo_permissions.sql` di SQL Editor. Skrip ini hanya memberi hak insert/update pada kolom foto yang diperlukan; kebijakan RLS laporan tidak diubah.
8. Jika tabel `report_status_logs` sudah dibuat, jalankan atau jalankan ulang `database/add_report_edit_and_status_logs.sql`. Skrip ini menambah akses edit/hapus laporan milik pelapor saat status `menunggu`, penghapusan manual laporan berstatus `selesai` oleh petugas, serta akses baca/tulis log status; kebijakan alur status tetap digunakan.

## Menjalankan aplikasi

```shell
flutter pub get
flutter run
```

Pilih perangkat Android, Windows, atau browser yang terdeteksi oleh Flutter.
