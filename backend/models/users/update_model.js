import { pool } from "../../config/db.js";

export const UpdateEmail = {
  findUserById: async (id) => {
    const [rows] = await pool.query("SELECT * FROM users WHERE id = ?", [id]);
    return rows[0];
  },

  save: async (id, email) => {
    await pool.query("UPDATE users SET email = ? WHERE id = ?", [email, id]);
  },
};