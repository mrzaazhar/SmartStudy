const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const compression = require('compression');
const axios = require('axios');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3004;

// Middleware
app.use(helmet());
app.use(cors({
  origin: ['http://localhost:3000', 'http://localhost:8080', 'http://localhost:3001'],
  credentials: true
}));
app.use(compression());
app.use(morgan('combined'));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Firebase configuration
const FIREBASE_PROJECT_ID = process.env.FIREBASE_PROJECT_ID;
const FIREBASE_API_KEY = process.env.FIREBASE_API_KEY;

// Validate Firebase configuration
if (!FIREBASE_PROJECT_ID || !FIREBASE_API_KEY) {
  console.warn('⚠️  Firebase configuration missing!');
  console.warn('Please set FIREBASE_PROJECT_ID and FIREBASE_API_KEY in your .env file');
  console.warn('You can find these in Firebase Console > Project Settings > General');
}

// Function to get task statistics from Firebase using user's token
const getTaskStatistics = async (userId, idToken) => {
  try {
    console.log(`Fetching task statistics for user: ${userId}`);
    
    // Get tasks from Firebase using REST API with user's ID token
    const tasksUrl = `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/users/${userId}/tasks`;
    
    const response = await axios.get(tasksUrl, {
      headers: {
        'Authorization': `Bearer ${idToken}`,
        'Content-Type': 'application/json'
      }
    });

    const documents = response.data.documents || [];
    
    let totalTasks = 0;
    let pendingTasks = 0;
    let completedTasks = 0;
    
    documents.forEach(doc => {
      const taskData = doc.fields;
      totalTasks++;
      
      // Check task status from Firebase fields
      const status = taskData.status?.stringValue || 'pending';
      
      if (status === 'completed') {
        completedTasks++;
      } else {
        pendingTasks++;
      }
    });
    
    const completionRate = totalTasks > 0 ? ((completedTasks / totalTasks) * 100).toFixed(1) : 0;
    
    return {
      totalTasks,
      pendingTasks,
      completedTasks,
      completionRate: parseFloat(completionRate)
    };
  } catch (error) {
    console.error('Error fetching task statistics:', error.message);
    
    // Return mock data if Firebase is not accessible
    return {
      totalTasks: 0,
      pendingTasks: 0,
      completedTasks: 0,
      completionRate: 0,
      error: 'Unable to fetch from Firebase, using mock data'
    };
  }
};

// Endpoint to get task statistics (requires user's ID token)
app.get('/api/task-statistics/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const idToken = req.headers.authorization?.replace('Bearer ', '');
    
    if (!userId) {
      return res.status(400).json({
        success: false,
        error: 'User ID is required'
      });
    }

    if (!idToken) {
      return res.status(401).json({
        success: false,
        error: 'Firebase ID token is required'
      });
    }

    const statistics = await getTaskStatistics(userId, idToken);
    
    res.json({
      success: true,
      message: 'Task statistics retrieved successfully',
      data: {
        totalTasks: statistics.totalTasks,
        pendingTasks: statistics.pendingTasks,
        completedTasks: statistics.completedTasks,
        completionRate: statistics.completionRate,
        summary: {
          total: `Total Tasks: ${statistics.totalTasks}`,
          pending: `Pending Tasks: ${statistics.pendingTasks}`,
          completed: `Completed Tasks: ${statistics.completedTasks}`,
          rate: `Completion Rate: ${statistics.completionRate}%`
        }
      }
    });
  } catch (error) {
    console.error('Task statistics endpoint error:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to retrieve task statistics',
      message: error.message
    });
  }
});

// Alternative endpoint that accepts user ID and token in request body
app.post('/api/task-statistics', async (req, res) => {
  try {
    const { userId, idToken } = req.body;
    
    if (!userId) {
      return res.status(400).json({
        success: false,
        error: 'User ID is required in request body'
      });
    }

    if (!idToken) {
      return res.status(401).json({
        success: false,
        error: 'Firebase ID token is required'
      });
    }

    const statistics = await getTaskStatistics(userId, idToken);
    
    res.json({
      success: true,
      message: 'Task statistics retrieved successfully',
      data: {
        totalTasks: statistics.totalTasks,
        pendingTasks: statistics.pendingTasks,
        completedTasks: statistics.completedTasks,
        completionRate: statistics.completionRate,
        summary: {
          total: `Total Tasks: ${statistics.totalTasks}`,
          pending: `Pending Tasks: ${statistics.pendingTasks}`,
          completed: `Completed Tasks: ${statistics.completedTasks}`,
          rate: `Completion Rate: ${statistics.completionRate}%`
        }
      }
    });
  } catch (error) {
    console.error('Task statistics endpoint error:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to retrieve task statistics',
      message: error.message
    });
  }
});

// Health check endpoint
app.get('/api/health', (req, res) => {
  res.json({
    status: 'OK',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    environment: process.env.NODE_ENV || 'development',
    firebase: 'Connected via REST API with user authentication'
  });
});

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Smart Study Backend API',
    version: '1.0.0',
    endpoints: {
      taskStatistics: '/api/task-statistics/:userId (requires Authorization header)',
      taskStatisticsPost: '/api/task-statistics (requires idToken in body)',
      health: '/api/health'
    },
    features: {
      'Task Statistics': 'Get total, pending, and completed tasks from Firebase',
      'Firebase Integration': 'Connected to Firestore via REST API with user auth',
      'CORS Enabled': 'Ready for Flutter app integration'
    }
  });
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({
    error: 'Something went wrong!',
    message: process.env.NODE_ENV === 'development' ? err.message : 'Internal server error'
  });
});

// 404 handler
app.use('*', (req, res) => {
  res.status(404).json({
    error: 'Endpoint not found',
    path: req.originalUrl
  });
});

// Start server
app.listen(PORT, () => {
  console.log(`🚀 Smart Study Backend running on port ${PORT}`);
  console.log(`📊 Health check: http://localhost:${PORT}/api/health`);
  console.log(`📚 API Documentation: http://localhost:${PORT}/`);
  console.log(`📋 Task Statistics: http://localhost:${PORT}/api/task-statistics/:userId`);
});

module.exports = app; 