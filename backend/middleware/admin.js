const pool = require("../config/db");

module.exports = async (req, res, next) => {
  try {
    const hasil = await pool.query("SELECT role FROM users WHERE id = $1", [
      req.userId,
    ]);
    if (hasil.rows.length === 0 || hasil.rows[0].role !== "admin") {
      return res.status(403).json({ error: "Akses hanya untuk admin" });
    }
    next();
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
