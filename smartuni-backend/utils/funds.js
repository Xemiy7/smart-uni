// Helpers for moving money between wallets safely.

// An expected payment failure (for example, not enough balance) that should
// reach the client as a normal HTTP error instead of a 500.
class PaymentError extends Error {
  constructor(status, body) {
    super(body.error || body.message);
    this.status = status;
    this.body = body;
  }
}

// Runs `work(conn)` inside one database transaction. Everything is rolled
// back if `work` throws.
async function withTransaction(pool, work) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await work(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

// Moves `amount` from one user's wallet to another's. The balance check and
// the debit are a single UPDATE, so two payments running at the same time
// cannot both spend the same money or push a balance below zero.
async function transferBetweenWallets(
  conn,
  fromUserId,
  toUserId,
  amount,
  insufficientMessage = 'Insufficient balance',
) {
  const [debit] = await conn.query(
    'UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND balance >= ?',
    [amount, fromUserId, amount],
  );
  if (debit.affectedRows === 0) {
    throw new PaymentError(400, { error: insufficientMessage });
  }
  await conn.query('UPDATE wallets SET balance = balance + ? WHERE user_id = ?', [
    amount,
    toUserId,
  ]);
}

module.exports = { PaymentError, withTransaction, transferBetweenWallets };
