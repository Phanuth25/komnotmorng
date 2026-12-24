import { Router } from "express";
import { UpdateEmailCon } from "../../controllers/users/update_con.js";

const router = Router();

router.post("/update-email", UpdateEmailCon);

export default router;