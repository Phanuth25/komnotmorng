// Throwaway script: node test_mail.js you@gmail.com
import { sendMail } from "./services/mail_service.js";

const to = process.argv[2] || process.env.GMAIL_USER;

await sendMail(to, "Komnotmorng test", "It works! Your backend can send email.");
console.log("Sent to", to);