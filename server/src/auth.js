const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");

const secret = () => process.env.JWT_SECRET || "convoya-school-demo";

function hashPassword(password) {
  return bcrypt.hash(password, 8);
}

function checkPassword(password, hash) {
  return bcrypt.compare(password, hash);
}

function signToken(userId) {
  return jwt.sign({ userId }, secret(), { expiresIn: "30d" });
}

function readToken(header) {
  if (!header || !header.startsWith("Bearer ")) {
    return null;
  }
  try {
    return jwt.verify(header.slice(7), secret()).userId;
  } catch {
    return null;
  }
}

function publicUser(row) {
  return {
    id: row.userId,
    name: row.name,
    email: row.email,
    username: row.username,
    photoPath: row.photoUrl || null,
  };
}

module.exports = {
  hashPassword,
  checkPassword,
  signToken,
  readToken,
  publicUser,
};
