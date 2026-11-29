import 'dart:async';
import 'chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/api_service.dart';
import 'driver_screen.dart';

class TrackingScreen extends StatefulWidget {
  final int orderId;

  const TrackingScreen({super.key, required this.orderId});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  Timer? _timer;
  Map<String, dynamic>? _order;
  Map<String, dynamic>? _driver;
  String? _error;
  bool _membatalkan = false;
  bool _membayar = false;

  @override
  void initState() {
    super.initState();
    _muat();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _muat());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final hasil = await ApiService.ambilPesanan(widget.orderId);
      if (!mounted) return;
      if (hasil['berhasil'] == true) {
        setState(() {
          _order = hasil['order'] as Map<String, dynamic>;
          _driver = hasil['driver'] as Map<String, dynamic>;
          _error = null;
        });
        final s = _order!['status'];
        if (s == 'dibatalkan' ||
            (s == 'selesai' && _order!['status_bayar'] == 'lunas')) {
          _timer?.cancel();
        }
      } else {
        setState(() => _error = hasil['error'] ?? 'Gagal memuat pesanan');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Tidak bisa terhubung ke server');
    }
  }

  Future<void> _batalkan() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text('Pesanan yang dibatalkan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _membatalkan = true);
    try {
      final hasil = await ApiService.batalkanPesanan(widget.orderId);
      if (!mounted) return;
      setState(() => _membatalkan = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasil['berhasil'] == true
                ? 'Pesanan dibatalkan'
                : (hasil['error'] ?? 'Gagal membatalkan'),
          ),
        ),
      );
      _muat();
    } catch (e) {
      if (!mounted) return;
      setState(() => _membatalkan = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  Future<void> _bayar() async {
    final metode = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Pilih metode pembayaran'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'tunai'),
            child: const ListTile(
              leading: Icon(Icons.payments),
              title: Text('Tunai'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'transfer'),
            child: const ListTile(
              leading: Icon(Icons.account_balance),
              title: Text('Transfer Bank'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'ewallet'),
            child: const ListTile(
              leading: Icon(Icons.account_balance_wallet),
              title: Text('E-Wallet'),
            ),
          ),
        ],
      ),
    );
    if (metode == null) return;

    setState(() => _membayar = true);
    try {
      final hasil = await ApiService.bayarPesanan(widget.orderId, metode);
      if (!mounted) return;
      setState(() => _membayar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasil['berhasil'] == true
                ? 'Pembayaran berhasil'
                : (hasil['error'] ?? 'Pembayaran gagal'),
          ),
        ),
      );
      _muat();
    } catch (e) {
      if (!mounted) return;
      setState(() => _membayar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  String _namaStatus(String status) {
    switch (status) {
      case 'menunggu':
        return 'Mencari driver...';
      case 'menuju_lokasi':
        return 'Driver menuju lokasimu';
      case 'dalam_perjalanan':
        return 'Dalam perjalanan ke tujuan';
      case 'selesai':
        return 'Pesanan selesai';
      case 'dibatalkan':
        return 'Pesanan dibatalkan';
      default:
        return status;
    }
  }

  String _namaMetode(String? metode) {
    switch (metode) {
      case 'tunai':
        return 'Tunai';
      case 'transfer':
        return 'Transfer Bank';
      case 'ewallet':
        return 'E-Wallet';
      default:
        return '-';
    }
  }

  String _rupiah(int angka) {
    final s = angka.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pesanan No. ${widget.orderId}')),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_error != null && _order == null) {
      return Center(child: Text(_error!));
    }
    if (_order == null || _driver == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final jemput = LatLng(
      (_order!['jemput_lat'] as num).toDouble(),
      (_order!['jemput_lng'] as num).toDouble(),
    );
    final tujuan = LatLng(
      (_order!['tujuan_lat'] as num).toDouble(),
      (_order!['tujuan_lng'] as num).toDouble(),
    );
    final posisiDriver = LatLng(
      (_driver!['lat'] as num).toDouble(),
      (_driver!['lng'] as num).toDouble(),
    );
    final status = _order!['status'] as String;
    final lunas = _order!['status_bayar'] == 'lunas';
    final biaya = int.tryParse('${_order!['biaya']}') ?? 0;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(initialCenter: jemput, initialZoom: 13),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.towingku',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [jemput, tujuan],
                  strokeWidth: 3,
                  color: Colors.blue,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: jemput,
                  width: 44,
                  height: 44,
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.green,
                    size: 44,
                  ),
                ),
                Marker(
                  point: tujuan,
                  width: 44,
                  height: 44,
                  child: const Icon(Icons.flag, color: Colors.red, size: 40),
                ),
                if (status != 'dibatalkan')
                  Marker(
                    point: posisiDriver,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.local_shipping,
                      color: Colors.orange,
                      size: 40,
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _namaStatus(status),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Driver: ${_driver!['nama'] ?? '-'}'),
                  Text('Plat: ${_driver!['plat_towing'] ?? '-'}'),
                  Text('Telepon: ${_driver!['telepon'] ?? '-'}'),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DriverScreen(orderId: widget.orderId),
                      ),
                    ),
                    icon: const Icon(Icons.person),
                    label: const Text('Lihat profil driver'),
                  ),
                                    TextButton.icon(
                    onPressed: status == 'dibatalkan'
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ChatScreen(orderId: widget.orderId),
                              ),
                            ),
                    icon: const Icon(Icons.chat),
                    label: const Text('Chat driver'),
                  ),
                  Text('Biaya: ${_rupiah(biaya)}'),
                  if (status == 'menunggu') ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _membatalkan ? null : _batalkan,
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        label: const Text(
                          'Batalkan Pesanan',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                  if (status == 'selesai' && !lunas) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _membayar ? null : _bayar,
                        icon: const Icon(Icons.payment),
                        label: const Text('Bayar Sekarang'),
                      ),
                    ),
                  ],
                  if (status == 'selesai' && lunas) ...[
                    const SizedBox(height: 12),
                    Text(
                      'LUNAS (${_namaMetode(_order!['metode_bayar'] as String?)})',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
