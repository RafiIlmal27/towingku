import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import 'tracking_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _orders = [];

  final Color _oranye = const Color(0xFFFF6F00);

  final List<Map<String, String>> _banks = [
    {'nama': 'BCA', 'kode': '014'},
    {'nama': 'BNI', 'kode': '009'},
    {'nama': 'BRI', 'kode': '002'},
    {'nama': 'Mandiri', 'kode': '008'},
    {'nama': 'BSI', 'kode': '451'},
  ];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final hasil = await ApiService.ambilRiwayat();

      if (!mounted) return;

      if (hasil['berhasil'] == true) {
        setState(() {
          _orders = hasil['orders'] as List<dynamic>;
          _loading = false;
        });
      } else {
        setState(() {
          _error = hasil['error'] ?? 'Gagal memuat riwayat';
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

  // MEMILIH METODE PEMBAYARAN
  Future<void> _bayar(int id, int biaya) async {
    final metode = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pilih metode pembayaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _opsiMetode(dialogContext, 'Tunai', Icons.payments, 'tunai'),
            _opsiMetode(
              dialogContext,
              'Transfer Bank',
              Icons.account_balance,
              'transfer',
            ),
            _opsiMetode(
              dialogContext,
              'E-Wallet',
              Icons.account_balance_wallet,
              'ewallet',
            ),
          ],
        ),
      ),
    );

    if (metode == null || !mounted) return;

    if (metode == 'transfer') {
      await _pilihBank(id, biaya);
    } else {
      await _konfirmasiUmum(id, metode);
    }
  }

  Widget _opsiMetode(
    BuildContext context,
    String nama,
    IconData ikon,
    String nilai,
  ) {
    return ListTile(
      leading: Icon(ikon, color: _oranye),
      title: Text(nama),
      onTap: () => Navigator.pop(context, nilai),
    );
  }

  // MEMILIH BANK
  Future<void> _pilihBank(int id, int biaya) async {
    final bank = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pilih Bank'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _banks.map((b) {
            return ListTile(
              leading: Icon(Icons.account_balance, color: _oranye),
              title: Text(b['nama']!),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(dialogContext, b),
            );
          }).toList(),
        ),
      ),
    );

    if (bank == null || !mounted) return;

    await _tampilkanVA(id, biaya, bank);
  }

  // MEMBUAT NOMOR VA SIMULASI
  String _buatVA(int id, String kode) {
    return '8808$kode${id.toString().padLeft(9, '0')}';
  }

  // MENAMPILKAN VIRTUAL ACCOUNT
  Future<void> _tampilkanVA(int id, int biaya, Map<String, String> bank) async {
    final nomorVA = _buatVA(id, bank['kode']!);
    final namaBank = bank['nama']!;

    final konfirmasi = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Virtual Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Icon(Icons.account_balance, color: _oranye, size: 48),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Bank $namaBank',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Nomor Virtual Account',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _oranye),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      nomorVA,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.copy, color: _oranye),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: nomorVA));

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nomor VA berhasil disalin'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Total Pembayaran'),
            const SizedBox(height: 5),
            Text(
              _rupiah(biaya),
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: _oranye,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ini adalah Virtual Account simulasi untuk '
              'keperluan demonstrasi aplikasi TowingKu. '
              'Tidak dapat digunakan untuk transfer sungguhan.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Saya Sudah Bayar'),
          ),
        ],
      ),
    );

    if (konfirmasi == true && mounted) {
      await _prosesPembayaran(id, 'Transfer Bank - $namaBank');
    }
  }

  // KONFIRMASI TUNAI DAN E-WALLET
  Future<void> _konfirmasiUmum(int id, String metode) async {
    final namaMetode = metode == 'tunai' ? 'Tunai' : 'E-Wallet';

    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pembayaran'),
        content: Text(
          'Apakah kamu ingin melanjutkan pembayaran '
          'menggunakan $namaMetode (simulasi)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );

    if (setuju == true && mounted) {
      await _prosesPembayaran(id, namaMetode);
    }
  }

  // MENGIRIM PEMBAYARAN KE BACKEND
  Future<void> _prosesPembayaran(int id, String metode) async {
    try {
      final hasil = await ApiService.bayarPesanan(id, metode);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasil['berhasil'] == true
                ? 'Pembayaran simulasi berhasil! Status Lunas.'
                : (hasil['error'] ?? 'Pembayaran gagal'),
          ),
        ),
      );

      await _muat();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  String _rupiah(int angka) {
    final s = angka.toString();
    final buf = StringBuffer();

    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(s[i]);
    }

    return 'Rp$buf';
  }

  String _namaStatus(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu driver';
      case 'diterima':
        return 'Driver diterima';
      case 'menuju_lokasi':
        return 'Driver menuju lokasi';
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

  Color _warnaStatus(String status) {
    if (status == 'selesai') return Colors.green;
    if (status == 'dibatalkan') return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _muat,
          ),
        ],
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text(_error!));
    }

    if (_orders.isEmpty) {
      return const Center(child: Text('Belum ada pesanan'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _orders.length,
      itemBuilder: (context, i) {
        final o = _orders[i] as Map<String, dynamic>;

        final id = int.tryParse('${o['id']}') ?? 0;
        final status = (o['status'] ?? '') as String;
        final lunas = o['status_bayar'] == 'lunas';
        final jarak = double.tryParse('${o['jarak_km']}') ?? 0;
        final biaya = int.tryParse('${o['biaya']}') ?? 0;

        final tanggal = '${o['created_at'] ?? ''}'.split('T').first;

        final kendaraan = '${o['jemput_alamat'] ?? ''}'.replaceFirst(
          'Kendaraan: ',
          '',
        );

        return Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.local_shipping, color: Colors.orange),
                title: Text('Pesanan #$id • $kendaraan'),
                subtitle: Text(
                  '${jarak.toStringAsFixed(1)} km • '
                  '${_rupiah(biaya)}\n'
                  '$tanggal • ${lunas ? 'Lunas' : 'Belum dibayar'}',
                ),
                isThreeLine: true,
                trailing: Text(
                  _namaStatus(status),
                  style: TextStyle(
                    color: _warnaStatus(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TrackingScreen(orderId: id),
                    ),
                  );
                },
              ),

              if (status == 'selesai' && !lunas)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _bayar(id, biaya),
                      icon: const Icon(Icons.payment),
                      label: const Text('Bayar Sekarang'),
                    ),
                  ),
                ),

              if (lunas)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'Pembayaran Lunas',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
