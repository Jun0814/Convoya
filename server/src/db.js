const { Pool } = require("pg");

let pool;

function setPool(next) {
  pool = next;
}

function connect() {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString) {
    throw new Error("Set DATABASE_URL in server/.env");
  }
  const local = connectionString.includes("localhost");
  pool = new Pool({
    connectionString,
    ssl: local ? false : { rejectUnauthorized: false },
  });
}

function query(text, params) {
  return pool.query(text, params);
}

module.exports = { connect, query, setPool };
