# meal_planner

A Flutter app for meal planning with weekly schedules, grocery lists, and recipe management.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Running on Android Emulator

See the official Flutter Android setup guide: https://docs.flutter.dev/platform-integration/android/setup

### List available devices

```bash
flutter devices
flutter emulators
```

### Launch an emulator

```bash
flutter emulators --launch MealPlannerARM
```

### Run the app

```bash
ANDROID_SDK_ROOT=~/Library/Android/sdk flutter run -d emulator-5554
```

Or to select a device automatically:

```bash
flutter run
```

## Running on Physical Android Phone

### Enable Developer Options on your phone
1. Go to **Settings → About Phone**
2. Tap **Build Number** 7 times
3. You'll see "Developer mode enabled"

### Enable USB Debugging
1. Go to **Settings → System → Developer Options**
2. Enable **USB debugging**
3. When prompted, tap **Allow** to authorize your computer

### Connect and Run
```bash
# Check connected devices
flutter devices

# Run on your phone
flutter run
```