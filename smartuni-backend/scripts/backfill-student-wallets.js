require('dotenv').config();
const pool = require('../config/db');

const DEFAULT_STUDENT_WALLET_CREDIT = 100000;
const CREDIT_DESCRIPTION = 'Welcome feeding allowance (backfill)';

async function backfill() {
  const [students] = await pool.query(
    `SELECT u.id, u.email, u.username, w.wallet_id, w.balance
     FROM users u
     LEFT JOIN wallets w ON w.user_id = u.id
     WHERE u.role = 'student'
     ORDER BY u.id`,
  );

  let created = 0;
  let toppedUp = 0;
  let skipped = 0;

  for (const student of students) {
    const userId = student.id;
    const currentBalance = student.wallet_id
      ? parseFloat(student.balance)
      : null;

    if (currentBalance !== null && currentBalance >= DEFAULT_STUDENT_WALLET_CREDIT) {
      skipped += 1;
      continue;
    }

    const connection = await pool.getConnection();
    try {
      await connection.beginTransaction();

      if (currentBalance === null) {
        const [walletResult] = await connection.query(
          'INSERT INTO wallets (user_id, balance) VALUES (?, ?)',
          [userId, DEFAULT_STUDENT_WALLET_CREDIT],
        );
        await connection.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description)
           VALUES (?, ?, ?, 'credit', ?)`,
          [walletResult.insertId, userId, DEFAULT_STUDENT_WALLET_CREDIT, CREDIT_DESCRIPTION],
        );
        created += 1;
        console.log(`Created wallet ₦${DEFAULT_STUDENT_WALLET_CREDIT} for ${student.email}`);
      } else {
        const topUp = DEFAULT_STUDENT_WALLET_CREDIT - currentBalance;
        await connection.query(
          'UPDATE wallets SET balance = ? WHERE wallet_id = ?',
          [DEFAULT_STUDENT_WALLET_CREDIT, student.wallet_id],
        );
        await connection.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description)
           VALUES (?, ?, ?, 'credit', ?)`,
          [student.wallet_id, userId, topUp, CREDIT_DESCRIPTION],
        );
        toppedUp += 1;
        console.log(
          `Topped up ${student.email}: ₦${currentBalance} → ₦${DEFAULT_STUDENT_WALLET_CREDIT}`,
        );
      }

      await connection.commit();
    } catch (err) {
      await connection.rollback();
      console.error(`Failed for ${student.email}:`, err.message);
    } finally {
      connection.release();
    }
  }

  console.log('\nBackfill complete.');
  console.log(`Students processed: ${students.length}`);
  console.log(`Wallets created: ${created}`);
  console.log(`Wallets topped up: ${toppedUp}`);
  console.log(`Already at ₦${DEFAULT_STUDENT_WALLET_CREDIT}+: ${skipped}`);
  process.exit(0);
}

backfill().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
