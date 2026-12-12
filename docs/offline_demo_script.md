# Offline journaling — repeatable demo script

Must-Solve Challenge evidence: entries created offline appear instantly and
sync after reconnecting, with no duplicates.

**Setup:** release or debug build on a real device, signed in, Firebase
console open on a laptop at Firestore → `users/{uid}/entries`.

| # | Step | Expected result |
|---|------|-----------------|
| 1 | Turn on airplane mode. | — |
| 2 | Journal → New entry, type "Offline test 1", tag *exams*, Save. | Snackbar "Entry saved"; entry is at the top of the list with a cloud-upload icon. |
| 3 | Home → check-in, pick mood 3, Save. | Snackbar "Check-in saved"; works without a network. |
| 4 | Edit "Offline test 1" → change text to "Offline test 1 (edited)", Save. | List shows the edited text; still one entry. |
| 5 | Force-close the app and reopen it (still offline). | Entry and check-in are still there (local cache). |
| 6 | Firebase console. | Nothing new yet. |
| 7 | Turn airplane mode off, wait ~5 s. | Cloud icon disappears. |
| 8 | Firebase console. | Exactly **one** new entry doc with the edited text, and one check-in doc whose id is today's date. |
| 9 | Search the list for "exams". | The offline entry is found. |

**Failure case to show:** adding a photo while offline shows "Could not
upload the photo. Check your connection and try again." and the entry still
saves without the photo.

Record the result (pass/fail, date, device) in the test evidence table.
