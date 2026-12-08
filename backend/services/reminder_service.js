import { Reminder } from "../models/schedules/reminder_model.js";
import { sendMail } from "./mail_service.js";

const TZ = process.env.APP_TIMEZONE || "Asia/Phnom_Penh";

// Current time on the users' wall clock, e.g. "2026-12-08 11:50:00".
// Task times are stored this way, so we compare like with like.
const nowLocal = () => new Date().toLocaleString("sv-SE", { timeZone: TZ });

// Email each task, then mark it as sent. If sending fails we do NOT mark it,
// so the next minute's check tries again.
async function sendAll(tasks, column, makeEmail) {
  for (const task of tasks) {
    try {
      const { subject, text } = makeEmail(task);
      await sendMail(task.email, subject, text);
      await Reminder.markSent(task.id, column);
    } catch (err) {
      console.error(`Reminder for task ${task.id} failed:`, err.message);
    }
  }
}

let running = false; // stops two checks from overlapping

async function checkReminders() {
  if (running) return;
  running = true;
  try {
    const now = nowLocal();

    await sendAll(await Reminder.findBefore(now), "notified_before", (t) => ({
      subject: `Starts soon: ${t.title}`,
      text: `Hi ${t.name}, "${t.title}" starts at ${t.start_time}.`,
    }));

    await sendAll(await Reminder.findStart(now), "notified_start", (t) => ({
      subject: `Starting now: ${t.title}`,
      text: `Hi ${t.name}, "${t.title}" is starting now (${t.start_time}).`,
    }));
  } catch (err) {
    console.error("Reminder check failed:", err.message);
  } finally {
    running = false;
  }
}

export const startReminders = () => {
  console.log(`Reminder checker started (every 60s, timezone ${TZ})`);
  checkReminders();
  setInterval(checkReminders, 60_000);
};