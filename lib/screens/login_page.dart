import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../app_state.dart'; // TAMBAHAN

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool isLoading = false;

  Future<void> loginWithGoogle() async {
    setState(() => isLoading = true);

    try {
      // 1. Tampilkan dialog pilih akun Google
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      // Pengguna menutup dialog tanpa memilih akun
      if (googleUser == null) return;

      // 2. Ambil token autentikasi
      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      // 3. Buat credential untuk Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Login ke Firebase.
      // Tidak perlu Navigator: StreamBuilder di main.dart
      // otomatis menampilkan HomePage setelah login berhasil.
      // Kode lama (dipertahankan sebagai komentar):
      // await FirebaseAuth.instance.signInWithCredential(credential);

      // TAMBAHAN: simpan hasil login agar data akun bisa dipakai
      final cred = await FirebaseAuth.instance.signInWithCredential(credential);

      // 5. TAMBAHAN: isi profil (nama & email) dari akun Google
      final user = cred.user;
      if (user != null) {
        await AppState.instance.syncFromGoogle(user);
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('FIREBASE AUTH ERROR: ${e.code} | ${e.message}'); // TAMBAHAN
      _showMessage('Login gagal: ${e.message}');
    } catch (e, stackTrace) {
      debugPrint('LOGIN ERROR: $e'); // TAMBAHAN
      debugPrint('STACK TRACE: $stackTrace'); // TAMBAHAN
      _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundImage: AssetImage('assets/logoOrangtua.jpeg'),
              ),
              const SizedBox(height: 20),
              const Text(
                'Orang tua Delivery',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pesan makanan favoritmu',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 60),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: isLoading ? null : loginWithGoogle,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.g_mobiledata, size: 32),
                  label: Text(
                    isLoading ? 'Memproses...' : 'Masuk dengan Google',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}