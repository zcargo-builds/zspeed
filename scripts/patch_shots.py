"""Patch a copy of the ZSpeed app for screenshot capture.

Only three things change, all behind the SHOTS_GUEST dart-define:
  1. App Check is not activated (a simulator debug build cannot mint an
     AppleDeviceCheck token, and App Check would block Firestore reads).
  2. The first-run onboarding slides and the delivery-location picker are
     skipped so the app opens on the customer shell.
  3. The login gate renders the customer app instead of the login page, so the
     real home screen can be captured without an account.

No widget, text, layout or data is added, changed or faked.
"""
import sys

import os

path = sys.argv[1] if len(sys.argv) > 1 else ('app/lib/main.dart' if os.path.exists('app/lib/main.dart') else 'lib/main.dart')
src = open(path).read()
before = src

# 1. App Check off in shots mode
old = "          if (!kIsWeb) {\n            await FirebaseAppCheck.instance.activate("
new = "          if (!kIsWeb && !const bool.fromEnvironment('SHOTS_GUEST')) {\n            await FirebaseAppCheck.instance.activate("
assert old in src, 'appcheck anchor missing'
src = src.replace(old, new, 1)

# 2. Skip onboarding + location gates
old = "_onboardingCompleted = isCompleted || kIsWeb;"
assert old in src, 'onboarding anchor missing'
src = src.replace(old, "_onboardingCompleted = isCompleted || kIsWeb || const bool.fromEnvironment('SHOTS_GUEST');", 1)

old = "_initialLocationSet = isLocationSet || kIsWeb;"
assert old in src, 'location anchor missing'
src = src.replace(old, "_initialLocationSet = isLocationSet || kIsWeb || const bool.fromEnvironment('SHOTS_GUEST');", 1)

# 3. Login gate -> customer shell
old = """    if (!authState.isAuthenticated) {
      return const LoginPage();
    }"""
new = """    if (!authState.isAuthenticated) {
      if (const bool.fromEnvironment('SHOTS_GUEST')) {
        return AuthenticatedApp(
          currentUser: AppUser(
            id: 'shots-guest',
            name: 'Guest',
            email: 'guest@example.com',
            type: UserType.customer,
          ),
        );
      }
      return const LoginPage();
    }"""
assert old in src, 'auth gate anchor missing'
src = src.replace(old, new, 1)

assert src != before
open(path, 'w').write(src)
print('patched', path)
