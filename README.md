# Tempo

A personal timetable and smart reminder app for Android.

Build a different timetable for each weekday, change a single date without
touching the rest, get reminders before activities start, track what you
completed or missed, and keep your timetable in sync between devices.

## Features

- **Dashboard:** today's timetable, progress, and what's coming up next
- **My Schedule:** a separate timetable for each weekday, with copy between days
- **Calendar:** month, week and day views; change or remove an activity for one
  date only, or add a one-time activity
- **Reminders:** several reminders per activity (5, 10, 15, 30 or 60 minutes
  before, or at the start), snooze, and a master on/off switch
- **Tracking:** mark activities done or missed, with a weekly Analytics page
- **Cloud sync:** sign in to keep your timetable in sync across devices

## Install (Android)

1. Open the [latest release](../../releases/latest) on your phone and download
   `Tempo-1.0.0.apk`.
2. Open the file. Android will ask you to allow installs from your browser or
   file manager. Allow it for this install.
3. Google Play Protect may warn that the app is from an unknown developer.
   Tempo is not on the Play Store, so this is expected.
4. Open Tempo and allow **notifications**. For reminders at exact times, also
   allow **Alarms & reminders** when the Reminders page asks.

Tested on Android 16 (Motorola moto g86 power 5G). Reminders depend on the
phone: some makers' battery savers stop apps from running in the background,
which can delay or block them.

## Things to know

- **Your data is stored on your device**, and also in the cloud if you create an
  account. Each account can only read its own data.
- **The person running the cloud backend can see account data.** The backend is
  a Supabase project owned by the author. Do not store anything sensitive in
  Tempo.
- **There is no password reset.** If you forget your password you cannot get
  back into your cloud account (the timetable on your phone is unaffected).
- **The free hosting pauses after a week without use.** While paused, syncing
  does not work, but the app keeps working on your phone.
- **Android only.** There is no web or iPhone version.

## Building from source

Tempo is built with Flutter and Supabase.

The app is set up to use the author's Supabase project (the URL and publishable
key are in `lib/config/supabase_config.dart`). To run your own copy, create
your own Supabase project, create the tables with Row Level Security, and put
your own URL and publishable key in that file. Never put a secret or
`service_role` key in the app.

## License

MIT. See [LICENSE](LICENSE).
