# FinTrace - AI Coding Agent Instructions

## Project Overview
**FinTrace** is a Flutter mobile application for personal financial management targeting the Ivorian market. It integrates Firebase for authentication and data persistence, with a clean three-layer architecture: Data → Domain (via repositories) → Presentation.

## Architecture Pattern: Three-Layer Clean Architecture

```
lib/
├── core/              # Shared code: constants, theme, utilities
├── data/              # API/local storage + models + repositories
├── presentation/      # UI screens + widgets + state (Riverpod)
└── main.dart
```

**Data Flow**: UI (Presentation) → State (Riverpod Provider) → Repository (Data) → Service/API
- **Repositories** are the critical abstraction layer - they handle all data access logic
- **Providers** wrap repositories for reactive state management
- **Services** (ApiClient, LocalStorageService) handle low-level I/O

## Key Technologies & Patterns

### State Management: Riverpod (NOT Provider)
Despite `provider` in pubspec.yaml, the project uses **`flutter_riverpod`**. All providers should be:
- Created as `final authProvider = StateNotifierProvider(...)` 
- Wrapped in `ProviderScope` in main.dart
- Example: [lib/presentation/providers/auth_provider.dart](lib/presentation/providers/auth_provider.dart)

### Firebase Integration
- **Initialization**: Done in main.dart with `Firebase.initializeApp(DefaultFirebaseOptions.currentPlatform)`
- **Configuration**: Auto-generated [lib/firebase_options.dart](lib/firebase_options.dart) + [android/app/google-services.json](android/app/google-services.json)
- **Services**: Create wrapper repositories (e.g., `auth_repository.dart`) that use `FirebaseAuth` - don't expose Firebase directly to UI

### API Communication with Dio
[lib/data/services/api_client.dart](lib/data/services/api_client.dart) provides:
- Centralized Dio instance with interceptors (auth tokens, error handling)
- All network calls should go through repositories using this client
- Pattern: `final response = await _apiClient.dio.post('/endpoint')`

### Localization & Constants
- All UI strings in [lib/core/constants/app_strings.dart](lib/core/constants/app_strings.dart) (French by default)
- All colors in [lib/core/constants/app_colors.dart](lib/core/constants/app_colors.dart)
- Never hardcode strings or colors - use constants

### Logging
Use [lib/core/utils/app_logger.dart](lib/core/utils/app_logger.dart):
```dart
AppLogger.info('Success');
AppLogger.error('Error message', error, stackTrace);
```

## Developer Workflows

### Build & Run
```bash
flutter pub get                    # Install dependencies
flutter run                        # Run on default device
flutter run -d windows            # Specify platform (web, macos, linux, windows)
```

### Firebase Setup (First-time)
See [FIREBASE_SETUP.md](FIREBASE_SETUP.md) for detailed steps:
1. Create project at https://console.firebase.google.com
2. Register Android app (get SHA-1 from keytool)
3. Download google-services.json → android/app/
4. Initialize with `.env` configuration

### Environment Configuration
- `.env` file controls API base URLs and other config
- Load via `flutter_dotenv` before Firebase init
- Example patterns in [GETTING_STARTED.md](GETTING_STARTED.md)

## Critical Implementation Patterns

### Creating a New Feature (e.g., Transactions)
1. **Model** [lib/data/models/transaction_model.dart](lib/data/models/transaction_model.dart):
   - Dart serializable with `toJson()`/`fromJson()`
   - Include all fields from API contract

2. **Repository** [lib/data/repositories/transaction_repository.dart](lib/data/repositories/transaction_repository.dart):
   - Inject ApiClient & LocalStorageService
   - Public methods return `Future<T>` or `Stream<T>`
   - Handle error mapping (network errors → domain errors)

3. **Provider** [lib/presentation/providers/transaction_provider.dart](lib/presentation/providers/transaction_provider.dart):
   - Use StateNotifierProvider or FutureProvider
   - Expose only what UI needs
   - Handle loading/error states

4. **Screen/Widget**: Call provider via `ref.watch()` or `ref.read()`

### Data Validation
[lib/core/utils/app_validator.dart](lib/core/utils/app_validator.dart) provides:
- Email, password, name, amount validators
- Call validators in TextFormField or before API calls
- Return error messages via AppSnackbar

### Error Handling
- **UI errors**: Show via `AppSnackbar.showError(context, message)`
- **Network errors**: Map Dio exceptions in repositories
- **Logging**: Always log errors with `AppLogger.error()` for debugging

## Project Structure Conventions

### Naming & Organization
- **Screens**: `/presentation/screens/{feature}/{feature}_screen.dart`
- **Providers**: `/presentation/providers/{feature}_provider.dart` (StateNotifier or Riverpod hooks)
- **Repositories**: `/data/repositories/{feature}_repository.dart`
- **Models**: `/data/models/{feature}_model.dart`
- **Services**: `/data/services/{service_name}.dart` (e.g., api_client.dart)

### Multi-platform Targets
Project builds for: Android, iOS, Web, Windows, macOS, Linux
- Platform-specific logic (e.g., file paths) goes in services
- UI should be platform-agnostic using Material Design 3
- Test on multiple platforms before committing

## Documentation References
- **Architecture rationale**: [README_ARCHITECTURE.md](README_ARCHITECTURE.md)
- **Full project structure**: [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)
- **Setup walkthrough**: [GETTING_STARTED.md](GETTING_STARTED.md)
- **Firebase configuration**: [FIREBASE_SETUP.md](FIREBASE_SETUP.md)

## What NOT to Do
- ❌ Don't hardcode strings/colors - use constants
- ❌ Don't expose Firebase/Dio directly to UI - use repositories
- ❌ Don't mix business logic in widgets - keep in providers/repositories
- ❌ Don't create new services without discussing with team (use existing ApiClient/LocalStorage)
- ❌ Don't skip error logging - always log failures
