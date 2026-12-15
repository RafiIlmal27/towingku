import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  final int orderId;

  const ChatScreen({super.key, required this.orderId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _isiController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _timer;
  List<dynamic> _pesan = [];
  bool _loading = true;
  bool _mengirim = false;
  String? _error;
  int _jumlahLama = 0;

  @override
  void initState() {
    super.initState();
    _muat();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _muat());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _isiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final hasil = await ApiService.ambilChat(widget.orderId);
      if (!mounted) return;
      if (hasil['berhasil'] == true) {
        final daftar = hasil['messages'] as List<dynamic>;
        setState(() {
          _pesan = daftar;
          _loading = false;
          _error = null;
        });
        if (daftar.length != _jumlahLama) {
          _jumlahLama = daftar.length;
          _keBawah();
        }
      } else {
        setState(() {
          _error = hasil['error'] ?? 'Gagal memuat chat';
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

  void _keBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirim() async {
    final isi = _isiController.text.trim();
    if (isi.isEmpty) return;

    setState(() => _mengirim = true);
    try {
      final hasil = await ApiService.kirimChat(widget.orderId, isi);
      if (!mounted) return;
      setState(() => _mengirim = false);
      if (hasil['berhasil'] == true) {
        _isiController.clear();
        _muat();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(hasil['error'] ?? 'Gagal mengirim pesan')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa terhubung ke server')),
      );
    }
  }

  String _jam(String? waktu) {
    if (waktu == null) return '';
    final t = DateTime.tryParse(waktu)?.toLocal();
    if (t == null) return '';
    final j = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$j:$m';
  }

  Widget _gelembung(Map<String, dynamic> p) {
    final dariUser = p['pengirim'] == 'user';
    return Align(
      alignment: dariUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: dariUser ? const Color(0xFFFF6F00) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(dariUser ? 16 : 4),
            bottomRight: Radius.circular(dariUser ? 4 : 16),
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${p['isi']}',
              style: TextStyle(
                color: dariUser ? Colors.white : Colors.black87,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _jam(p['created_at'] as String?),
              style: TextStyle(
                fontSize: 11,
                color: dariUser ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _daftarPesan() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _pesan.isEmpty) {
      return Center(child: Text(_error!));
    }
    if (_pesan.isEmpty) {
      return const Center(child: Text('Belum ada pesan. Sapa driver Anda!'));
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: _pesan.length,
      itemBuilder: (context, i) =>
          _gelembung(_pesan[i] as Map<String, dynamic>),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat Driver')),
      body: Column(
        children: [
          Expanded(child: _daftarPesan()),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _isiController,
                      maxLength: 500,
                      onSubmitted: (_) => _kirim(),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _mengirim ? null : _kirim,
                    icon: const Icon(Icons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6F00),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
