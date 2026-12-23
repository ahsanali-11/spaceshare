# SpaceShare demo notes

## What happens offline

Drift stores a snapshot of active listings for local browsing and search. The Save button beside Request dates uses Firestore's Android offline write queue. Each renter has a separate document per listing at `users/{uid}/savedSpaces/{spaceId}`. The last write accepted for that document determines its saved flag. Tapping Unsave writes false so the app can also track pending removals. Only active listings appear in Saved spaces.

Riverpod listens for changes to saved listing IDs. The button label can change immediately without waiting for an internet connection. Firestore syncs changes silently when the connection returns. A rejected write may roll back. There is no separate SQLite sync queue for saved spaces.

Bookings need a network connection. The transaction checks current availability and price before creating a request. Approval checks availability again and reserves dates. Cancelling an approved stay verifies the lock IDs before releasing the dates and updating the status together.

## Before the demo

Check the deployed Firestore rules. A rule on a user document alone does not grant access to its savedSpaces subcollection. If needed, merge this block inside the existing database documents match. Keep existing rules for other collections and check for overlapping broad grants.

```firestore
match /users/{uid}/savedSpaces/{spaceId} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow create, update: if request.auth != null
    && request.auth.uid == uid
    && request.resource.data.keys().hasOnly(['saved'])
    && request.resource.data.saved is bool;
}
```

## Android checks

1. Sign in as a renter online and load Explore. Save one listing and verify the flag in Firestore.
2. Turn on airplane mode. Search cached listings, save another space and remove the first. Open Saved spaces from Profile. Check that Save changes to Unsave, the offline banner remains visible on Explore and booking submission is disabled.
3. Reopen the app offline while still signed in. Check the cached renter profile and saved spaces. Reconnect and verify both flags in Firestore.
4. Sign in as another renter. Verify saved spaces are separate. Check that the second account cannot access the first account's documents in the rules simulator.
5. Request the same dates twice. Verify the owner's pending badge. Approve one request and check that approving the second fails. Cancel the approved stay and verify that the second can now be approved.

The badge is visible while the app is open. It does not deliver background alerts.
