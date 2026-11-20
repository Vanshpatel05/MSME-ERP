const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const User = require("../models/user.model");

const JWT_SECRET = process.env.JWT_SECRET;

if (!JWT_SECRET) {
  throw new Error("JWT_SECRET is not configured in environment variables.");
}

const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || "30d";

async function loginUser({ login, password }) {
  if (!login || !password) {
    throw new Error("Login and password are required.");
  }

  const user = await User.findOne({
    $or: [
      { employeeCode: login },
      { phone: login }
    ]
  });

  if (!user) {
    throw new Error("Invalid login credentials.");
  }

  if (user.status !== "active") {
    throw new Error("User account is inactive.");
  }

  const passwordMatches = await bcrypt.compare(
    password,
    user.passwordHash
  );

  if (!passwordMatches) {
    throw new Error("Invalid login credentials.");
  }

  const token = jwt.sign(
    {
      userId: user._id.toString(),
      employeeCode: user.employeeCode,
      role: user.role
    },
    JWT_SECRET,
    {
      expiresIn: JWT_EXPIRES_IN
    }
  );

  return {
    token,
    user: {
      id: user._id,
      employeeCode: user.employeeCode,
      name: user.name,
      phone: user.phone,
      email: user.email,
      role: user.role,
      status: user.status
    }
  };
}

module.exports = {
  loginUser
};