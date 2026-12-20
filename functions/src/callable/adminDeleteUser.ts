import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";

export const adminDeleteUser = onCall(async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "User must be logged in.");
  }

  const callerUid = request.auth.uid;
  const db = admin.firestore();

  // Support both single userId/uid or userIds array
  const rawUserIds = request.data?.userIds;
  let targetUids: string[] = [];
  if (Array.isArray(rawUserIds)) {
    targetUids = rawUserIds
      .filter((id) => typeof id === "string" && id.trim().length > 0)
      .map((id) => id.trim());
  } else {
    const single = request.data?.userId || request.data?.uid;
    if (typeof single === "string" && single.trim().length > 0) {
      targetUids = [single.trim()];
    }
  }

  if (targetUids.length === 0) {
    throw new HttpsError("invalid-argument", "At least one target userId is required");
  }

  // 1. Verify caller has admin/superAdmin permissions
  let isAuthorized = false;
  let isSuperAdmin = false;
  const claimRole = request.auth.token?.role;
  if (claimRole === "superAdmin" || claimRole === "super_admin") {
    isAuthorized = true;
    isSuperAdmin = true;
  } else if (claimRole === "admin") {
    isAuthorized = true;
  }

  if (!isAuthorized) {
    const callerDoc = await db.collection("users").doc(callerUid).get();
    if (callerDoc.exists) {
      const cType = callerDoc.data()?.type;
      if (cType === "superAdmin" || cType === "super_admin") {
        isAuthorized = true;
        isSuperAdmin = true;
      } else if (cType === "admin") {
        isAuthorized = true;
      }
    }
  }

  if (!isAuthorized) {
    throw new HttpsError("permission-denied", "Only admins can delete users.");
  }

  // Process deletions for each target UID
  await Promise.allSettled(
    targetUids.map(async (targetUid) => {
      // Admins cannot delete SuperAdmins or other Admins
      if (!isSuperAdmin) {
        const targetDoc = await db.collection("users").doc(targetUid).get();
        if (targetDoc.exists) {
          const targetType = targetDoc.data()?.type;
          if (
            targetType === "admin" ||
            targetType === "superAdmin" ||
            targetType === "super_admin"
          ) {
            console.warn(`[adminDeleteUser] Admin ${callerUid} attempted to delete admin ${targetUid}`);
            return;
          }
        }
      }

      // 1. Delete Firebase Auth user account
      try {
        await admin.auth().deleteUser(targetUid);
        console.log(`[adminDeleteUser] Deleted Firebase Auth account for uid: ${targetUid}`);
      } catch (err: any) {
        if (err?.code !== "auth/user-not-found") {
          console.warn(`[adminDeleteUser] Auth deleteUser warning for ${targetUid}:`, err);
        }
      }

      // 2. Delete Firestore user document
      try {
        await db.collection("users").doc(targetUid).delete();
      } catch (err) {
        console.warn(`[adminDeleteUser] Firestore delete warning for ${targetUid}:`, err);
      }

      // 3. Delete vendor profile if exists
      try {
        const vendorDoc = await db.collection("vendors").doc(targetUid).get();
        if (vendorDoc.exists) {
          await db.collection("vendors").doc(targetUid).delete();
        }
      } catch (_) {}

      // 4. Delete driver profile if exists
      try {
        const driverRef = db.collection("driverProfiles").doc(targetUid);
        const driverDoc = await driverRef.get();
        if (driverDoc.exists) {
          const reqSnap = await driverRef.collection("deliveryRequests").get();
          const batch = db.batch();
          reqSnap.forEach((d) => batch.delete(d.ref));
          batch.delete(driverRef);
          await batch.commit();
        }
      } catch (err) {
        console.warn(`[adminDeleteUser] Driver profile delete warning for ${targetUid}:`, err);
      }
    })
  );

  return { success: true, count: targetUids.length };
});
