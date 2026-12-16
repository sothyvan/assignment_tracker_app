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

Sample assignment, availability, and session entries are wireframe content. Save, edit, delete, status, availability, and booking operations are not connected yet; those will be implemented one feature at a time. Notifications and reminders are excluded from the current scope.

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
flutter run
```
