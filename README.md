# Smart Study 📚⏰

A comprehensive Flutter application designed to enhance your study experience with task management, Pomodoro timer, book search, and user profile management.

## 🚀 Features

### 📋 Task Management
- Create, edit, and delete tasks with due dates
- Mark tasks as completed or pending
- Filter tasks by status (all, pending, completed)
- Real-time task statistics and completion rates
- Firebase Firestore integration for data persistence

### ⏰ Pomodoro Timer
- Customizable work and break durations
- Session tracking with progress indicators
- Motivational quotes during breaks
- Long break after multiple work sessions
- Visual progress indicators and session counters

### 📚 Books & Research Search
- Google Books API integration
- Search for books, academic articles, and research papers
- Advanced filtering options (author, title, subject, publisher, ISBN)
- Category-based search for different subjects
- Direct links to purchase or read books online

### 👤 User Profile Management
- Firebase Authentication integration
- Profile picture upload and management
- Username and email management
- Password change functionality
- User preferences and settings

### 📊 Dashboard Analytics
- Real-time task statistics
- Completion rate tracking
- Quick access to all features
- Responsive design for different screen sizes

## 🛠️ Technology Stack

### Frontend
- **Flutter** - Cross-platform mobile development
- **Dart** - Programming language
- **Material Design 3** - Modern UI components
- **Provider** - State management

### Backend & Services
- **Firebase Authentication** - User authentication
- **Cloud Firestore** - NoSQL database
- **Google Books API** - Book search functionality
- **Node.js Backend** - Custom API endpoints

### Key Dependencies
```yaml
firebase_core: ^2.24.2
firebase_auth: ^4.15.3
cloud_firestore: ^4.13.6
provider: ^6.1.5
http: ^1.4.0
googleapis: ^14.0.0
url_launcher: ^6.3.2
image_picker: ^1.1.2
```

## 📱 Screenshots

The app features a modern, intuitive interface with:
- Clean dashboard with quick access cards
- Dark-themed Pomodoro timer
- Task management with status indicators
- Advanced book search with filters
- User profile with image upload

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (^3.7.2)
- Dart SDK
- Firebase project setup
- Google Books API key

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/smart_study.git
   cd smart_study
   ```

2. **Install Flutter dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup**
   - Create a Firebase project
   - Enable Authentication and Firestore
   - Download `google-services.json` and place it in `android/app/`
   - Update Firebase configuration in `lib/firebase/firebase_options.dart`

4. **Google Books API Setup**
   - Get API key from [Google Cloud Console](https://console.cloud.google.com/)
   - Update API configuration in `lib/config/api_config.dart`

5. **Backend Setup** (Optional)
   ```bash
   cd backend
   npm install
   npm run dev
   ```

6. **Run the application**
   ```bash
   flutter run
   ```

## 📁 Project Structure

```
smart_study/
├── lib/
│   ├── config/
│   │   └── api_config.dart          # API configurations
│   ├── firebase/
│   │   ├── firebase_options.dart    # Firebase setup
│   │   ├── firestore_provider.dart  # State management
│   │   └── firestore_service.dart   # Firestore operations
│   ├── services/
│   │   ├── backend_service.dart     # Backend API calls
│   │   ├── google_books_service.dart # Google Books API
│   │   └── quotes_service.dart      # Motivational quotes
│   ├── Users/
│   │   ├── books_search.dart        # Book search interface
│   │   ├── pomodoro.dart           # Pomodoro timer
│   │   ├── profile.dart            # User profile
│   │   └── tasks.dart              # Task management
│   └── main.dart                   # App entry point
├── backend/
│   ├── index.js                    # Express server
│   ├── routes/
│   │   └── books.js               # Book-related endpoints
│   └── package.json               # Node.js dependencies
└── android/                       # Android-specific files
```

## 🔧 Configuration

### Firebase Configuration
1. Enable Authentication with Email/Password
2. Set up Firestore Database
3. Configure security rules for user data
4. Update Firebase project ID in configuration files

### Google Books API
1. Enable Google Books API in Google Cloud Console
2. Create API credentials
3. Update API key in configuration

## 📊 Features in Detail

### Task Management
- **CRUD Operations**: Create, read, update, delete tasks
- **Due Date Tracking**: Set and manage task deadlines
- **Status Management**: Mark tasks as pending or completed
- **Statistics**: Real-time completion rates and task counts
- **Filtering**: View tasks by status or date

### Pomodoro Timer
- **Customizable Sessions**: Adjust work and break durations
- **Session Tracking**: Monitor completed work sessions
- **Long Breaks**: Extended breaks after multiple work sessions
- **Motivational Quotes**: Inspirational messages during breaks
- **Visual Progress**: Progress bars and session indicators

### Book Search
- **Multiple Search Types**: Books, academic papers, category-based
- **Advanced Filters**: Author, title, subject, publisher, ISBN
- **Category Search**: Browse by subject categories
- **External Links**: Direct access to purchase or read books
- **Search History**: Track recent searches

### User Profile
- **Authentication**: Secure login and registration
- **Profile Pictures**: Upload and manage profile images
- **Account Settings**: Update username, email, and password
- **Data Persistence**: Firebase Firestore integration
- **Security**: Password validation and secure storage

## 🚀 Deployment

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

### Web
```bash
flutter build web --release
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Firebase for backend services
- Google Books API for book search functionality
- Material Design for UI components

## 📞 Support

For support and questions:
- Create an issue in the GitHub repository
- Contact the development team
- Check the documentation in the `/docs` folder

---

**Smart Study** - Empowering students with intelligent study tools and productivity features. 📚✨
