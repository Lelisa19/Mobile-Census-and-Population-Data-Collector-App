const express = require('express');
const cors = require('cors');
const dotenv = require('dotenv');
const rateLimit = require('express-rate-limit');

const connectDb = require('./config/db');
const authRoutes = require('./routes/auth.routes');
const householdRoutes = require('./routes/household.routes');
const syncRoutes = require('./routes/sync.routes');
const profileRoutes = require('./routes/profile.routes');
const adminRoutes = require('./routes/admin.routes');
const v1Routes = require('./routes/v1');
const { notFoundHandler, errorHandler } = require('./middleware/error.middleware');

dotenv.config();

const app = express();
const port = process.env.PORT || 5000;

// Global Rate Limiting
const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // Limit each IP to 100 requests per `window` (here, per 15 minutes)
  standardHeaders: true, // Return rate limit info in the `RateLimit-*` headers
  legacyHeaders: false, // Disable the `X-RateLimit-*` headers
  message: 'Too many requests from this IP, please try again after 15 minutes',
});

app.use(cors());
app.use(express.json());
app.use('/api/', apiLimiter);

app.get('/health', (_req, res) => {
  res.status(200).json({ ok: true, service: 'census-backend' });
});

app.use('/api/auth', authRoutes);
app.use('/api/households', householdRoutes);
app.use('/api/sync', syncRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/admin', adminRoutes);

// V1 API
app.use('/api/v1', v1Routes);

app.use(notFoundHandler);
app.use(errorHandler);

connectDb().then(() => {
  app.listen(port, () => {
    // eslint-disable-next-line no-console
    console.log(`Backend running on port ${port}`);
  });
});

module.exports = app;
