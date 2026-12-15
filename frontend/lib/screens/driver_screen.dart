import 'package:flutter/material.dart';

import '../services/api_service.dart';

class DriverScreen extends StatefulWidget {
  final int orderId;

  const DriverScreen({super.key, required this.orderId});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  Map<String, dynamic>? _driver;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final hasil = await ApiService.ambilDriver(widget.orderId);
      if (!mounted) return;
      if (hasil['berhasil'] == true) {
        setState(() {
          _driver = hasil['driver'] as Map<String, dynamic>;
          _loading = false;
        });
      } else {
        setState(() {
          _error = hasil['error'] ?? 'Gagal memuat profil driver';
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

  Widget _baris(IconData ikon, String judul, String nilai) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFFF0E0),
          child: Icon(ikon, color: const Color(0xFFFF6F00)),
        ),
        title: Text(judul, style: const TextStyle(color: Colors.grey)),
        subtitle: Text(
          nilai,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Driver')),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _driver == null) {
      return Center(child: Text(_error ?? 'Data tidak tersedia'));
    }

    final d = _driver!;
    final nama = '${d['nama'] ?? '-'}';
    final inisial = nama.isNotEmpty ? nama[0].toUpperCase() : '?';
    final rating = double.tryParse('${d['rating']}') ?? 0;
    final trip = int.tryParse('${d['total_trip']}') ?? 0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: const Color(0xFFFF6F00),
                child: Text(
                  inisial,
                  style: const TextStyle(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                nama,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 22),
                  const SizedBox(width: 4),
                  Text(
                    rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text('  •  $trip perjalanan'),
                ],
              ),
              const SizedBox(height: 20),
              _baris(
                Icons.local_shipping,
                'Plat kendaraan towing',
                '${d['plat_towing'] ?? '-'}',
              ),
              _baris(
                Icons.build,
                'Jenis towing',
                '${d['jenis_towing'] ?? '-'}',
              ),
              _baris(Icons.phone, 'Nomor telepon', '${d['telepon'] ?? '-'}'),
            ],
          ),
        ),
      ),
    );
  }
}
