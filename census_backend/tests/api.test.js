const request = require('supertest');
const mongoose = require('mongoose');
const app = require('../server'); // I need to export app from server.js

describe('Census API Endpoints', () => {
  it('should return health status', async () => {
    const res = await request(app).get('/health');
    expect(res.statusCode).toEqual(200);
    expect(res.body).toHaveProperty('status', 'UP');
  });

  it('should return 401 for unauthorized admin stats', async () => {
    const res = await request(app).get('/api/v1/admin/stats');
    expect(res.statusCode).toEqual(401);
  });
});

afterAll(async () => {
  await mongoose.connection.close();
});
