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
      subject: `Coming up at ${t.start_time}: ${t.title}`,
      text:
        `Hi ${t.name},\n\n` +
        `Just a heads-up: "${t.title}" starts at ${t.start_time}, which is coming up soon.\n\n` +
        `Time to get ready!\n\n` +
        `- Komnotmorng`,
    }));

    await sendAll(await Reminder.findStart(now), "notified_start", (t) => ({
      subject: `Time to start: ${t.title}`,
      text:
        `Hi ${t.name},\n\n` +
        `It's ${t.start_time}, so "${t.title}" starts now. Good luck!\n\n` +
        `- Komnotmorng`,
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