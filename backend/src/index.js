import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import mysql from 'mysql2/promise';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

let dbPool;

async function initDatabase() {
  try {
    dbPool = mysql.createPool({
      host: process.env.DB_HOST || 'localhost',
      port: process.env.DB_PORT || 3306,
      user: process.env.DB_USER || 'flashcards_user',
      password: process.env.DB_PASSWORD || 'flashcards_password',
      database: process.env.DB_NAME || 'flashcards',
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0
    });

    const connection = await dbPool.getConnection();
    console.log('Database connected successfully');
    connection.release();
  } catch (error) {
    console.error('Database connection failed:', error);
    process.exit(1);
  }
}

app.get('/api/health', async (req, res) => {
  try {
    const connection = await dbPool.getConnection();
    await connection.ping();
    connection.release();

    res.json({
      status: 'healthy',
      timestamp: new Date().toISOString(),
      database: 'connected',
      service: 'flashcards-backend'
    });
  } catch (error) {
    res.status(503).json({
      status: 'unhealthy',
      timestamp: new Date().toISOString(),
      database: 'disconnected',
      error: error.message
    });
  }
});

app.get('/', (req, res) => {
  res.json({
    message: 'Flashcards API',
    version: '1.0.0',
    endpoints: {
      health: '/api/health'
    }
  });
});

async function startServer() {
  await initDatabase();

  app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
    console.log(`Health check: http://localhost:${PORT}/api/health`);
  });
}

startServer();
