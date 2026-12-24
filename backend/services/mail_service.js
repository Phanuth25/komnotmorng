import nodemailer from "nodemailer";

// Logs into Gmail once; every sendMail call reuses this connection setup.
const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: process.env.GMAIL_USER,
    pass: process.env.GMAIL_APP_PASSWORD, // the 16-letter App Password
  },
});

export const sendMail = (to, subject, text) =>
  transporter.sendMail({
    from: `Komnotmorng <${process.env.GMAIL_USER}>`,
    to,
    subject,
    text,
  });