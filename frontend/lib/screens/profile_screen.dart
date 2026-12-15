import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _namaController = TextEditingController();
  final _teleponController = TextEditingController();

  final Color orange = const Color(0xFFFF6F00);

  String _email = '';
  String _bergabung = '';

  bool _loading = true;
  bool _menyimpan = false;
  bool _editMode = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  // MEMUAT DATA PROFIL
  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final hasil = await ApiService.ambilProfil();

      if (!mounted) return;

      if (hasil['berhasil'] == true) {
        final u = hasil['user'] as Map<String, dynamic>;

        setState(() {
          _namaController.text = '${u['nama'] ?? ''}';
          _teleponController.text = '${u['telepon'] ?? ''}';
          _email = '${u['email'] ?? ''}';

          final tanggal = '${u['created_at'] ?? ''}';
          _bergabung = tanggal.contains('T')
              ? tanggal.split('T').first
              : tanggal;

          _loading = false;
        });
      } else {
        setState(() {
          _error = hasil['error'] ?? 'Gagal memuat profil';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Tidak bisa terhubung ke server';
        _loading = false;
      });
    }
  }

  // MENYIMPAN PERUBAHAN PROFIL
  Future<void> _simpan() async {
    final nama = _namaController.text.trim();
    final telepon = _teleponController.text.trim();

    if (nama.isEmpty) {
      _pesan('Nama wajib diisi');
      return;
    }

    if (telepon.isEmpty) {
      _pesan('Nomor telepon wajib diisi');
      return;
    }

    setState(() => _menyimpan = true);

    try {
      final hasil = await ApiService.ubahProfil(nama: nama, telepon: telepon);

      if (!mounted) return;

      setState(() => _menyimpan = false);

      if (hasil['berhasil'] == true) {
        setState(() => _editMode = false);
        _pesan('Profil berhasil diperbarui');
      } else {
        _pesan(hasil['error'] ?? 'Gagal menyimpan profil');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _menyimpan = false);
      _pesan('Tidak bisa terhubung ke server');
    }
  }

  // PESAN NOTIFIKASI
  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        behavior: SnackBarBehavior.floating,
        backgroundColor: orange,
      ),
    );
  }

  // LOGOUT
  void _keluar() {
    ApiService.token = null;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // WIDGET INPUT
  Widget _input({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      enabled: _editMode,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: orange),
        filled: true,
        fillColor: _editMode ? Colors.white : Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: orange, width: 1.5),
        ),
      ),
    );
  }

  // INFORMASI PROFIL
  Widget _informasi({
    required IconData icon,
    required String judul,
    required String isi,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: orange.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: orange),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 4),
              Text(
                isi.isEmpty ? '-' : isi,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: orange,
        foregroundColor: Colors.white,
        title: const Text(
          'Profil Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _loading ? null : _muat,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang profil',
          ),
        ],
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: orange));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 65, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _muat,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final inisial = _namaController.text.isNotEmpty
        ? _namaController.text[0].toUpperCase()
        : '?';

    return RefreshIndicator(
      onRefresh: _muat,
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // KARTU PROFIL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: orange,
                    child: Text(
                      inisial,
                      style: const TextStyle(
                        fontSize: 36,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _namaController.text,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(_email, style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: orange.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Pengguna TowingKu',
                      style: TextStyle(
                        color: orange,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // INFORMASI AKUN
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Akun',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  _informasi(
                    icon: Icons.email_outlined,
                    judul: 'Email',
                    isi: _email,
                  ),

                  const SizedBox(height: 20),

                  _informasi(
                    icon: Icons.calendar_month,
                    judul: 'Bergabung Sejak',
                    isi: _bergabung,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // FORM EDIT PROFIL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Data Pribadi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 20),

                  _input(
                    label: 'Nama Lengkap',
                    icon: Icons.person_outline,
                    controller: _namaController,
                  ),

                  const SizedBox(height: 16),

                  _input(
                    label: 'Nomor Telepon',
                    icon: Icons.phone_android,
                    controller: _teleponController,
                    keyboardType: TextInputType.phone,
                  ),

                  const SizedBox(height: 20),

                  // TOMBOL EDIT
                  if (!_editMode)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _editMode = true);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit Profil'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                  // TOMBOL SIMPAN DAN BATAL
                  if (_editMode) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _menyimpan ? null : _simpan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _menyimpan
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text('Simpan Perubahan'),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: OutlinedButton(
                        onPressed: _menyimpan
                            ? null
                            : () {
                                setState(() {
                                  _editMode = false;
                                });
                                _muat();
                              },
                        child: const Text('Batal'),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // TOMBOL LOGOUT
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _keluar,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            Text(
              'TowingKu - Bantuan Kendaraan Anda',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
