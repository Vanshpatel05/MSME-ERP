const express = require("express");

const {
  getUsers,
  getUserById,
  createUser,
  updateUser,
  deleteUser,
} = require("../controllers/user.controller");

const { authorizeRoles } = require("../middleware/role.middleware");

const router = express.Router();

// Viewing users requires authentication.
// Creating, updating, and deleting users requires admin role.
router.get("/", getUsers);
router.get("/:id", getUserById);

router.post("/", authorizeRoles("admin"), createUser);
router.put("/:id", authorizeRoles("admin"), updateUser);
router.delete("/:id", authorizeRoles("admin"), deleteUser);

module.exports = router;