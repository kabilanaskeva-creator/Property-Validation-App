# ValuPro Field - Employee App

A comprehensive Flutter field management and site inspection application for site engineers.

## Project Structure

```
employee/
│
├── android/
├── ios/
├── web/
├── windows/
├── linux/
├── macos/
│
├── assets/
│   ├── images/
│   ├── icons/
│   ├── fonts/
│   └── animations/
│
├── lib/
│   │
│   ├── main.dart
│   │
│   ├── app/
│   │   ├── app.dart
│   │   ├── routes/
│   │   │   └── app_routes.dart
│   │   └── theme/
│   │       ├── app_colors.dart
│   │       ├── app_theme.dart
│   │       └── app_text_styles.dart
│   │
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart
│   │   │   └── api_constants.dart
│   │   ├── network/
│   │   │   ├── api_client.dart
│   │   │   └── api_service.dart
│   │   ├── utils/
│   │   ├── helpers/
│   │   └── widgets/
│   │
│   ├── models/
│   │   ├── employee_model.dart
│   │   └── user_model.dart
│   │
│   ├── services/
│   │   ├── auth_service.dart
│   │   └── employee_service.dart
│   │
│   ├── providers/
│   │   ├── auth_provider.dart
│   │   └── employee_provider.dart
│   │
│   ├── screens/
│   │   ├── splash/
│   │   │   └── splash_screen.dart
│   │   │
│   │   ├── auth/
│   │   │   ├── login_screen.dart
│   │   │   └── forgot_password_screen.dart
│   │   │
│   │   ├── dashboard/
│   │   │   └── dashboard_screen.dart
│   │   │
│   │   ├── employees/
│   │   │   ├── employee_list_screen.dart
│   │   │   ├── employee_detail_screen.dart
│   │   │   └── add_employee_screen.dart
│   │   │
│   │   └── profile/
│   │       └── profile_screen.dart
│   │
│   └── widgets/
│       ├── custom_button.dart
│       ├── custom_text_field.dart
│       └── loading_widget.dart
│
├── test/
│   ├── widget_test.dart
│   └── unit/
│
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## Features Implemented from Reference Screens

1. **Dashboard / Home Screen**:
   - Royal blue ValuPro Field top header with shield icon, engineer title, moon theme switch, notification bell with red badge, and RS avatar.
   - Status summary cards (New: 1, Accepted: 1, In Progress: 0, Rework: 0, Completed: 5).
   - Upcoming site visits section with overdue badges, customer details, bank partners, and location.

2. **My Tasks Screen**:
   - Filter pills (New, Accepted, In Progress, Completed, Rework) with scroll track and arrow indicators.
   - Real-time search by file number, customer, and property.
   - Detailed task cards with status badges and overdue flags.

3. **Expense & Claims Screen**:
   - Styled consistently with the task screen layout.
   - Filter pills (All, Pending, Approved, Rejected).
   - Search bar and + New Claim submission dialog.

4. **Task History Screen**:
   - Lists completed tasks with green badges, inspection dates, banks, and locations.

5. **Alerts & Push Notifications**:
   - Unread/All notification filters and "Mark all read" action.
   - Interactive push notification trigger for simulating live in-app push notifications.
   - Tapping "Open record →" navigates directly to the task inspection details.

6. **Profile Screen**:
   - Large avatar with initials "RS", engineer name "Ravi Shankar", role "Site Engineer".
   - Account information cards (email, phone, completed tasks: 5, open tasks: 2).
   - Functional Dark mode toggle switch.
   - Outlined red "Sign out" button with logout navigation.
