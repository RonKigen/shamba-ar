# ShambaAR - Quick Start Guide

This guide will help you get the ShambaAR app running on your development machine and understand the codebase structure.

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

- **Flutter SDK** 3.9.0 or higher ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Dart SDK** 3.9.0 or higher (comes with Flutter)
- **Android Studio** or **VS Code** with Flutter extensions
- **Android SDK** (API level 21 or higher)
- **Git** for version control

### Check Your Installation

Run these commands to verify:

```bash
flutter --version
dart --version
flutter doctor
```

The `flutter doctor` command will show you any issues with your setup.

---

## 🚀 Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd shamba_ar
```

### 2. Install Dependencies

```bash
flutter pub get
```

This will download all required Flutter packages.

### 3. Run the App

**On an Emulator/Simulator:**

```bash
flutter run
```

**On a Physical Device:**

1. Enable USB debugging on your Android device
2. Connect via USB
3. Run: `flutter run`

**Hot Reload During Development:**

- Press `r` in the terminal to hot reload
- Press `R` to hot restart
- Press `q` to quit

---

## 📁 Project Structure

```
shamba_ar/
├── lib/
│   ├── main.dart                           # App entry point
│   ├── theme/
│   │   └── app_theme.dart                  # Theme and colors
│   ├── widgets/
│   │   └── common_widgets.dart             # Reusable components
│   └── screens/
│       ├── home_dashboard.dart             # Home screen
│       ├── ar_measure_screen.dart          # AR measurement
│       ├── measurement_results_screen.dart # Results display
│       ├── fence_calculator_screen.dart    # Fence calculator
│       ├── title_deed_matcher_screen.dart  # Title deed comparison
│       ├── dispute_visualizer_screen.dart  # Dispute tool
│       ├── land_insights_screen.dart       # Land analysis
│       ├── saved_plots_screen.dart         # Saved plots list
│       └── settings_screen.dart            # Settings
├── test/                                   # Unit tests
├── android/                                # Android-specific code
├── ios/                                    # iOS-specific code
├── pubspec.yaml                            # Dependencies
├── README.md                               # Project documentation
└── DESIGN.md                               # UI design documentation
```

---

## 🎨 Understanding the Codebase

### Theme System

All colors, text styles, and design tokens are centralized in `lib/theme/app_theme.dart`.

**Example Usage:**

```dart
import 'package:shamba_ar/theme/app_theme.dart';

// Using colors
Container(
  color: AppTheme.primaryGreen,
  child: Text(
    'ShambaAR',
    style: TextStyle(color: AppTheme.highContrastWhite),
  ),
)
```

### Reusable Widgets

Common UI components are in `lib/widgets/common_widgets.dart`.

**Available Components:**

- `PrimaryActionCard` - Large action buttons
- `FeatureCard` - Secondary feature cards
- `InfoCard` - Data display cards
- `AccuracyIndicator` - GPS accuracy display
- `ActionButton` - Styled buttons
- `InstructionBanner` - Contextual instructions
- `SavedPlotListItem` - Plot list items

**Example Usage:**

```dart
import 'package:shamba_ar/widgets/common_widgets.dart';

PrimaryActionCard(
  title: 'Measure Land',
  subtitle: 'Use AR to measure your land',
  icon: Icons.camera_alt,
  onTap: () {
    Navigator.pushNamed(context, '/ar-measure');
  },
)
```

### Navigation

Navigation is configured in `lib/main.dart` using named routes:

```dart
// Navigate to a screen
Navigator.pushNamed(context, '/ar-measure');

// Navigate with arguments
Navigator.pushNamed(
  context,
  '/measurement-results',
  arguments: {'area': 1250.5, 'perimeter': 145.2},
);

// Go back
Navigator.pop(context);
```

**Available Routes:**

- `/ar-measure` - AR Measurement Screen
- `/measurement-results` - Results Screen
- `/fence-calculator` - Fence Calculator
- `/title-deed` - Title Deed Matcher
- `/dispute-visualizer` - Dispute Visualizer
- `/land-insights` - Land Insights
- `/saved-plots` - Saved Plots
- `/settings` - Settings

### Bottom Navigation

The main app uses bottom navigation defined in `MainNavigationScreen`:

```dart
_screens = [
  HomeDashboard(),      // Index 0
  ARMeasureScreen(),    // Index 1
  SavedPlotsScreen(),   // Index 2
  SettingsScreen(),     // Index 3
]
```

---

## 🛠️ Development Workflow

### Making UI Changes

1. **Modify a Screen**
   - Open the screen file in `lib/screens/`
   - Make your changes
   - Save the file
   - Hot reload (`r` in terminal)

2. **Update Theme Colors**
   - Edit `lib/theme/app_theme.dart`
   - Hot restart (`R` in terminal) to see changes

3. **Create a New Widget**
   - Add to `lib/widgets/common_widgets.dart` or create a new file
   - Import where needed

### Adding a New Screen

1. Create the screen file:

```dart
// lib/screens/my_new_screen.dart
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MyNewScreen extends StatelessWidget {
  const MyNewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Screen')),
      body: Center(child: Text('Hello!')),
    );
  }
}
```

2. Add the route in `lib/main.dart`:

```dart
routes: {
  // ... existing routes
  '/my-new-screen': (context) => const MyNewScreen(),
}
```

3. Navigate to it:

```dart
Navigator.pushNamed(context, '/my-new-screen');
```

---

## 🧪 Testing

### Run All Tests

```bash
flutter test
```

### Run Specific Test

```bash
flutter test test/widget_test.dart
```

### Widget Testing Example

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shamba_ar/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const ShambaARApp());
    expect(find.text('ShambaAR'), findsOneWidget);
  });
}
```

---

## 🔍 Code Analysis

### Run Static Analysis

```bash
flutter analyze
```

This checks for:
- Code style issues
- Potential bugs
- Best practice violations

### Format Code

```bash
flutter format lib/
```

This auto-formats your Dart code.

---

## 📱 Building for Production

### Android APK (for testing)

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### Build Modes

- **Debug**: `flutter run` (default, includes debugging tools)
- **Profile**: `flutter run --profile` (for performance testing)
- **Release**: `flutter build apk --release` (optimized, no debugging)

---

## 🎯 Common Tasks

### Task 1: Change Primary Color

1. Open `lib/theme/app_theme.dart`
2. Find `primaryGreen` constant
3. Change the hex color: `Color(0xFF2D5F3F)` to your color
4. Hot restart the app

### Task 2: Add a New Feature Card on Home

1. Open `lib/screens/home_dashboard.dart`
2. Find the `FeatureCard` widgets section
3. Add a new `FeatureCard`:

```dart
FeatureCard(
  title: 'My New Feature',
  description: 'Description here',
  icon: Icons.star,
  iconColor: AppTheme.accentGreen,
  onTap: () {
    Navigator.pushNamed(context, '/my-feature');
  },
),
```

### Task 3: Modify AR Measurement Accuracy Colors

1. Open `lib/widgets/common_widgets.dart`
2. Find `AccuracyIndicator` class
3. Modify the `_statusColor` getter

### Task 4: Change Button Text

1. Find the button in the screen file
2. Modify the `label` parameter:

```dart
ActionButton(
  label: 'New Label',
  icon: Icons.save,
  onPressed: () {},
)
```

---

## 🐛 Debugging

### Enable Debug Mode

Debug mode is enabled by default with `flutter run`.

### Common Issues

**Issue**: Hot reload not working
**Solution**: Use hot restart (`R` in terminal) or restart the app

**Issue**: Package not found
**Solution**: Run `flutter pub get`

**Issue**: Build errors
**Solution**: Run `flutter clean` then `flutter pub get`

**Issue**: Emulator not detected
**Solution**: Run `flutter emulators` to list, then `flutter emulators --launch <id>`

### Logging

Add print statements for debugging:

```dart
print('Debug message: $variable');
```

View logs in the terminal or use:

```bash
flutter logs
```

---

## 📚 Useful Commands

```bash
# Get dependencies
flutter pub get

# Clean build files
flutter clean

# Run app
flutter run

# Run with specific device
flutter run -d <device-id>

# List devices
flutter devices

# Build APK
flutter build apk

# Run tests
flutter test

# Check for issues
flutter doctor

# Analyze code
flutter analyze

# Format code
flutter format lib/
```

---

## 🎓 Learning Resources

### Flutter Documentation
- [Flutter Official Docs](https://docs.flutter.dev/)
- [Widget Catalog](https://docs.flutter.dev/development/ui/widgets)
- [Cookbook](https://docs.flutter.dev/cookbook)

### Material Design
- [Material Design 3](https://m3.material.io/)
- [Material Components](https://docs.flutter.dev/development/ui/widgets/material)

### Dart Language
- [Dart Documentation](https://dart.dev/guides)
- [Language Tour](https://dart.dev/guides/language/language-tour)

---

## 💡 Tips & Best Practices

1. **Use Hot Reload** - Save time by hot reloading changes (`r` key)
2. **Follow Flutter Style** - Run `flutter format` regularly
3. **Test on Real Devices** - Emulators don't show real performance
4. **Use Const Constructors** - Improves performance (`const Widget()`)
5. **Organize Imports** - Keep imports clean and organized
6. **Comment Complex Logic** - Help future you and teammates
7. **Use Theme Constants** - Never hardcode colors/sizes
8. **Check Flutter Doctor** - Regularly run `flutter doctor`

---

## 🤝 Contributing

1. Create a feature branch: `git checkout -b feature/my-feature`
2. Make your changes
3. Test thoroughly: `flutter test`
4. Format code: `flutter format lib/`
5. Commit: `git commit -m "Add my feature"`
6. Push: `git push origin feature/my-feature`
7. Create a pull request

---

## 📞 Getting Help

- Check the [README.md](README.md) for project overview
- Check the [DESIGN.md](DESIGN.md) for UI guidelines
- Run `flutter doctor` for environment issues
- Search [Stack Overflow](https://stackoverflow.com/questions/tagged/flutter)
- Visit [Flutter Community](https://flutter.dev/community)

---

**Happy Coding! 🚀**

Build amazing land measurement experiences for African communities!
