# StampBook

A minimalist passport-themed mobile application for collecting travel stamps from around the world.

## Features

- **Dark & Light Mode** - Toggle between dark and light themes seamlessly
- **Minimalist Design** - Clean black & white aesthetic with elegant typography
- **Passport Theme** - Digital passport interface for collecting location stamps
- **Simple Navigation** - Two primary actions: Capture Stamp and View Collection

## Screens

### Landing Screen
- Passport icon at the top
- Title: "StampBook"
- Subtitle: "Collect the world, one stamp at a time."
- Central passport card with globe icon
- Two primary buttons:
  - **Capture Stamp** - Primary filled button
  - **My Collection** - Outlined secondary button
- Stats footer: "127 Stamps • 14 Countries • 62 Cities"
- Theme toggle at the bottom

## Theme

### Dark Mode (Default)
- Background: `#000000` (Black)
- Text/Icons: `#FFFFFF` (White)
- Borders/Dividers: `#FFFFFF12` (12% white opacity)

### Light Mode
- Background: `#FFFFFF` (White)
- Text/Icons: `#000000` (Black)
- Borders/Dividers: `#00000012` (12% black opacity)

## Getting Started

### Prerequisites
- Flutter SDK (version 3.12.2 or higher)
- Dart SDK (version 3.12.2 or higher)

### Supabase Setup

1. Create a project at [supabase.com](https://supabase.com) and enable the **Google** provider under *Authentication → Providers*.
2. Add redirect URLs under *Authentication → URL Configuration*:
   - Mobile: `io.supabase.flutter://callback`
   - Web: your site URL (e.g. `http://localhost:3000`)
3. Create the `profiles` table in the Supabase SQL editor:

   ```sql
   create table public.profiles (
     id uuid references auth.users on delete cascade primary key,
     email text,
     full_name text,
     avatar_url text,
     updated_at timestamptz default now()
   );

   alter table public.profiles enable row level security;

   create policy "profiles select own" on public.profiles
     for select using (auth.uid() = id);

   create policy "profiles insert own" on public.profiles
     for insert with check (auth.uid() = id);

   create policy "profiles update own" on public.profiles
     for update using (auth.uid() = id);
   ```

4. Copy `.env.example` to `.env` and fill in your project URL and anon key.

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Run `flutter pub get` to install dependencies
4. Run `flutter run` to start the app

## Project Structure

```
lib/
├── main.dart              # App entry point with theme management
├── screens/
│   └── landing_screen.dart   # Main landing screen
```

## Running Tests

```bash
flutter test
```

## Building for Production

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

## License

This project is for educational purposes.
