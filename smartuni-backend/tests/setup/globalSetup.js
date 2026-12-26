// Builds a fresh test database once per test run: schema.sql first, then the
// startup migrations the real server applies.
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

module.exports = async function globalSetup() {
  require('./env');
  const { DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME } = process.env;

  const admin = await mysql.createConnection({
    host: DB_HOST,
    port: Number(DB_PORT),
    user: DB_USER,
    password: DB_PASSWORD,
    multipleStatements: true,
  });

  const schema = fs
    .readFileSync(path.join(__dirname, '..', '..', 'schema.sql'), 'utf8')
    .replace(/^\s*CREATE DATABASE[^;]*;/im, '')
    .replace(/^\s*USE [^;]*;/im, '');

  await admin.query(`DROP DATABASE IF EXISTS \`${DB_NAME}\``);
  await admin.query(`CREATE DATABASE \`${DB_NAME}\``);
  await admin.query(`USE \`${DB_NAME}\``);
  await admin.query(schema);
  await admin.end();

  const pool = require('../../config/db');
  const { prepareDatabase } = require('../../db/migrations');
  await prepareDatabase();
  await pool.end();
};
