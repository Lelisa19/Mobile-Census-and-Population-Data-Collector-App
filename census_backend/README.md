# Census Backend API

Express + MongoDB backend for the census mobile app.

## Setup

1. Create `.env` (see variables below).
2. Update `MONGO_URI` and `JWT_SECRET`.
3. Install dependencies:

```bash
npm install
```

4. Start development server:

```bash
npm run dev
```

## API Endpoints

### Auth
- `POST /api/auth/login`
- `POST /api/auth/forgot-password` — body `{ "email": "..." }` (always responds generically; in non-production `resetToken` is included for testing)
- `POST /api/auth/reset-password` — body `{ "email", "token", "newPassword" }`

Login body:
```json
{
  "email": "enumerator@census.gov.et",
  "password": "password123"
}
```

### Households (requires Bearer token)
- `GET /api/households/dashboard/stats`
- `GET /api/households`
- `POST /api/households`
- `GET /api/households/:id`
- `PATCH /api/households/:id`
- `DELETE /api/households/:id`
- `POST /api/households/:id/members`

### Sync (requires Bearer token)
- `GET /api/sync/status`
- `POST /api/sync/run`

### Profile (requires Bearer token)
- `GET /api/profile`
