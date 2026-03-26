# KidVids - Kids Video App

A Flutter application for parents to manage and share safe YouTube Shorts videos for their kids.

## Features

- **Sample Videos**: Pre-loaded YouTube Shorts that play when you first open the app
- **User Authentication**: Register, login, email verification, and password reset
- **Video Management**: Add multiple YouTube Shorts URLs at once
- **Random Playback**: Videos play randomly, not sequentially
- **Profile Management**: Change email, password, or delete account
- **Clean UI**: TikTok-style vertical video swiping

## Getting Started

### Prerequisites

- Flutter SDK (latest stable version)
- Firebase account
- Android Studio / VS Code

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd kidvids
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   
   The `lib/firebase_options.dart` file is ignored from version control. You need to configure your own Firebase project:
   
   a. Go to [Firebase Console](https://console.firebase.google.com/)
   
   b. Create a new project or select existing one
   
   c. Enable **Authentication** (Email/Password sign-in method)
   
   d. Enable **Firestore Database** (start in test mode for development)
   
   e. Run FlutterFire CLI to configure:
      ```bash
      flutterfire configure
      ```
   
   f. Select your Firebase project and follow the prompts

4. **Run the app**
   ```bash
   flutter run
   ```

## How to Use

### For First-Time Users

1. Open the app - you'll see sample videos playing
2. Swipe up/down to navigate videos
3. Tap the **Login** tab at the bottom
4. Click **Register** to create an account
5. Check your email for verification link
6. Return to app and login

### Adding Videos

1. Login to your account
2. Go to **Profile** tab
3. Tap **Add New Video**
4. Paste YouTube Shorts URLs (multiple URLs separated by commas or newlines)
5. Tap **Add Videos**

### Minimum Requirements

- You need at least **2 videos** to start watching your own videos
- Videos must be valid YouTube Shorts URLs

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── firebase_options.dart     # Firebase config (ignored from git)
├── models/
│   └── video_item.dart       # Video data model
├── providers/
│   └── auth_provider.dart    # Authentication state management
├── screens/
│   ├── main_app_screen.dart  # Main app with bottom navigation
│   ├── videos_screen.dart    # Video player screen
│   ├── profile_screen.dart   # User profile and video management
│   ├── login_screen.dart     # Login screen
│   ├── register_screen.dart  # Registration screen
│   ├── email_verification_screen.dart
│   ├── forgot_password_screen.dart
│   ├── add_video_screen.dart
│   ├── change_email_screen.dart
│   ├── change_password_screen.dart
│   └── delete_account_screen.dart
├── services/
│   ├── auth_service.dart     # Firebase authentication service
│   └── firebase_video_service.dart  # Firestore video operations
└── config/
    └── firebase_options.dart # Firebase configuration template
```

## Dependencies

- `firebase_core` - Firebase initialization
- `firebase_auth` - User authentication
- `cloud_firestore` - Database for storing videos
- `youtube_player_flutter` - YouTube video playback
- `provider` - State management
- `flutter_launcher_icons` - App icon generation

## Building for Production

### Android
```bash
flutter build apk --release
# or
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## Important Notes

- **Firebase Configuration**: The `firebase_options.dart` file contains sensitive Firebase credentials and is ignored from version control. Each developer must configure their own.
- **API Keys**: Never commit API keys or sensitive configuration files to version control.
- **Environment Variables**: Use `.env` files for local development (ignored from git).

## Troubleshooting

### Firebase Initialization Error
Make sure you've run `flutterfire configure` and the `firebase_options.dart` file exists in the `lib/` directory.

### Video Not Playing
- Check internet connection
- Verify YouTube URL is valid
- Make sure video is not region-restricted

### Build Errors
Run `flutter clean` and then `flutter pub get`

## License

This project is private and proprietary.

## Support

For issues or questions, please contact the development team.
