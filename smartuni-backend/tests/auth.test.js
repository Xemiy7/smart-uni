const request = require('supertest');
const jwt = require('jsonwebtoken');
const app = require('../app');
const { PASSWORD, pool, resetData, createUser, pinOf } = require('./helpers');

beforeEach(resetData);
afterAll(() => pool.end());

describe('token check', () => {
  test('rejects a request with no token', async () => {
    const res = await request(app).get('/auth/profile');
    expect(res.status).toBe(401);
  });

  test('rejects a token signed with another secret', async () => {
    const forged = jwt.sign({ id: 1, role: 'admin' }, 'not-the-secret');
    const res = await request(app).get('/auth/profile').set('Authorization', `Bearer ${forged}`);
    expect(res.status).toBe(403);
  });
});

describe('POST /auth/login', () => {
  test('logs in an active user and returns a working token', async () => {
    const user = await createUser();
    const res = await request(app)
      .post('/auth/login')
      .send({ email: user.email, password: PASSWORD });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ role: 'student', userId: user.id });

    const balance = await request(app)
      .get('/wallet/balance')
      .set('Authorization', `Bearer ${res.body.token}`);
    expect(balance.status).toBe(200);
  });

  test('rejects a wrong password with the same message as an unknown email', async () => {
    const user = await createUser();
    const wrong = await request(app)
      .post('/auth/login')
      .send({ email: user.email, password: 'wrong-password' });
    const unknown = await request(app)
      .post('/auth/login')
      .send({ email: 'nobody@test.lcu.edu.ng', password: PASSWORD });
    expect(wrong.status).toBe(401);
    expect(unknown.status).toBe(401);
    expect(wrong.body.error).toBe(unknown.body.error);
  });

  test('blocks accounts that are still awaiting approval', async () => {
    const vendor = await createUser({ role: 'vendor', status: 'pending' });
    const res = await request(app)
      .post('/auth/login')
      .send({ email: vendor.email, password: PASSWORD });
    expect(res.status).toBe(403);
    expect(res.body.code).toBe('PENDING_APPROVAL');
  });
});

describe('POST /auth/student', () => {
  const tinyImage = 'data:image/png;base64,iVBORw0KGgo=';

  test('registers a student with a welcome balance and no PIN yet', async () => {
    const res = await request(app).post('/auth/student').send({
      username: 'Ada',
      email: 'Ada@Test.lcu.edu.ng',
      password: PASSWORD,
      matric_no: 'LCU/UG/22/23494',
      faculty: 'Science',
      department: 'Computer Science',
      profile_image: tinyImage,
    });
    expect(res.status).toBe(200);
    expect(res.body.token).toBeTruthy();
    expect(await pinOf(res.body.userId)).toBeNull();

    const login = await request(app)
      .post('/auth/login')
      .send({ email: 'ada@test.lcu.edu.ng', password: PASSWORD });
    expect(login.status).toBe(200);
  });

  test('rejects a badly formatted matric number', async () => {
    const res = await request(app).post('/auth/student').send({
      username: 'Ada',
      email: 'ada@test.lcu.edu.ng',
      password: PASSWORD,
      matric_no: '22/23494',
      profile_image: tinyImage,
    });
    expect(res.status).toBe(400);
  });
});

describe('PUT /auth/:id', () => {
  test('requires a token', async () => {
    const user = await createUser();
    const res = await request(app).put(`/auth/${user.id}`).send({ username: 'x' });
    expect(res.status).toBe(401);
  });

  test("does not let one user edit another user's account", async () => {
    const alice = await createUser();
    const bob = await createUser();
    const res = await request(app)
      .put(`/auth/${bob.id}`)
      .set('Authorization', alice.auth)
      .send({ username: 'taken over' });
    expect(res.status).toBe(403);
  });

  test('does not let a user make themselves an admin', async () => {
    const user = await createUser();
    const res = await request(app)
      .put(`/auth/${user.id}`)
      .set('Authorization', user.auth)
      .send({ role: 'admin' });
    expect(res.status).toBe(403);
    const [rows] = await pool.query('SELECT role FROM users WHERE id = ?', [user.id]);
    expect(rows[0].role).toBe('student');
  });

  test('lets a user rename themselves without touching other fields', async () => {
    const user = await createUser();
    const res = await request(app)
      .put(`/auth/${user.id}`)
      .set('Authorization', user.auth)
      .send({ username: 'New Name' });
    expect(res.status).toBe(200);
    const [rows] = await pool.query('SELECT username, email, role FROM users WHERE id = ?', [user.id]);
    expect(rows[0]).toEqual({ username: 'New Name', email: user.email, role: 'student' });
  });
});

describe('PINs and passwords', () => {
  test('PUT /auth/change-pin reaches its own handler and checks the current PIN', async () => {
    const user = await createUser({ pin: '1234' });

    const wrong = await request(app)
      .put('/auth/change-pin')
      .set('Authorization', user.auth)
      .send({ current_pin: '9999', new_pin: '4321' });
    expect(wrong.status).toBe(403);
    expect(await pinOf(user.id)).toBe('1234');

    const right = await request(app)
      .put('/auth/change-pin')
      .set('Authorization', user.auth)
      .send({ current_pin: '1234', new_pin: '4321' });
    expect(right.status).toBe(200);
    expect(await pinOf(user.id)).toBe('4321');
  });

  test('PUT /auth/change-password reaches its own handler and changes the password', async () => {
    const user = await createUser();
    const res = await request(app)
      .put('/auth/change-password')
      .set('Authorization', user.auth)
      .send({ current_password: PASSWORD, new_password: 'brand-new-pass' });
    expect(res.status).toBe(200);

    const login = await request(app)
      .post('/auth/login')
      .send({ email: user.email, password: 'brand-new-pass' });
    expect(login.status).toBe(200);
  });

  test('POST /auth/verify-pin sets a first PIN', async () => {
    const user = await createUser({ pin: null });
    const res = await request(app)
      .post('/auth/verify-pin')
      .set('Authorization', user.auth)
      .send({ pin: '2468' });
    expect(res.status).toBe(200);
    expect(await pinOf(user.id)).toBe('2468');
  });

  test('POST /auth/verify-pin cannot overwrite an existing PIN', async () => {
    const user = await createUser({ pin: '1234' });
    const res = await request(app)
      .post('/auth/verify-pin')
      .set('Authorization', user.auth)
      .send({ pin: '0000' });
    expect(res.status).toBe(409);
    expect(await pinOf(user.id)).toBe('1234');
  });
});

describe('POST /auth/admin', () => {
  const newAdmin = {
    username: 'New Admin',
    email: 'newadmin@test.lcu.edu.ng',
    password: 'admin-password',
    role_title: 'Bursar',
  };

  test('cannot be used without a token', async () => {
    const res = await request(app).post('/auth/admin').send(newAdmin);
    expect(res.status).toBe(401);
  });

  test('cannot be used by a student', async () => {
    const student = await createUser();
    const res = await request(app).post('/auth/admin').set('Authorization', student.auth).send(newAdmin);
    expect(res.status).toBe(403);
  });

  test('works for an existing admin', async () => {
    const admin = await createUser({ role: 'admin' });
    const res = await request(app).post('/auth/admin').set('Authorization', admin.auth).send(newAdmin);
    expect(res.status).toBe(200);
  });
});
