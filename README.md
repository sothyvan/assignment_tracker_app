# Assignment Tracker

An offline Flutter app for students to organize assignments and plan study time.

## Current scope

- Manage assignment details and completion status.
- Calculate assignment priority from deadline and estimated effort.
- Maintain weekly study availability.
- Check study capacity and plan sessions before assignment deadlines.
- Local notifications and reminders are out of scope for now. They may be reconsidered if time remains after the core features are complete.

## App frame

The current UI follows the Milestone 3 low-fidelity wireframe direction: black text, white backgrounds, plain rectangular outlines, and no final color styling. It includes Assignment List, Assignment Details, Assignment Form, Subject Form, Weekly Availability, Availability Block Form, Study Planning, Study Session Form, and Study Plan screens. Filters are All, Pending, and Completed. Shared widgets live under `lib/widgets/shared/`.

Assignments are stored locally using `shared_preferences`. The sample assignments are seeded on first launch, and new assignments persist across app restarts. Assignment form validation covers the required title, subject, and deadline. Status changes, deletion, availability persistence, and study-session booking are not connected yet. Notifications and reminders are excluded from the current scope.

## Project structure

```text
lib/
├── app/       # App shell and top-level navigation
├── model/     # Domain models
├── screens/   # Screen-level UI
├── service/   # Business rules and operations
└── widgets/   # Shared UI components
test/          # Service tests
```

## Run the app

```sh
flutter pub get
flutter run -d chrome
```

The `web_dev_config.yaml` file fixes the Chrome development server to port `8080`, so the normal run command keeps using the same browser storage origin. Browser storage is scoped to the site origin, including its port. Flutter 3.38 or newer is required for this configuration file; command-line port options take precedence over it.
