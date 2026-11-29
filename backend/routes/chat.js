const express = require("express");
const pool = require("../config/db");
const auth = require("../middleware/auth");

const router = express.Router();

const balasan = [
  "Baik, saya segera menuju lokasi Anda.",
  "Siap, mohon ditunggu ya.",
  "Saya sudah dalam perjalanan.",
  "Mohon pastikan kendaraan dalam keadaan netral.",
  "Baik, nanti saya kabari kalau sudah dekat.",
  "Terima kasih, pesan sudah saya terima.",
];

async function cekPesanan(orderId, userId) {
  const r = await pool.query(
    "SELECT id, status FROM orders WHERE id = $1 AND user_id = $2",
    [orderId, userId],
  );
  return r.rows[0];
}

// AMBIL PESAN
router.get("/:orderId", auth, async (req, res) => {
  try {
    const order = await cekPesanan(req.params.orderId, req.userId);
    if (!order) {
      return res.status(404).json({ error: "Pesanan tidak ditemukan" });
    }
    const hasil = await pool.query(
      `SELECT id, pengirim, isi, created_at FROM messages
       WHERE order_id = $1 AND created_at <= NOW()
       ORDER BY created_at, id`,
      [order.id],
    );
    res.json({ messages: hasil.rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// KIRIM PESAN
router.post("/:orderId", auth, async (req, res) => {
  try {
    const isi = (req.body.isi || "").trim();
    if (!isi) {
      return res.status(400).json({ error: "Pesan tidak boleh kosong" });
    }
    if (isi.length > 500) {
      return res.status(400).json({ error: "Pesan maksimal 500 karakter" });
    }

    const order = await cekPesanan(req.params.orderId, req.userId);
    if (!order) {
      return res.status(404).json({ error: "Pesanan tidak ditemukan" });
    }
    if (order.status === "dibatalkan") {
      return res.status(400).json({ error: "Pesanan sudah dibatalkan" });
    }

    await pool.query(
      "INSERT INTO messages (order_id, pengirim, isi) VALUES ($1, 'user', $2)",
      [order.id, isi],
    );

    // Balasan otomatis driver (simulasi), muncul 2 detik kemudian
    const teks = balasan[Math.floor(Math.random() * balasan.length)];
    await pool.query(
      `INSERT INTO messages (order_id, pengirim, isi, created_at)
       VALUES ($1, 'driver', $2, NOW() + INTERVAL '2 seconds')`,
      [order.id, teks],
    );

    res.status(201).json({ pesan: "Pesan terkirim" });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
