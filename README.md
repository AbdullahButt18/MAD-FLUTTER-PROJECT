# FormCheck | AI-Powered Fitness & Form Detection

FormCheck is a Flutter-based Android fitness application that uses the phone camera and Google ML Kit Pose Detection to count exercise repetitions and evaluate exercise form.

The application currently supports three exercises:
- Squats
- Push-ups
- Jumping Jacks

It also includes user signup/login, workout summaries, saved workout history, progress charts, and a profile section.

## 1. Technologies Used

- Flutter & Dart
- Google ML Kit Pose Detection
- Camera
- SQLite (sqflite)
- Shared Preferences
- Flutter TTS (Voice Coach)
- FL Chart (Progress Charts)
- Provider
- Flutter SVG

## 2. Requirements

Install the following before running the project:

1. **Flutter SDK:** https://flutter.dev
2. **Android Studio:** Required for Android SDK and build tools.
3. **Visual Studio Code:** Install Flutter and Dart extensions.
4. **Real Android Phone:** Required for testing camera-based exercise detection.
5. **USB Cable:** Must support data transfer.

Verify your Flutter installation:

```bash
flutter doctor
```

Resolve any reported issues before proceeding.

## 3. Windows Developer Mode Setup

Windows users need Developer Mode enabled because some Flutter plugins require symbolic link support.

Open PowerShell or Command Prompt and execute:

```bash
start ms-settings:developers
```

Turn Developer Mode ON, then reopen your terminal.

## 4. Download the Project

Clone the GitHub repository:

```bash
git clone https://github.com/abdullahbutt18/mad-flutter-project.git
```

Open the downloaded project folder in VS Code:

```bash
cd mad-flutter-project
code .
```

Alternatively, download the repository as a ZIP file and extract it.

## 5. Install Dependencies

Open the VS Code terminal inside the project folder and run:

```bash
flutter pub get
```

This downloads all required Flutter packages.

The first download may take several minutes depending on your internet connection.

## 6. Connect Your Android Phone

Enable USB debugging on your Android device:

1. Open Settings → About Phone.
2. Tap Build Number seven times to enable Developer Options.
3. Open Developer Options.
4. Enable USB Debugging.
5. Connect your phone using a USB data cable.
6. Select File Transfer mode if prompted.
7. Allow USB debugging on your phone.

Some phone brands, including Infinix, Xiaomi, Oppo, and Vivo, may also require enabling Install via USB.

Check whether Flutter detects your device:

```bash
flutter devices
```

## 7. Run the Application

Once your phone is connected, execute:

```bash
flutter run
```

The first build may take approximately 5–15 minutes because Gradle needs to download Android libraries and ML Kit dependencies.

Keep your phone unlocked and accept any installation prompts.

## 8. Important Application Notes

### Real Phone vs Android Emulator

A real Android phone is recommended for testing the camera and pose detection features.

The emulator may display a simulated camera image without a real person, so exercise detection cannot be properly tested there.

The following sections can still be explored on an emulator:

- Login and Signup
- Today
- Train
- Progress
- Profile

### Camera Permission

Allow camera access when the application requests permission for the first time.

### Local Data Storage

User accounts and workout history are stored locally on the device.

- A new phone starts with empty data.
- Reinstalling the application removes its locally stored data.
- Users need to sign up again after reinstalling.

**Security note:** This is a class project. Passwords are currently stored as plain text on the device. A production application should use secure password hashing or an authentication service such as Firebase Authentication.

### Screen Orientation

The application locks the screen to portrait orientation while the camera is open.

Keep your phone upright during exercise detection.

## 9. How to Perform Each Exercise

For accurate pose detection, keep your entire body visible, stand approximately 2–3 metres away from the phone, and use good lighting.

### Squat
- Position the phone upright.
- Stand sideways to the camera.
- Wait for the message: "Ready, start squatting".
- Begin performing squats.

### Push-up
- Position the phone close to the floor, leaning against something stable.
- Place it approximately 2.5–3 metres to your side.
- Your body should appear horizontally across the screen.
- Hold a plank until the application says: "Ready, start your push-ups".

### Jumping Jack
- Face the phone directly.
- Stand approximately 2.5 metres away.
- Keep your arms down and feet together.
- Wait for the message: "Ready, start jumping".

## 10. How the Pose Detection Works

The application follows this basic processing pipeline:

Camera Frame → Google ML Kit Pose Detection → 33 Body Landmarks → Joint Angle Calculation → Exercise Counter → Form Evaluation

A state machine tracks exercise movements and counts repetitions when the user completes the required movement.

A repetition is considered clean when the exercise reaches the required depth and posture conditions.

**Form Score:**

Clean Repetitions / Total Repetitions × 100

### Exercise Detection Logic

**Squat**
- Knee angle below 120° and then above 160° counts one repetition.
- A clean repetition requires knee angle ≤100° and an upright back.

**Push-up**
- Elbow angle below 100° and then above 150° counts one repetition.
- A clean repetition requires elbow angle ≤90° and a straight body position.

**Jumping Jack**
- Arms move above the shoulders and feet move wider than the shoulders.
- Returning to the closed position completes one repetition.
- A clean repetition requires both arms and feet to reach the required positions.

The counters also wait approximately one second for a stable starting position before counting repetitions.

## 11. Project Structure

```text
mad-flutter-project/
│
├── android/
├── assets/
│   └── images/
│       └── formcheck_logo.svg
│
├── ios/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   └── storage/
│   │       ├── user_store.dart
│   │       └── session_store.dart
│   │
│   ├── features/
│   │   ├── onboarding/
│   │   ├── auth/
│   │   ├── workout_hub/
│   │   ├── live_coach/
│   │   └── session_report/
│   │
│   └── shared/
│
├── linux/
├── macos/
├── web/
├── windows/
│
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
└── README.md
```

### Main Modules

- **Onboarding:** Splash screen and automatic login.
- **Authentication:** Signup and login.
- **Workout Hub:** Today, Train, Progress, Profile, and exercise selection.
- **Live Coach:** Camera processing, pose detection, skeleton painter, joint calculations, and exercise counters.
- **Session Report:** Displays workout summaries after completing an exercise.
- **Core Storage:** Handles user accounts and workout history.
- **Shared:** Reusable UI components.

## 12. Troubleshooting

| Problem | Solution |
|---|---|
| Building with plugins requires symlink support | Enable Windows Developer Mode and rerun `flutter pub get`. |
| `flutter pub get` hangs or fails | Check internet connection and retry. |
| Phone not detected | Check USB cable, USB debugging, and File Transfer mode. |
| Gradle build takes a long time | Wait for the first build to download dependencies. |
| Changes don't appear | Press Shift + R for hot restart or stop and rerun. |
| Camera displays a blocky image | Use a real Android phone instead of an emulator. |
| AndroidManifest.xml changes don't apply | Stop and restart the application. |

For development, use:

```bash
flutter run
```

You can also build a debug APK using:

```bash
flutter build apk --debug
```

## 13. Author

**Abdullah Bashir**

GitHub: https://github.com/abdullahbutt18

**Project:** FormCheck  
**Course:** Mobile Application Development
