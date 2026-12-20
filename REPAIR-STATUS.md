# Destiny Helper v62 — fast deletes + admin menu pages

## Changed
- Admin menu now has separate pages: Admin Dashboard & Students, Classroom CBT, Leaderboards (weekly + classroom), Deleted Students, Storage & App Updates. The dashboard no longer renders everything at once.
- All deletes (student, assigned CBT, both leaderboard types) update the screen instantly and sync to Firebase in the background. A failure shows the real error and the item is put back.
- Removed the slow server look-ups before deleting; everything is deleted from what the admin already has.
- Moving a leaderboard to Deleted/Restore no longer re-uploads the whole leaderboard.
- Saving to the phone is debounced; the question bank loads with one rebuild instead of one per question; push change-detection is much cheaper.
- Private chat code was not touched.

## If a delete still shows an error
The error message now names the cause. "permission-denied" means the Firestore rules must allow the collections: students, deletedStudents, classroomExams, classroomSubmissions, classroomAnswerKeys, lbArchive, notifs.

Not tested against your live Firebase project.
