import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/report_model.dart';
import '../models/report_status_log_model.dart';
import '../models/user_profile.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;

  Future<AuthResponse> login(String email, String password) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String namaLengkap,
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'nama_lengkap': namaLengkap.trim()},
    );
  }

  Future<void> logout() => _client.auth.signOut();

  Future<UserProfile> getCurrentProfile() async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Pengguna belum login.');

    final profile = await _client
        .from('profiles')
        .select('nama_lengkap, role')
        .eq('id', userId)
        .maybeSingle();

    if (profile == null) {
      throw StateError(
        'Profil tidak ditemukan. Jalankan database/add_signup_support.sql '
        'di Supabase SQL Editor untuk membuat profil akun yang belum terdaftar.',
      );
    }

    final name = profile['nama_lengkap'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Nama lengkap profil tidak valid.');
    }

    return UserProfile(
      namaLengkap: name.trim(),
      role: UserRole.fromSupabase(profile['role']),
    );
  }

  Future<UserRole> getUserRole() async => (await getCurrentProfile()).role;

  Future<List<ReportModel>> fetchReports() async {
    final data = await _client
        .from('reports')
        .select()
        .order('created_at', ascending: false);

    return (data as List)
        .map((item) => ReportModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<ReportStatusLogModel>> fetchStatusLogs(String reportId) async {
    final data = await _client
        .from('report_status_logs')
        .select()
        .eq('report_id', reportId)
        .order('changed_at', ascending: true);

    return (data as List)
        .map(
          (item) => ReportStatusLogModel.fromMap(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<String> uploadReportPhoto(XFile file, String folder) async {
    final folderName = folder.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(folderName)) {
      throw ArgumentError.value(folder, 'folder', 'Folder foto tidak valid.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw StateError('File foto kosong.');

    final mimeType = file.mimeType;
    final originalExtension = file.name.contains('.')
        ? file.name.substring(file.name.lastIndexOf('.')).toLowerCase()
        : '';
    final extension = switch (mimeType) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/heic' => '.heic',
      'image/heif' => '.heif',
      'image/gif' => '.gif',
      'image/jpeg' => '.jpg',
      _ => switch (originalExtension) {
          '.png' ||
          '.webp' ||
          '.heic' ||
          '.heif' ||
          '.gif' =>
            originalExtension,
          '.jpeg' || '.jpg' => '.jpg',
          _ => '.jpg',
        },
    };
    final contentType = mimeType != null && mimeType.startsWith('image/')
        ? mimeType
        : switch (extension) {
            '.png' => 'image/png',
            '.webp' => 'image/webp',
            '.heic' => 'image/heic',
            '.heif' => 'image/heif',
            '.gif' => 'image/gif',
            _ => 'image/jpeg',
          };
    final uniqueName = '${DateTime.now().toUtc().microsecondsSinceEpoch}_'
        '${Random.secure().nextInt(0x7fffffff).toRadixString(16)}$extension';
    final objectPath = '$folderName/$uniqueName';
    final bucket = _client.storage.from('report-photos');

    await bucket.uploadBinary(
      objectPath,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );

    return bucket.getPublicUrl(objectPath);
  }

  Future<void> addReport({
    required String judul,
    required String lokasi,
    required String deskripsi,
    String? fotoUrl,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Pengguna belum login.');
    final profile = await getCurrentProfile();
    if (profile.role != UserRole.pelapor) {
      throw StateError('Hanya pelapor yang dapat membuat laporan.');
    }

    final report = <String, dynamic>{
      'user_id': userId,
      'judul': judul.trim(),
      'lokasi': lokasi.trim(),
      'deskripsi': deskripsi.trim(),
    };
    if (fotoUrl != null && fotoUrl.trim().isNotEmpty) {
      report['foto_url'] = fotoUrl.trim();
    }

    final insertedReport =
        await _client.from('reports').insert(report).select('id').single();
    await _insertStatusLog(
      reportId: insertedReport['id'] as String,
      changedBy: userId,
      changedByName: profile.namaLengkap,
      statusBaru: 'menunggu',
    );
  }

  Future<void> updateReport({
    required String id,
    required String judul,
    required String lokasi,
    required String deskripsi,
    String? fotoUrl,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Pengguna belum login.');

    final profile = await getCurrentProfile();
    if (profile.role != UserRole.pelapor) {
      throw StateError('Hanya pelapor yang dapat mengedit laporan.');
    }

    final existingReport = await _client
        .from('reports')
        .select('user_id, status')
        .eq('id', id)
        .maybeSingle();
    if (existingReport == null ||
        existingReport['user_id'] != userId ||
        existingReport['status'] != 'menunggu') {
      throw StateError(
        'Laporan hanya dapat diedit oleh pemilik saat status masih menunggu.',
      );
    }

    final updates = <String, dynamic>{
      'judul': judul.trim(),
      'lokasi': lokasi.trim(),
      'deskripsi': deskripsi.trim(),
    };
    if (fotoUrl != null && fotoUrl.trim().isNotEmpty) {
      updates['foto_url'] = fotoUrl.trim();
    }

    final updatedReport = await _client
        .from('reports')
        .update(updates)
        .eq('id', id)
        .eq('user_id', userId)
        .eq('status', 'menunggu')
        .select('id')
        .maybeSingle();
    if (updatedReport == null) {
      throw StateError(
        'Laporan sudah berubah atau tidak lagi dapat diedit.',
      );
    }
  }

  Future<void> deleteReport(String reportId) async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Pengguna belum login.');

    final profile = await getCurrentProfile();
    final deletedReport = switch (profile.role) {
      UserRole.pelapor => await _client
          .from('reports')
          .delete()
          .eq('id', reportId)
          .eq('user_id', userId)
          .eq('status', 'menunggu')
          .select('id')
          .maybeSingle(),
      UserRole.petugas => await _client
          .from('reports')
          .delete()
          .eq('id', reportId)
          .eq('status', 'selesai')
          .select('id')
          .maybeSingle(),
    };
    if (deletedReport == null) {
      final errorMessage = profile.role == UserRole.pelapor
          ? 'Laporan hanya dapat dihapus pemilik saat status masih menunggu.'
          : 'Petugas hanya dapat menghapus laporan yang sudah selesai.';
      throw StateError(errorMessage);
    }
  }

  Future<void> updateReportStatus({
    required String reportId,
    required String status,
    String? fotoSelesaiUrl,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Pengguna belum login.');

    final profile = await getCurrentProfile();
    if (profile.role != UserRole.petugas) {
      throw StateError('Hanya petugas yang dapat mengubah status laporan.');
    }
    if (!const {'menunggu', 'diproses', 'selesai'}.contains(status)) {
      throw ArgumentError.value(
          status, 'status', 'Status laporan tidak valid.');
    }

    final existingReport = await _client
        .from('reports')
        .select('status')
        .eq('id', reportId)
        .maybeSingle();
    if (existingReport == null) {
      throw StateError('Laporan tidak ditemukan.');
    }
    final statusLama = existingReport['status'] as String;
    if (statusLama == status) return;
    final nextStatus = switch (statusLama) {
      'menunggu' => 'diproses',
      'diproses' => 'selesai',
      _ => null,
    };
    if (status != nextStatus) {
      throw StateError('Urutan perubahan status laporan tidak valid.');
    }

    final updates = <String, dynamic>{'status': status};
    if (status == 'selesai' &&
        fotoSelesaiUrl != null &&
        fotoSelesaiUrl.trim().isNotEmpty) {
      updates['foto_selesai_url'] = fotoSelesaiUrl.trim();
    }

    final updatedReport = await _client
        .from('reports')
        .update(updates)
        .eq('id', reportId)
        .eq('status', statusLama)
        .select('id')
        .maybeSingle();
    if (updatedReport == null) {
      throw StateError('Status laporan berubah sebelum pembaruan tersimpan.');
    }

    await _insertStatusLog(
      reportId: reportId,
      changedBy: userId,
      changedByName: profile.namaLengkap,
      statusLama: statusLama,
      statusBaru: status,
    );
  }

  Future<void> _insertStatusLog({
    required String reportId,
    required String changedBy,
    required String changedByName,
    required String statusBaru,
    String? statusLama,
  }) async {
    await _client.from('report_status_logs').insert({
      'report_id': reportId,
      'changed_by': changedBy,
      'changed_by_name': changedByName,
      'status_lama': statusLama,
      'status_baru': statusBaru,
      'changed_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
