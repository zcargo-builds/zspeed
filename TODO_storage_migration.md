# TODO: Firebase Storage Folder Migration (restaurants -> vendors)

This document outlines the steps required to migrate existing files from the legacy `restaurants/` folder path to the new `vendors/` path in Firebase Storage.

## Phase 1: Migrate Files on Firebase Storage
Write and execute a Node.js script using the Firebase Admin SDK to copy all existing objects from the `restaurants/` folder prefix to the `vendors/` folder prefix.

Example script skeleton (`functions/scripts/migrate_storage_folders.js`):
```javascript
const admin = require("firebase-admin");
admin.initializeApp();

const bucket = admin.storage().bucket();

async function migrateStorage() {
  console.log("Fetching files from 'restaurants/'...");
  const [files] = await bucket.getFiles({ prefix: "restaurants/" });

  console.log(`Found ${files.length} files to migrate.`);
  for (const file of files) {
    const oldPath = file.name;
    const newPath = oldPath.replace(/^restaurants\//, "vendors/");
    console.log(`Copying: ${oldPath} -> ${newPath}`);
    
    // Copy file to new path
    await file.copy(newPath);
    
    // Optional: Delete old file after successful copy
    // await file.delete();
  }
  console.log("Storage migration completed!");
}

migrateStorage().catch(console.error);
```

## Phase 2: Update Saved URLs in Firestore
Since Firebase Storage download URLs contain the file path (URL-encoded), moving the files will change their public URLs. We must update the references inside Firestore documents:

1. **Vendors Collection**:
   - Query all documents in `vendors` collection.
   - Replace any occurrence of `restaurants%2F` or `/restaurants/` in `logoUrl` and `coverImageUrl` fields with `vendors%2F` or `/vendors/`.
   - Update documents.

2. **Items Collection Group**:
   - Query all documents under `items` collection group.
   - Update `imageUrl` fields containing `restaurants%2F` or `/restaurants/` to use `vendors%2F` or `/vendors/`.

3. **Applications Collection**:
   - Query all documents in `applications` collection.
   - Update document paths or image lists within `formData` to reflect the new `vendors/` paths.

## Phase 3: Client App Switchover
Once all files are copied and Firestore URLs are updated:
1. Update `upload_constants.dart` folder paths:
   ```dart
   static String folderRestaurants = 'vendors';
   ```
2. Update the folder paths inside:
   - `restaurant_profile_cubit.dart` (`'vendors/$ownerId/logo'` and `'vendors/$ownerId/cover'`)
   - `restaurant_application_cubit.dart` (`'vendors/$userId/documents'` and `'vendors/$userId/branding'`)
   - `application_profile_page.dart` (`'vendors/${widget.application.userId}/documents'`)
3. Clean up legacy `/restaurants/` match rule from `storage.rules`.
