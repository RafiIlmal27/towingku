import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'register_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _sembunyikan = true;

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _tampilPesan('Email dan password wajib diisi');
      return;
    }

    setState(() => _loading = true);

    try {
      final hasil = await ApiService.login(email: email, password: password);

      if (!mounted) return;

      if (hasil['berhasil'] == true) {
        final nama = hasil['user']['nama'];
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen(nama: nama)),
        );
        return;
      } else {
        _tampilPesan(hasil['error'] ?? 'Login gagal');
      }
    } catch (e) {
      if (!mounted) return;
      _tampilPesan('Tidak bisa terhubung ke server');
    }

    if (mounted) setState(() => _loading = false);
  }

  void _tampilPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Ilustrasi: jalanan, mobil mogok, dan truk towing
  Widget _ilustrasi() {
    return Container(
      height: 220,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF6F00), Color(0xFFFFB74D)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Stack(
        children: [
          // matahari
          Positioned(
            right: 30,
            top: 24,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.35),
              ),
            ),
          ),
          // awan
          Positioned(
            left: 24,
            top: 30,
            child: Icon(
              Icons.cloud,
              size: 48,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          // jalan
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(height: 70, color: const Color(0xFF455A64)),
          ),
          // garis putus-putus jalan
          Positioned(
            left: 0,
            right: 0,
            bottom: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                8,
                (_) => Container(
                  width: 28,
                  height: 5,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ),
          ),
          // mobil mogok
          const Positioned(
            left: 36,
            bottom: 56,
            child: Icon(
              Icons.directions_car,
              size: 72,
              color: Color(0xFFD32F2F),
            ),
          ),
          // tanda peringatan di atas mobil
          const Positioned(
            left: 52,
            bottom: 124,
            child: Icon(
              Icons.warning_amber_rounded,
              size: 34,
              color: Colors.yellow,
            ),
          ),
          // truk towing datang menolong
          const Positioned(
            right: 30,
            bottom: 56,
            child: Icon(Icons.local_shipping, size: 80, color: Colors.white),
          ),
          // judul
          const Positioned(
            left: 0,
            right: 0,
            top: 70,
            child: Column(
              children: [
                Text(
                  'TowingKu',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Kendaraan mogok? Kami datang menolong',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _ilustrasi(),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: _sembunyikan,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _sembunyikan
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _sembunyikan = !_sembunyikan),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _login,
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Masuk'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: const Text('Belum punya akun? Daftar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
