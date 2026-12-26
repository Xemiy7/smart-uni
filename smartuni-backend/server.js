require('dotenv').config();
const http = require('http');
const socketIo = require('socket.io');
const app = require('./app');
const { prepareDatabase } = require('./db/migrations');

const server = http.createServer(app);
const io = socketIo(server, { cors: { origin: '*' } });

// ===============================
// WEBSOCKET CONNECTION
// ===============================
io.on('connection', (socket) => {
  console.log('User connected:', socket.id);
  socket.on('disconnect', () => {
    console.log('User disconnected:', socket.id);
  });
});

// ===============================
// START SERVER
// ===============================
const PORT = process.env.PORT || 3000;

function start() {
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`SmartUni backend running on http://0.0.0.0:${PORT}`);
  });
}

prepareDatabase()
  .then(start)
  .catch((err) => {
    console.error('Failed to prepare database:', err.message);
    start();
  });
