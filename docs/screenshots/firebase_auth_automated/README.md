# Automated UI screenshots

These 21 PNGs render the application's real Flutter widgets during passing
automated tests. Firebase Authentication and Firestore use isolated test doubles;
Cloudinary upload responses are simulated. They are not evidence of live cloud
service operations. Network image fallbacks are expected in the test engine.

| File | Check shown |
| --- | --- |
| 01_login.png | Login interface |
| 02_invalid_login.png | Incorrect credentials rejected |
| 03_register.png | Registration interface |
| 04_password_mismatch.png | Confirmation validation |
| 05_dashboard_account_a.png | Signed-in email on Dashboard |
| 06_profile_account_a.png | Account email, test UID, and Logout |
| 07_calculator.png | Arithmetic result |
| 08_social_interactions.png | Post author, like, and comment |
| 09_logout.png | Return to Login |
| 10_existing_email.png | Duplicate-email registration error |
| 11_account_a_three_students.png | Three fictional records |
| 12_account_a_updated_student.png | Updated course |
| 13_confirm_delete.png | Deletion confirmation |
| 14_account_a_after_delete.png | Record removed |
| 15_account_b_empty.png | Separate collection starts empty |
| 16_account_b_own_student.png | Account B's own record |
| 17_account_a_records_retained.png | Account A's retained records |
| 18_select_image_account_a.png | Selected image preview |
| 19_upload_result_account_a.png | Simulated upload result for Account A |
| 20_select_image_account_b.png | Account B image selection |
| 21_upload_result_account_b.png | Simulated upload result for Account B |

All three screenshot workflows pass. The complete application suite passes
77 tests (79 including setup and teardown). See
`../../firebase_auth_test_results.txt` and
`../../firebase_auth_evidence_results.txt`.

Live browser captures must separately verify Firebase registration/sign-in,
Firestore writes and account separation, successful Cloudinary uploads,
Firestore upload metadata, and the uploaded image displayed in Social.
