const { loginUser } = require("../services/auth.service");

async function login(req, res) {
  try {
    const { login, password } = req.body;

    const result = await loginUser({
      login,
      password
    });

    return res.status(200).json({
      success: true,
      message: "Login successful.",
      data: result
    });
  } catch (error) {
    return res.status(401).json({
      success: false,
      message: error.message
    });
  }
}

module.exports = {
  login
};