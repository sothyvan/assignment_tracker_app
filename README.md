# Assignment Tracker

An offline Flutter app for students to organize assignments and plan study time.

## Current scope

- Manage assignment details and completion status.
- Calculate assignment priority from deadline and estimated effort.
- Maintain weekly study availability.
- Check study capacity and plan sessions before assignment deadlines.
- Local notifications and reminders are out of scope for now. They may be reconsidered if time remains after the core features are complete.

## App frame

The UI follows the Milestone 3 wireframe layouts with black text and primary controls, white backgrounds, softly rounded borders, and subtle status tints. It includes Assignment List, Assignment Details, Assignment Form, Subject Form, Weekly Availability, Availability Block Form, Study Planning, Study Session Form, and Study Plan screens. Filters are All, Pending, and Completed. Shared widgets live under `lib/widgets/shared/`.

Assignments are stored locally using `shared_preferences`. New installations start with no assignments, subjects, availability blocks or study sessions. Tap **Add** and then **+ Add subject** to create your first assignment. Previously saved data, including samples from older versions, stays on the device until you delete it. Adding, editing, marking completed, reopening as pending, and deleting an assignment all persist across app restarts. Assignment form validation covers the required title, subject, and deadline. Weekly Availability saves recurring blocks locally, groups them by weekday, and allows adjacent time ranges while rejecting overlaps on the same day.

Assignment priority and overdue labels refresh at each minute boundary and when the app resumes. Past deadlines are allowed. Estimated effort is optional and must be at least one minute when entered.

For availability and study sessions, choose **End of day (24:00)** in the end-time picker to finish at midnight. The ordinary 00:00 time means the beginning of the selected day. A session can end at midnight but cannot continue into the next day.

Use **Plan Study Time** on a pending assignment to compare its remaining effort with unbooked time before the deadline. **Book a session** suggests the earliest available slot, up to 60 minutes. You can adjust the date and times before saving. The Study Plan groups saved sessions by date and allows sessions to be edited or deleted. Edited sessions follow the same booking rules, and deleted sessions free their booked time. Deleting an assignment also removes its sessions.

When editing an assignment, keep its estimate at least as long as the total time already booked and its deadline at or after the last session ends. You can change or delete weekly availability as long as it still covers ongoing and future bookings. If a change conflicts, move or delete the affected sessions in **Study Plan** first.

Use **+ Add subject** on the Assignment Form to save a custom subject locally. It is selected immediately and stays available even if you cancel or later delete the assignment.

## Storage recovery

If startup fails, the app identifies the affected records and offers **Retry**. Retry reads local storage again. It can recover from temporary read failures. If the saved records are damaged, the app keeps them intact and blocks editing until the data can be read. Clearing app storage would erase local work.

If an assignment save fails, the form keeps your draft open. Try saving again before leaving the form. Unsaved drafts are held in memory only.

## Project structure

```text
lib/
├── app/       # App shell and top-level navigation
├── model/     # Domain models
├── screens/   # Screen-level UI
├── service/   # Business rules and operations
└── widgets/   # Shared UI components
test/          # App flows, storage recovery and service tests
```

## Run the app

```sh
flutter pub get
flutter run -d chrome
```

The `web_dev_config.yaml` file fixes the Chrome development server to port `8080`, so the normal run command keeps using the same browser storage origin. Browser storage is scoped to the site origin, including its port. Flutter 3.38 or newer is required for this configuration file; command-line port options take precedence over it.
