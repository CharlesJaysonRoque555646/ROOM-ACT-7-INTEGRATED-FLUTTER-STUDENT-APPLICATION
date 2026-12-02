# Firebase Email/Password Authentication Activity

Project folder: `C:\Users\charl\OneDrive\Desktop\Flutter\roque_navigation_app`

## Run the app

Open this project in VS Code. Run `flutter pub get`, then `flutter run -d chrome`,
or double-click `START_STUDENT_APP.cmd`.

Choose **Register** and enter an email, a password of at least six characters,
and the matching confirmation. Firebase signs the new account in automatically.
The previous hardcoded admin account is removed. Existing anonymous records are
not migrated into newly registered accounts.

## Firebase configuration completed

On 2 December 2026, Email/Password was enabled in project
`roque-student-app-555646` and the updated Firestore rules were published.
The rules require a matching UID and a non-anonymous account. They validate
student fields and upload metadata. The classroom Cloudinary unsigned preset
continues to be used; it does not become a Firebase-protected upload endpoint.

## Live demonstration and screenshots

All 12 live testing scenarios passed on 2 December 2026 in the running Web app
using real Firebase Authentication, Cloud Firestore, and Cloudinary services.
The 25 screenshots in `screenshots/firebase_auth_live/` record the completed
demonstration below. `firebase_auth_live_results.txt` records the observations.

1. Capture Login and Register with passwords hidden.
2. Register Account A. Capture Dashboard and Profile showing its email and UID.
3. Open **Manage Student Records**. Add three fictional students, edit one, and
   delete another after confirming. Capture before and after changes.
4. Open **Upload Image**, select a JPG/PNG up to 5 MB, and upload. Capture the
   success message and URL. In Firebase Console > Firestore Database > Data,
   inspect `users/{accountAUid}/uploads` and capture `imageUrl`, `publicId`,
   and `createdAt`. Do not expose a Cloudinary API Secret.
5. Copy the uploaded URL into a Social post. Test its image, author, like, and
   comment. Test Calculator, and change tabs to confirm state is retained.
6. Log out from Profile. Register Account B. Its student list starts empty.
   Add a fictional student and upload a different image. Capture its records
   and metadata under Account B's UID.
7. Log out, sign back into Account A, and capture its original saved records.
8. Test duplicate-email registration, mismatched passwords, and wrong login
   credentials. Record the actual live results in the documentation table.

Deleting Firestore metadata does not remove its Cloudinary image.

## Verified automated checks

77 application tests pass, including rejection of anonymous sessions, saved
registered sessions, account changes clearing pushed screens and Social state,
UID-scoped CRUD, duplicate login prevention, auth errors, and upload metadata.
Tests also verify that anonymous/signed-out uploads never start, account changes
cannot attach an upload to another user, and metadata failures show a warning.
Static analysis and the Web release build pass. The 21 screenshots in
`screenshots/firebase_auth_automated/` document the passing automated UI flows
using isolated service doubles; they do not establish live cloud success. See the three
`firebase_auth_*_results.txt` files in this folder for the results.

## Submission

The local reports are `ROQUE_Firebase_Authentication_Activity.docx` and
`ROQUE_Firebase_Authentication_Activity.pdf` in this folder.
The editable Google Docs version is:
https://docs.google.com/document/d/1S3Jf4_Xndwd7nNkftq3o2YBGjm-N-TOWdIQbFfHzhIE/edit

The Google Docs report and local exports include all 25 live screenshots,
the completed testing table, and the guide-question answers.
Submit the PDF and the repository link to Blackboard:

https://github.com/CharlesJaysonRoque555646/ROOM-ACT-7-INTEGRATED-FLUTTER-STUDENT-APPLICATION

Blackboard submission is manual.
