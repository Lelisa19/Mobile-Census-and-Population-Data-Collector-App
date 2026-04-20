const express = require('express');
const cors = require('cors');
const dotenv = require('dotenv');

const connectDb = require('./config/db');
const authRoutes = require('./routes/auth.routes');
const householdRoutes = require('./routes/household.routes');
const syncRoutes = require('./routes/sync.routes');
const profileRoutes = require('./routes/profile.routes');
const { notFoundHandler, errorHandler } = require('./middleware/error.middleware');

dotenv.config();

const app = express();
const port = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

app.get('/health', (_req, res) => {
  res.status(200).json({ ok: true, service: 'census-backend' });
});

app.use('/api/auth', authRoutes);
app.use('/api/households', householdRoutes);
app.use('/api/sync', syncRoutes);
app.use('/api/profile', profileRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

connectDb().then(() => {
  app.listen(port, () => {
    // eslint-disable-next-line no-console
    console.log(`Backend running on port ${port}`);
  });
});
