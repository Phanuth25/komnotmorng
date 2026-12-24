import bcrypt from "bcrypt";
import { UpdateEmail } from "../../models/users/update_model.js";

export const UpdateEmailCon = async (req, res) => {
    try {
        const { user_id, password } = req.body;
        const oldEmail = String(req.body.old_email ?? "").trim().toLowerCase();
        const email = String(req.body.email ?? "").trim().toLowerCase();

        if (!user_id || !password || !email.endsWith("@gmail.com")) {
            return res.status(400).json({ message: "Enter a Gmail address and your password" });
        }

        // The password proves this is really the account owner
        const user = await UpdateEmail.findUserById(user_id);
        if (!user || !(await bcrypt.compare(password, user.password_hash))) {
            return res.status(401).json({ message: "Incorrect password" });
        }

        if (user.email.toLowerCase() !== oldEmail) {
            return res.status(400).json({ message: "That old email doesn't match your account" });
        }

        await UpdateEmail.save(user_id, email);
        res.json({ message: "Email updated", email });
    } catch (err) {
        if (err.code === "ER_DUP_ENTRY") {
            return res.status(409).json({ message: "Email already exists" });
        }
        console.error(err.message);
        res.status(500).json({ message: "Internal server error" });
    }
};