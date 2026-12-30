# indian_constitution

## Run

Google Sign-In on Android requires the OAuth 2.0 Web application client ID.
Create or copy it from Firebase Console > Project settings > General > Your apps > Web app, then run:

```text
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=481000363787-kaorfsng6dph2uijo0liei3ilvem541d.apps.googleusercontent.com
```

The value is the Web client ID ending in `.apps.googleusercontent.com`, not the Android client ID.

For Android, in Firebase Console > Project settings > Your apps > Android app, add this
debug SHA-1 and download the refreshed `google-services.json` into `android/app/`:

```text
AB:1F:43:37:DB:65:12:C7:3E:B8:B4:61:74:FD:6E:8D:C3:B0:DE:EF
```

Also enable Google in Firebase Console > Authentication > Sign-in method. Then uninstall
the existing app from the device and run the command above again.

## Quiz questions

The read-and-match lessons are in `scripts/quiz/lessons.py`. The questions are
in `scripts/quiz/`, one file a topic, each with the right
answer first and the words from the source it rests on. After editing, run

```text
python scripts/build_quiz.py
```

It writes `assets/quiz.json` and refuses if a quoted passage is no longer in the
article, schedule or amendment it cites. Run it too after rebuilding the text.
