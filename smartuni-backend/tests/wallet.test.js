const request = require('supertest');
const app = require('../app');
const { pool, resetData, createUser, balanceOf } = require('./helpers');

beforeEach(resetData);
afterAll(() => pool.end());

async function startTransfer(sender, amount, pin = '1234') {
  return request(app)
    .post('/wallet/transfer/session')
    .set('Authorization', sender.auth)
    .send({ amount, pin });
}

function completeTransfer(receiver, qrPayload) {
  return request(app)
    .post('/wallet/transfer/complete')
    .set('Authorization', receiver.auth)
    .send({ qr_payload: qrPayload });
}

describe('GET /wallet/:userId', () => {
  test("does not show another student's wallet", async () => {
    const alice = await createUser({ balance: 500 });
    const bob = await createUser({ balance: 500 });
    const res = await request(app).get(`/wallet/${bob.id}`).set('Authorization', alice.auth);
    expect(res.status).toBe(403);
  });

  test('shows your own wallet', async () => {
    const alice = await createUser({ balance: 500 });
    const res = await request(app).get(`/wallet/${alice.id}`).set('Authorization', alice.auth);
    expect(res.status).toBe(200);
    expect(Number(res.body.balance)).toBe(500);
  });
});

describe('peer transfers', () => {
  test('moves money from sender to receiver once', async () => {
    const sender = await createUser({ balance: 5000 });
    const receiver = await createUser({ balance: 0 });

    const session = await startTransfer(sender, 1500);
    expect(session.status).toBe(200);

    const done = await completeTransfer(receiver, session.body.qr_payload);
    expect(done.status).toBe(200);
    expect(await balanceOf(sender.id)).toBe(3500);
    expect(await balanceOf(receiver.id)).toBe(1500);

    const again = await completeTransfer(receiver, session.body.qr_payload);
    expect(again.status).toBe(200);
    expect(again.body.message).toBe('Transfer already completed');
    expect(await balanceOf(sender.id)).toBe(3500);
  });

  test('pays out only once when the same QR code is scanned many times at once', async () => {
    const sender = await createUser({ balance: 5000 });
    const receiver = await createUser({ balance: 0 });
    const session = await startTransfer(sender, 1000);

    const results = await Promise.all(
      Array.from({ length: 8 }, () => completeTransfer(receiver, session.body.qr_payload)),
    );
    expect(results.every((r) => r.status === 200)).toBe(true);
    expect(await balanceOf(sender.id)).toBe(4000);
    expect(await balanceOf(receiver.id)).toBe(1000);

    const [rows] = await pool.query(
      "SELECT COUNT(*) AS n FROM transactions WHERE category = 'transfer' AND txn_type = 'debit'",
    );
    expect(rows[0].n).toBe(1);
  });

  test('never takes a balance below zero', async () => {
    const sender = await createUser({ balance: 3000 });
    const receiverA = await createUser();
    const receiverB = await createUser();

    // Both sessions are created while the balance still covers each one alone.
    const first = await startTransfer(sender, 2000);
    const second = await startTransfer(sender, 2000);
    expect(first.status).toBe(200);
    expect(second.status).toBe(200);

    const [a, b] = await Promise.all([
      completeTransfer(receiverA, first.body.qr_payload),
      completeTransfer(receiverB, second.body.qr_payload),
    ]);
    expect([a.status, b.status].sort()).toEqual([200, 400]);
    expect(await balanceOf(sender.id)).toBe(1000);
    expect((await balanceOf(receiverA.id)) + (await balanceOf(receiverB.id))).toBe(2000);
  });

  test('rejects a wrong PIN', async () => {
    const sender = await createUser({ balance: 5000, pin: '1234' });
    const res = await startTransfer(sender, 100, '9999');
    expect(res.status).toBe(403);
  });

  test('enforces the daily limit of 7000', async () => {
    const sender = await createUser({ balance: 20000 });
    expect((await startTransfer(sender, 5000)).status).toBe(200);
    const over = await startTransfer(sender, 2500);
    expect(over.status).toBe(400);
    expect(over.body.remaining_today).toBe(2000);
  });

  test('does not let a student receive their own transfer', async () => {
    const sender = await createUser({ balance: 5000 });
    const session = await startTransfer(sender, 100);
    const res = await completeTransfer(sender, session.body.qr_payload);
    expect(res.status).toBe(400);
    expect(await balanceOf(sender.id)).toBe(5000);
  });
});

describe('feeding payments', () => {
  test('a vendor scan pays the vendor once, even when scanned twice at once', async () => {
    const student = await createUser({ balance: 2000 });
    const vendor = await createUser({ role: 'vendor' });

    const session = await request(app)
      .post('/wallet/feeding/session')
      .set('Authorization', student.auth)
      .send({ vendor_id: vendor.id, amount: 800, pin: '1234' });
    expect(session.status).toBe(200);

    const scans = await Promise.all(
      [1, 2].map(() =>
        request(app)
          .post('/wallet/feeding/complete')
          .set('Authorization', vendor.auth)
          .send({ qr_payload: session.body.qr_payload }),
      ),
    );
    expect(scans.map((r) => r.status)).toEqual([200, 200]);
    expect(await balanceOf(student.id)).toBe(1200);
    expect(await balanceOf(vendor.id)).toBe(800);
  });

  test('another vendor cannot complete the payment', async () => {
    const student = await createUser({ balance: 2000 });
    const vendor = await createUser({ role: 'vendor' });
    const otherVendor = await createUser({ role: 'vendor' });

    const session = await request(app)
      .post('/wallet/feeding/session')
      .set('Authorization', student.auth)
      .send({ vendor_id: vendor.id, amount: 800, pin: '1234' });

    const res = await request(app)
      .post('/wallet/feeding/complete')
      .set('Authorization', otherVendor.auth)
      .send({ qr_payload: session.body.qr_payload });
    expect(res.status).toBe(403);
    expect(await balanceOf(student.id)).toBe(2000);
  });
});

describe('POST /wallet/pay-vendor', () => {
  function pay(user, body) {
    return request(app).post('/wallet/pay-vendor').set('Authorization', user.auth).send(body);
  }

  test("charges the signed-in student, never the student_id in the body", async () => {
    const attacker = await createUser({ balance: 0, pin: '1111' });
    const victim = await createUser({ balance: 5000, pin: '2222' });
    const vendor = await createUser({ role: 'vendor' });

    const res = await pay(attacker, { student_id: victim.id, vendor_id: vendor.id, amount: 1000, pin: '1111' });
    expect(res.status).toBe(400);
    expect(await balanceOf(victim.id)).toBe(5000);
    expect(await balanceOf(vendor.id)).toBe(0);
  });

  test('requires a PIN', async () => {
    const student = await createUser({ balance: 5000 });
    const vendor = await createUser({ role: 'vendor' });
    const res = await pay(student, { vendor_id: vendor.id, amount: 100 });
    expect(res.status).toBe(400);
    expect(await balanceOf(student.id)).toBe(5000);
  });

  test.each([-500, 0, 'abc'])('rejects the amount %p', async (amount) => {
    const student = await createUser({ balance: 5000 });
    const vendor = await createUser({ role: 'vendor' });
    const res = await pay(student, { vendor_id: vendor.id, amount, pin: '1234' });
    expect(res.status).toBe(400);
    expect(await balanceOf(student.id)).toBe(5000);
    expect(await balanceOf(vendor.id)).toBe(0);
  });

  test('only pays real vendors', async () => {
    const student = await createUser({ balance: 5000 });
    const friend = await createUser();
    const res = await pay(student, { vendor_id: friend.id, amount: 100, pin: '1234' });
    expect(res.status).toBe(404);
  });

  test('pays a vendor when everything is valid', async () => {
    const student = await createUser({ balance: 5000 });
    const vendor = await createUser({ role: 'vendor' });
    const res = await pay(student, { vendor_id: vendor.id, amount: 1200, pin: '1234' });
    expect(res.status).toBe(200);
    expect(await balanceOf(student.id)).toBe(3800);
    expect(await balanceOf(vendor.id)).toBe(1200);
  });

  test('refuses when the balance is too low', async () => {
    const student = await createUser({ balance: 100 });
    const vendor = await createUser({ role: 'vendor' });
    const res = await pay(student, { vendor_id: vendor.id, amount: 500, pin: '1234' });
    expect(res.status).toBe(400);
    expect(await balanceOf(student.id)).toBe(100);
  });
});
