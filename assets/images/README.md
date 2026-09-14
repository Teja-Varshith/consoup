# Image assets

## `google_logo.png` — required for the sign-in button

Drop the official four-colour Google "G" here, named exactly `google_logo.png`.

- Source: https://developers.google.com/identity/branding-guidelines
- Size: square, at least **72×72px** (3x of the 24px render size). 144×144 is safer still.
- Format: PNG with a transparent background.

Until the file exists the sign-in button renders a neutral "G" monogram instead — see
`_GoogleMark` in `lib/auth/view/login_screen.dart`. The button never crashes on the missing
file, so it is safe to run the app before adding it.

Anything placed in this directory is bundled automatically; the `assets:` block in
`pubspec.yaml` declares the whole folder, so new files need no extra wiring.
