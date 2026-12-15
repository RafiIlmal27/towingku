const express = require('express');
const pool = require('../config/db');
const auth = require('../middleware/auth');
const admin = require('../middleware/admin');

const router = express.Router();

// RINGKASAN
router.get('/stats', auth, admin, async (req, res) => {
  try {
    const hasil = await pool.query(
      `SELECT
         (SELECT COUNT(*) FROM users WHERE role = 'user')::int AS total_user,
         (SELECT COUNT(*) FROM drivers)::int AS total_driver,
         (SELECT COUNT(*) FROM orders)::int AS total_pesanan,
         (SELECT COUNT(*) FROM orders WHERE status = 'selesai')::int AS selesai,
         (SELECT COUNT(*) FROM orders WHERE status = 'dibatalkan')::int AS dibatalkan,
         (SELECT COALESCE(SUM(biaya), 0) FROM orders WHERE status_bayar = 'lunas')::int AS pendapatan`
    );
    res.json({ statistik: hasil.rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// SEMUA PESANAN
router.get('/orders', auth, admin, async (req, res) => {
  try {
    const hasil = await pool.query(
      `SELECT o.id, o.status, o.status_bayar, o.metode_bayar, o.jarak_km, o.biaya,
              o.created_at, o.jemput_alamat, u.nama AS nama_user, d.nama AS nama_driver
       FROM orders o
       JOIN users u ON u.id = o.user_id
       LEFT JOIN drivers d ON d.id = o.driver_id
       ORDER BY o.created_at DESC
       LIMIT 100`
    );
    res.json({ orders: hasil.rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// SEMUA PENGGUNA
router.get('/users', auth, admin, async (req, res) => {
  try {
    const hasil = await pool.query(
      `SELECT id, nama, email, telepon, role, created_at
       FROM users ORDER BY id`
    );
    res.json({ users: hasil.rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// SEMUA DRIVER
router.get('/drivers', auth, admin, async (req, res) => {
  try {
    const hasil = await pool.query(
      `SELECT id, nama, telepon, plat_towing, online, rating, total_trip, jenis_towing
       FROM drivers ORDER BY id`
    );
    res.json({ drivers: hasil.rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// TAMBAH DRIVER
router.post('/drivers', auth, admin, async (req, res) => {
  try {
    const { nama, telepon, plat_towing, jenis_towing } = req.body;
    if (!nama || !nama.trim() || !plat_towing || !plat_towing.trim()) {
      return res.status(400).json({ error: 'Nama dan plat towing wajib diisi' });
    }
    const hasil = await pool.query(
      `INSERT INTO drivers (nama, telepon, plat_towing, jenis_towing, lat, lng)
       VALUES ($1, $2, $3, $4, -7.2575, 112.7521)
       RETURNING id, nama, telepon, plat_towing, online, rating, total_trip, jenis_towing`,
      [nama.trim(), telepon || null, plat_towing.trim(), jenis_towing || 'Flatbed']
    );
    res.status(201).json({ pesan: 'Driver ditambahkan', driver: hasil.rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// AKTIF / NONAKTIFKAN DRIVER
router.patch('/drivers/:id/online', auth, admin, async (req, res) => {
  try {
    const hasil = await pool.query(
      `UPDATE drivers SET online = NOT online WHERE id = $1
       RETURNING id, nama, online`,
      [req.params.id]
    );
    if (hasil.rows.length === 0) {
      return res.status(404).json({ error: 'Driver tidak ditemukan' });
    }
    res.json({ pesan: 'Status driver diperbarui', driver: hasil.rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;