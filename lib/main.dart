import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pages/login_page.dart';

// Ganti nilai di bawah ini dengan URL dan key publik proyek Supabase kamu
const String supabaseUrl = 'https://fwicxwtzxpocwfelrzez.supabase.co';
const String supabaseAnonKey = 'sb_publishable_9mdTTbUzvFZOklh8srulgg_WlFeUGUH';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );
  runApp(const LaporinApp());
}

class LaporinApp extends StatelessWidget {
  const LaporinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laporin - Bank Mandiri Area Samarinda',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF003D79),
          brightness: Brightness.light,
        ).copyWith(
          primary: const Color(0xFF003D79),
          onPrimary: Colors.white,
          secondary: const Color(0xFFF3B200),
          onSecondary: Colors.black,
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}
