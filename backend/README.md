# Smart Study Backend API

This is the backend API for the Smart Study Flutter application.

## Setup Instructions

1. **Install Dependencies**
   ```bash
   npm install
   ```

2. **Environment Configuration**
   Create a `.env` file in the backend directory with:
   ```
   PORT=3004
   NODE_ENV=development
   FIREBASE_PROJECT_ID=your-firebase-project-id
   FIREBASE_API_KEY=your-firebase-api-key
   ```

3. **Start the Server**
   ```bash
   # Development mode with auto-restart
   npm run dev
   
   # Production mode
   npm start
   ```

## API Endpoints

### Task Statistics
- **GET** `/api/task-statistics/:userId` - Get task statistics for a user
- **POST** `/api/task-statistics` - Get task statistics (send userId in body)

### Health Check
- **GET** `/api/health` - Check server health

## Features

- ✅ Task statistics from Firebase
- ✅ CORS enabled for Flutter app
- ✅ Error handling and logging
- ✅ Health check endpoint
- ✅ Mock data fallback

## Integration with Flutter

The Flutter app can consume these endpoints using the `BackendService` class in `lib/services/backend_service.dart`.

## Notes

- The backend uses Firebase REST API (not Admin SDK)
- Mock data is returned if Firebase is not accessible
- CORS is configured for local development 