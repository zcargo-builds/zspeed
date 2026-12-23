"""Patch a copy of the ZSpeed app for screenshot capture.

Everything here is behind the SHOTS_GUEST dart-define and changes no widget,
text, layout or data:
  1. App Check is not activated (a simulator build cannot mint an Apple
     device token, and App Check would block Firestore reads).
  2. The first-run onboarding slides and the delivery-location picker are
     skipped.
  3. The customer shell is mounted from the first frame instead of the login
     page, so the real home screen can be captured without an account.
"""
import os
import sys

path = sys.argv[1] if len(sys.argv) > 1 else (
    'app/lib/main.dart' if os.path.exists('app/lib/main.dart') else 'lib/main.dart')

src = open(path).read()
before = src

# 1. App Check off
old = "          if (!kIsWeb) {\n            await FirebaseAppCheck.instance.activate("
new = "          if (!kIsWeb && !const bool.fromEnvironment('SHOTS_GUEST')) {\n            await FirebaseAppCheck.instance.activate("
assert old in src, 'appcheck anchor missing'
src = src.replace(old, new, 1)

# 2. Skip the onboarding and location gates
for key in ("_onboardingCompleted = isCompleted || kIsWeb;",
            "_initialLocationSet = isLocationSet || kIsWeb;"):
    assert key in src, 'gate anchor missing: ' + key
    src = src.replace(key, key[:-1] + " || const bool.fromEnvironment('SHOTS_GUEST');", 1)

# 3. Mount the customer shell before the splash branch
anchor = "  Widget build(BuildContext context) {\n    final authState = context.watch<AuthCubit>().state;"
assert anchor in src, 'build anchor missing'
replacement = """  Widget build(BuildContext context) {
    if (const bool.fromEnvironment('SHOTS_GUEST')) {
      return MainApp(
        currentUser: AppUser(
          id: 'shots-guest',
          name: 'Guest',
          email: 'guest@example.com',
          type: UserType.customer,
        ),
      );
    }

    final authState = context.watch<AuthCubit>().state;"""
src = src.replace(anchor, replacement, 1)

assert src != before
open(path, 'w').write(src)
print('patched', path)
