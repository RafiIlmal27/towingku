const express = require("express");
const pool = require("../config/db");
const auth = require("../middleware/auth");

const router = express.Router();

// PROFIL DRIVER DARI SEBUAH PESANAN
router.get("/order/:orderId", auth, async (req, res) => {
  try {
    const hasil = await pool.query(
      `SELECT d.id, d.nama, d.telepon, d.plat_towing, d.rating,
              d.total_trip, d.jenis_towing
       FROM orders o
       JOIN drivers d ON d.id = o.driver_id
       WHERE o.id = $1 AND o.user_id = $2`,
      [req.params.orderId, req.userId],
    );

    if (hasil.rows.length === 0) {
      return res.status(404).json({ error: "Driver tidak ditemukan" });
    }

    res.json({ driver: hasil.rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
