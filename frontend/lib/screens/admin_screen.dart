import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/admin_service.dart';
import 'login_screen.dart';

String _rupiah(int angka) {
  final s = angka.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp$buf';
}

class AdminScreen extends StatelessWidget {
  final String nama;

  const AdminScreen({super.key, required this.nama});

  void _keluar(BuildContext context) {
    ApiService.token = null;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Panel Admin • $nama'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Keluar',
              onPressed: () => _keluar(context),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'Ringkasan'),
              Tab(icon: Icon(Icons.receipt_long), text: 'Pesanan'),
              Tab(icon: Icon(Icons.people), text: 'Pengguna'),
              Tab(icon: Icon(Icons.local_shipping), text: 'Driver'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _RingkasanTab(),
            _PesananTab(),
            _PenggunaTab(),
            _DriverTab(),
          ],
        ),
      ),
    );
  }
}

// Widget umum: memuat data dari API lalu membangun tampilan
class _MuatData extends StatefulWidget {
  final Future<Map<String, dynamic>> Function() ambil;
  final Widget Function(
    BuildContext context,
    Map<String, dynamic> data,
    Future<void> Function() muatUlang,
  ) bangun;

  const _MuatData({required this.ambil, required this.bangun});

  @override
  State<_MuatData> createState() => _MuatDataState();
}

class _MuatDataState extends State<_MuatData> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final hasil = await widget.ambil();
      if (!mounted) return;
      if (hasil['berhasil'] == true) {
        setState(() {
          _data = hasil;
          _error = null;
          _loading = false;
        });
      } else {
        setState(() {
          _error = hasil['error'] ?? 'Gagal memuat data';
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() => _loading = true);
                _muat();
              },
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    return widget.bangun(context, _data!, _muat);
  }
}

// TAB 1: RINGKASAN
class _RingkasanTab extends StatelessWidget {
  const _RingkasanTab();

  Widget _baris(IconData ikon, Color warna, String judul, String nilai) {
    return Card(
      child: ListTile(
        leading: Icon(ikon, color: warna, size: 30),
        title: Text(judul),
        trailing: Text(
          nilai,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _MuatData(
      ambil: AdminService.adminStats,
      bangun: (context, data, muatUlang) {
        final s = data['statistik'] as Map<String, dynamic>;
        return RefreshIndicator(
          onRefresh: muatUlang,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _baris(Icons.people, Colors.blue, 'Total pengguna',
                  '${s['total_user']}'),
              _baris(Icons.local_shipping, Colors.orange, 'Total driver',
                  '${s['total_driver']}'),
              _baris(Icons.receipt_long, Colors.purple, 'Total pesanan',
                  '${s['total_pesanan']}'),
              _baris(Icons.check_circle, Colors.green, 'Pesanan selesai',
                  '${s['selesai']}'),
              _baris(Icons.cancel, Colors.red, 'Pesanan dibatalkan',
                  '${s['dibatalkan']}'),
              _baris(
                Icons.payments,
                Colors.green,
                'Pendapatan (lunas)',
                _rupiah(int.tryParse('${s['pendapatan']}') ?? 0),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Tarik ke bawah untuk memuat ulang',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// TAB 2: PESANAN
class _PesananTab extends StatelessWidget {
  const _PesananTab();

  String _namaStatus(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu';
      case 'menuju_lokasi':
        return 'Menuju lokasi';
      case 'dalam_perjalanan':
        return 'Dalam perjalanan';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color _warna(String status) {
    if (status == 'selesai') return Colors.green;
    if (status == 'dibatalkan') return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return _MuatData(
      ambil: AdminService.adminPesanan,
      bangun: (context, data, muatUlang) {
        final daftar = data['orders'] as List<dynamic>;
        if (daftar.isEmpty) {
          return const Center(child: Text('Belum ada pesanan'));
        }
        return RefreshIndicator(
          onRefresh: muatUlang,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: daftar.length,
            itemBuilder: (context, i) {
              final o = daftar[i] as Map<String, dynamic>;
              final status = '${o['status'] ?? ''}';
              final lunas = o['status_bayar'] == 'lunas';
              final biaya = int.tryParse('${o['biaya']}') ?? 0;
              final jarak = double.tryParse('${o['jarak_km']}') ?? 0;
              final tanggal = '${o['created_at'] ?? ''}'.split('T').first;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.local_shipping,
                      color: Colors.orange),
                  title: Text('Pesanan No. ${o['id']} • ${o['nama_user']}'),
                  subtitle: Text(
                    'Driver: ${o['nama_driver'] ?? '-'}\n'
                    '${jarak.toStringAsFixed(1)} km • ${_rupiah(biaya)}\n'
                    '$tanggal • ${lunas ? 'Lunas' : 'Belum dibayar'}',
                  ),
                  isThreeLine: true,
                  trailing: Text(
                    _namaStatus(status),
                    style: TextStyle(
                      color: _warna(status),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// TAB 3: PENGGUNA
class _PenggunaTab extends StatelessWidget {
  const _PenggunaTab();

  @override
  Widget build(BuildContext context) {
    return _MuatData(
      ambil: AdminService.adminPengguna,
      bangun: (context, data, muatUlang) {
        final daftar = data['users'] as List<dynamic>;
        return RefreshIndicator(
          onRefresh: muatUlang,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: daftar.length,
            itemBuilder: (context, i) {
              final u = daftar[i] as Map<String, dynamic>;
              final nama = '${u['nama'] ?? '?'}';
              final role = '${u['role'] ?? 'user'}';
              final tanggal = '${u['created_at'] ?? ''}'.split('T').first;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFF6F00),
                    child: Text(
                      nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(nama),
                  subtitle: Text('${u['email']}\nBergabung $tanggal'),
                  isThreeLine: true,
                  trailing: Chip(
                    label: Text(role),
                    backgroundColor: role == 'admin'
                        ? const Color(0xFFFFE0B2)
                        : const Color(0xFFE3F2FD),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// TAB 4: DRIVER
class _DriverTab extends StatelessWidget {
  const _DriverTab();

  Future<void> _tambah(
    BuildContext context,
    Future<void> Function() muatUlang,
  ) async {
    final namaC = TextEditingController();
    final platC = TextEditingController();
    final teleponC = TextEditingController();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah driver'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaC,
                decoration: const InputDecoration(labelText: 'Nama driver'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: platC,
                decoration: const InputDecoration(labelText: 'Plat towing'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: teleponC,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telepon'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    final nama = namaC.text.trim();
    final plat = platC.text.trim();
    final telepon = teleponC.text.trim();
    namaC.dispose();
    platC.dispose();
    teleponC.dispose();

    if (simpan != true) return;
    if (!context.mounted) return;

    if (nama.isEmpty || plat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan plat towing wajib diisi')),
      );
      return;
    }

    try {
      final hasil = await AdminService.adminTambahDriver(
        nama: nama,
        platTowing: plat,
        telepon: telepon.isEmpty ? null : telepon,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hasil['berhasil'] == true
              ? 'Driver ditambahkan'
              : (hasil['error'] ?? 'Gagal menambah driver')),
        ),
      );
      muatUlang();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  Future<void> _ubahOnline(
    BuildContext context,
    int id,
    Future<void> Function() muatUlang,
  ) async {
    try {
      final hasil = await AdminService.adminUbahOnline(id);
      if (!context.mounted) return;
      if (hasil['berhasil'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(hasil['error'] ?? 'Gagal mengubah status')),
        );
      }
      muatUlang();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _MuatData(
      ambil: AdminService.adminDriver,
      bangun: (context, data, muatUlang) {
        final daftar = data['drivers'] as List<dynamic>;
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _tambah(context, muatUlang),
            icon: const Icon(Icons.add),
            label: const Text('Driver'),
          ),
          body: RefreshIndicator(
            onRefresh: muatUlang,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: daftar.length,
              itemBuilder: (context, i) {
                final d = daftar[i] as Map<String, dynamic>;
                final id = d['id'] as int;
                final online = d['online'] == true;
                final rating = double.tryParse('${d['rating']}') ?? 0;
                return Card(
                  child: SwitchListTile(
                    value: online,
                    onChanged: (_) => _ubahOnline(context, id, muatUlang),
                    secondary: const Icon(Icons.local_shipping,
                        color: Colors.orange),
                    title: Text('${d['nama']}'),
                    subtitle: Text(
                      '${d['plat_towing'] ?? '-'} • ${d['jenis_towing'] ?? '-'}\n'
                      'Rating ${rating.toStringAsFixed(1)} • '
                      '${d['total_trip'] ?? 0} perjalanan\n'
                      '${online ? 'Online' : 'Offline'}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}