// Test settings. CI and local runs can override any of these.
const defaults = {
  DB_HOST: '127.0.0.1',
  DB_PORT: '3399',
  DB_USER: 'root',
  DB_PASSWORD: 'test',
  DB_NAME: 'smartuni_test',
  JWT_SECRET: 'test-secret',
  JWT_EXPIRES_IN: '1h',
  DOTENV_CONFIG_QUIET: 'true',
};

for (const [key, value] of Object.entries(defaults)) {
  if (process.env[key] === undefined) process.env[key] = value;
}

if (!/test/i.test(process.env.DB_NAME)) {
  throw new Error(`Refusing to run tests against "${process.env.DB_NAME}": the name must contain "test".`);
}
