# Komnotmorng

Komnotmorng is a schedule and reminder app built with Flutter. It lets users organise tasks, track progress, and receive reminders. The project includes a Flutter client and a Node.js/Express API backed by MySQL.

## Features

- User registration and login
- Create, view, update, and delete schedules
- Organise schedules by category and priority
- Schedule history and weekly progress
- Light, dark, and system theme modes
- Optional on-device reminders for supported mobile platforms
  - Reminder five minutes before a schedule starts
  - Reminder when the schedule starts
  - Pending reminders are refreshed from the schedules returned by the API
- Backend email reminders
  - Email five minutes before a schedule starts
  - Email when a schedule starts
- Update the account email after confirming the account password

> **Reminder behaviour:** On-device notifications require notification permission. Android exact-alarm access may also be requested; when it is unavailable, the app schedules inexact reminders. The backend email checker runs every 60 seconds.

## Tech stack

### Flutter application

- Flutter and Dart
- GetX for state management and navigation
- Dio for HTTP requests
- Shared Preferences for local session and theme settings
- `flutter_local_notifications`, `timezone`, and `flutter_timezone` for local notification support

### Backend

- Node.js
- Express 5
- MySQL 8
- `mysql2` for database access
- Nodemailer for email delivery
- Docker Compose for the backend and database containers

## Repository structure

```text
.
├── android/                 # Android platform project
├── assets/                  # App assets
├── backend/
│   ├── config/              # Database connection
│   ├── controllers/         # Request handlers
│   ├── models/              # Database queries
│   ├── routes/              # Express routes
│   ├── services/            # Email and reminder services
│   ├── docker-compose.yml
│   ├── dockerfile
│   ├── init.sql              # MySQL table and view definitions (no application records)
│   ├── package.json
│   └── server.js
├── ios/                     # iOS platform project
├── lib/
│   ├── constants/           # API configuration
│   ├── core/                # Shared app logic and theme
│   ├── data/                # Local storage
│   ├── features/            # Feature-specific UI
│   ├── models/              # Data models
│   ├── services/            # App services, including reminders
│   ├── viewmodels/          # GetX view models
│   ├── views/               # Screens
│   └── main.dart
├── test/                    # Flutter tests
├── pubspec.yaml
└── README.md
```

## Requirements

Install the following tools before running the project:

- Flutter SDK and Dart SDK compatible with `pubspec.yaml`
- Android Studio or another supported Flutter development environment
- Node.js 22 or later
- MySQL 8, or Docker with the Docker Compose plugin
- A Gmail account with an app password if backend email reminders are required

## Run the Flutter app

1. Clone the repository:

   ```bash
   git clone https://github.com/Phanuth25/komnotmorng.git
   cd komnotmorng
   ```

2. Install Flutter dependencies:

   ```bash
   flutter pub get
   ```

3. Configure the API URL.

   The app selects a development URL based on the platform:

   | Platform | Default development URL |
   |---|---|
   | Android emulator | `http://10.0.2.2:3000/api` |
   | iOS simulator | `http://localhost:3000/api` |
   | Web and desktop | `http://localhost:3000/api` |

   You can override the URL at build/run time:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://YOUR_SERVER:3000/api
   ```

   Replace `YOUR_SERVER` with the address of the machine running the API. A physical phone must be able to reach that machine over the network.

   **Deployment note:** The current release URL in `lib/constants/api_constant.dart` is `http://localhost:3000/api`. Set a reachable production URL before distributing a release build.

4. Start the app:

   ```bash
   flutter run
   ```

## Run the backend

The API expects a MySQL database and the environment variables below.

1. Open the backend directory:

   ```bash
   cd backend
   npm install
   ```

2. Create a `.env` file inside `backend/`:

   ```dotenv
   PORT=3000
   DB_HOST=127.0.0.1
   DB_PORT=3306
   DB_NAME=komnotmorng
   DB_USER=root
   DB_PASSWORD=YOUR_MYSQL_PASSWORD
   GMAIL_USER=your-email@gmail.com
   GMAIL_APP_PASSWORD=YOUR_GMAIL_APP_PASSWORD
   APP_TIMEZONE=Asia/Phnom_Penh
   ```

   Change the database name and credentials to match your MySQL setup. Email variables are needed for backend email reminders. Keep real credentials out of Git.

3. Create the database and import the schema (see [Database setup](#database-setup)), then start the server:

   ```bash
   npm run dev
   ```

   The API listens on port `3000` by default.

## Database setup

The schema is stored in `backend/init.sql`. It creates the `users`, `categories`, and `schedules` tables and the `schedule_with_category` view. It contains database structure, not your application's user or schedule records.

### Existing local MySQL server

Run these commands from the repository's `backend/` directory. Replace `komnotmorng` if your `DB_NAME` uses a different database name:

```bash
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS komnotmorng CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
mysql -u root -p komnotmorng < init.sql
```

Enter your MySQL password when prompted. Make sure the `DB_NAME`, `DB_USER`, and `DB_PASSWORD` values in `backend/.env` match this database.

**Important:** The SQL file contains `DROP TABLE IF EXISTS` statements. Importing it into a database that already has tables with these names can delete those tables and their data. Back up an existing database before importing, or use a fresh database.

### Docker Compose

The Compose file is `backend/docker-compose.yml`. It starts the API and MySQL containers. Its MySQL service mounts `backend/init.sql` into the MySQL initialization folder, so the schema is imported automatically when MySQL initializes a new, empty data volume.

1. Create `backend/.env` with the Compose settings:

   ```dotenv
   DB_NAME=komnotmorng
   DB_PASSWORD=YOUR_MYSQL_PASSWORD
   GMAIL_USER=your-email@gmail.com
   GMAIL_APP_PASSWORD=YOUR_GMAIL_APP_PASSWORD
   APP_TIMEZONE=Asia/Phnom_Penh
   ```

2. From the `backend/` directory, start the containers:

   ```bash
   docker compose up --build -d
   docker compose logs -f app
   ```

3. To stop the containers:

   ```bash
   docker compose down
   ```

**Important:** MySQL initialization scripts run only when the data directory is first created. If the `mysql_data` volume already contains a database, adding or changing `init.sql` will not automatically import it again. The command `docker compose down -v` removes the Compose volumes, including the database data, so use it only when you intentionally want to delete that data and initialize a fresh database.

## API configuration

The Flutter API base URL is centralised in:

- `lib/constants/api_constant.dart`

The Express application and route registration are in:

- `backend/server.js`

The backend database connection is configured in:

- `backend/config/db.js`

Do not put database passwords, Gmail app passwords, or other secrets in Flutter code or commit them to the repository.

## Tests and analysis

Run Flutter's static analyzer and test suite from the repository root:

```bash
flutter analyze
flutter test
```

Run backend development mode from `backend/`:

```bash
npm run dev
```

The backend package currently does not define an automated test suite.

## Current project notes

- The Flutter client and backend must use API URLs that are reachable from the device running the app.
- Android notification permissions and exact-alarm settings are controlled by the Android operating system.
- Email reminders depend on valid Gmail SMTP credentials and the configured application timezone.
- Verify database schema setup, environment variables, and platform permissions when setting up a new development machine.

## License

No license has been specified in this repository yet.
