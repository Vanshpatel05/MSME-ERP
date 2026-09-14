const bcrypt = require("bcryptjs");

async function main() {
  const password = "test-password";

  const hashedPassword = await bcrypt.hash(password, 12);

  console.log("Original password:", password);
  console.log("Bcrypt hash:", hashedPassword);
}

main().catch((error) => {
  console.error("Error hashing password:", error);
  process.exit(1);
});