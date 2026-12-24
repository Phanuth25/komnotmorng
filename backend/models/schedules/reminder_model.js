import { pool } from "../../config/db.js";

// Columns we are allowed to mark (never put user input into SQL like this)
const FLAGS = ["notified_before", "notified_start"];

// Shared part of both queries: tasks with reminders on that are not done.
const BASE = `
  SELECT s.id, s.title, u.email, u.name,
         DATE_FORMAT(s.start_at, '%H:%i') AS start_time
  FROM schedules s
  JOIN users u ON u.id = s.user_id
  WHERE s.notification = 1 AND s.status NOT IN ('completed', 'cancelled')`;

export const Reminder = {
  // Starts within the next 5 minutes, and we have not emailed about it yet.
  findBefore: async (now) => {
    const [rows] = await pool.query(
      `${BASE} AND s.notified_before = 0
         AND s.start_at > ? AND s.start_at <= DATE_ADD(?, INTERVAL 5 MINUTE)`,
      [now, now],
    );
    return rows;
  },

  // Has started but not ended, and we have not emailed about it yet.
  findStart: async (now) => {
    const [rows] = await pool.query(
      `${BASE} AND s.notified_start = 0
         AND s.start_at <= ? AND s.end_at > ?`,
      [now, now],
    );
    return rows;
  },

  markSent: async (id, column) => {
    if (!FLAGS.includes(column)) throw new Error("Bad column");
    await pool.query(`UPDATE schedules SET ${column} = 1 WHERE id = ?`, [id]);
  },
};