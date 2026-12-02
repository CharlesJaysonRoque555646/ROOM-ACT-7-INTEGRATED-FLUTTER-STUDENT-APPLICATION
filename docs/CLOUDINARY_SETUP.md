# Cloudinary image-upload activity

Project folder: `C:\Users\charl\OneDrive\Desktop\Flutter\roque_navigation_app`

## Configuration

| Setting | Value |
| --- | --- |
| Cloud Name | `vcjlwoxo` |
| Upload preset | `student_image_upload` |
| Signing mode | Unsigned |
| Allowed formats | JPG, JPEG, PNG |
| Maximum size in Flutter | 5 MB (5,242,880 bytes) |

The preset was created and verified in Cloudinary. Cloudinary's current upload
presets do not support a per-preset size limit; the application performs that
check before uploading. See the [official preset documentation](https://cloudinary.com/documentation/upload_presets).
Never put an API Secret in the Flutter project or report.

## Run in Chrome

Double-click `START_CLOUDINARY_APP.cmd` in the project folder. Alternatively,
open the folder in VS Code, open a terminal, and run:

```powershell
flutter pub get
flutter run -d chrome
```

1. Log in with your registered app email and password. If you have no app account,
   click Register, enter your email, choose a password of at least 6 characters,
   confirm it, and submit. Registration signs you in automatically.
2. Open Dashboard > Upload Image.
3. Select a JPG or PNG up to 5 MB and capture the selected-image preview.
4. Upload it and capture the successful result with its returned URL.
5. Open Cloudinary > Media Library, locate the same image, and capture it.
6. Open the returned HTTPS URL in a browser tab and confirm the image loads.
7. Copy the URL, go back to Dashboard, then Social > +. Enter a caption,
   paste the URL into Image URL, submit, and capture the post.

Cloudinary retains the uploaded asset. The current Firebase authentication
activity also saves imageUrl, publicId, and createdAt in Firestore under
users/{uid}/uploads/{uploadId}. The upload page does not display a URL history.
Social posts remain in memory for the current app session, as before.

## Verification recorded on 2 December 2026

| Check | Result |
| --- | --- |
| Cloudinary unsigned preset and format restriction | Verified in the console. |
| Static analysis | Passed, no issues. |
| Current application tests | 74 tests passed; suite setup and teardown also passed. |
| Flutter Web release build | Passed. |
| Live browser upload and image preview | Passed. |
| Returned HTTPS image URL | Passed; the uploaded image loads. |
| Uploaded asset in the Cloudinary Media Library | Passed; public ID zxlkj1ecsa11rj6d0u7a is present. |
| Social post with the uploaded image and account email | Passed. |

The automated tests use isolated HTTP responses. They cover multipart request
contents, secure URL parsing, unsupported/empty/oversized files, server and
network errors, timeout cleanup, Dashboard navigation, image preview, canceled
selection, busy controls, retry state, and leaving during an upload. Existing
authentication, calculator, Social, navigation, and Firestore UI tests also pass.

## Documentation

The Google Docs report contains student information, all five required
screenshots, the completed testing table, and the five guide-question answers.
The updated DOCX and PDF copies are saved in this folder. The captured images
are in screenshots/cloudinary. Blackboard submission is manual.

Report: https://docs.google.com/document/d/173YQC5isXORKkC9cqbCsuFK85D5qTAVuRPMUIXMr61U/edit

Repository: https://github.com/CharlesJaysonRoque555646/ROOM-ACT-7-INTEGRATED-FLUTTER-STUDENT-APPLICATION
