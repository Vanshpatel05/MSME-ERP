const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");

const User = require("../models/user.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

const getAllUsers = async () => {
  return await User.find()
    .select("-passwordHash")
    .sort({ name: 1, createdAt: -1 });
};

const getUserById = async (userId) => {
  if (!isValidObjectId(userId)) {
    throw new Error("Invalid user ID");
  }

  const user = await User.findById(userId)
    .select("-passwordHash");

  if (!user) {
    throw new Error("User not found");
  }

  return user;
};

const createUser = async (data) => {
  const {
    employeeCode,
    name,
    phone,
    password,
    role,
    status,
    email,
  } = data;

  if (!employeeCode || !employeeCode.trim()) {
    throw new Error("Employee code is required");
  }

  if (!name || !name.trim()) {
    throw new Error("Name is required");
  }

  if (!phone || !phone.trim()) {
    throw new Error("Phone is required");
  }

  if (!password || typeof password !== "string") {
    throw new Error("Password is required");
  }

  if (password.length < 6) {
    throw new Error("Password must be at least 6 characters");
  }

  if (!role || !role.trim()) {
    throw new Error("Role is required");
  }

  const existingEmployeeCode = await User.findOne({
    employeeCode: employeeCode.trim(),
  });

  if (existingEmployeeCode) {
    throw new Error("Employee code already exists");
  }

  const existingPhone = await User.findOne({
    phone: phone.trim(),
  });

  if (existingPhone) {
    throw new Error("Phone number already exists");
  }

  const passwordHash = await bcrypt.hash(password, 12);

  const user = await User.create({
    employeeCode: employeeCode.trim(),
    name: name.trim(),
    phone: phone.trim(),
    passwordHash,
    role: role.trim(),
    status: status || "active",
    email: email
      ? email.trim().toLowerCase()
      : undefined,
  });

  const userResponse = user.toObject();
  delete userResponse.passwordHash;

  return userResponse;
};

const updateUser = async (userId, data) => {
  if (!isValidObjectId(userId)) {
    throw new Error("Invalid user ID");
  }

  const existingUser = await User.findById(userId);

  if (!existingUser) {
    throw new Error("User not found");
  }

  const updateData = {};

  if (data.employeeCode !== undefined) {
    if (!data.employeeCode.trim()) {
      throw new Error("Employee code cannot be empty");
    }

    const duplicateEmployeeCode = await User.findOne({
      employeeCode: data.employeeCode.trim(),
      _id: { $ne: userId },
    });

    if (duplicateEmployeeCode) {
      throw new Error("Employee code already exists");
    }

    updateData.employeeCode = data.employeeCode.trim();
  }

  if (data.name !== undefined) {
    if (!data.name.trim()) {
      throw new Error("Name cannot be empty");
    }

    updateData.name = data.name.trim();
  }

  if (data.phone !== undefined) {
    if (!data.phone.trim()) {
      throw new Error("Phone cannot be empty");
    }

    const duplicatePhone = await User.findOne({
      phone: data.phone.trim(),
      _id: { $ne: userId },
    });

    if (duplicatePhone) {
      throw new Error("Phone number already exists");
    }

    updateData.phone = data.phone.trim();
  }

  if (data.password !== undefined) {
    if (
      typeof data.password !== "string" ||
      !data.password
    ) {
      throw new Error("Password cannot be empty");
    }

    if (data.password.length < 6) {
      throw new Error("Password must be at least 6 characters");
    }

    updateData.passwordHash = await bcrypt.hash(
      data.password,
      12
    );
  }

  if (data.role !== undefined) {
    if (!data.role.trim()) {
      throw new Error("Role cannot be empty");
    }

    updateData.role = data.role.trim();
  }

  if (data.status !== undefined) {
    updateData.status = data.status;
  }

  if (data.email !== undefined) {
    updateData.email = data.email
      ? data.email.trim().toLowerCase()
      : undefined;
  }

  // Never allow passwordHash to be supplied directly.
  // Only the securely generated hash above is allowed.
  if (data.password === undefined) {
    delete updateData.passwordHash;
  }

  const updatedUser = await User.findByIdAndUpdate(
    userId,
    updateData,
    {
      new: true,
      runValidators: true,
    }
  ).select("-passwordHash");

  return updatedUser;
};

const deleteUser = async (userId) => {
  if (!isValidObjectId(userId)) {
    throw new Error("Invalid user ID");
  }

  const user = await User.findById(userId);

  if (!user) {
    throw new Error("User not found");
  }

  await User.findByIdAndDelete(userId);

  return {
    message: "User deleted successfully",
  };
};

module.exports = {
  getAllUsers,
  getUserById,
  createUser,
  updateUser,
  deleteUser,
};