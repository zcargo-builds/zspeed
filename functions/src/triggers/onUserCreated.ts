import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { sendPushToUser } from "../notifications/send";

const WELCOME_DISCOUNT_EGP = 150;
const WELCOME_VALIDITY_DAYS = 14; // 2 weeks

function generatePromoSuffix(seed: string): string {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const clean = seed.replace(/[^a-zA-Z0-9]/g, "").toUpperCase();
  let suffix = "";
  for (let i = 0; i < 5; i++) {
    const charCode = clean.charCodeAt(i % Math.max(clean.length, 1)) || (i * 31 + 7);
    const rand = Math.floor(Math.random() * chars.length);
    suffix += chars[(charCode + rand) % chars.length];
  }
  return suffix;
}

/**
 * Firestore Trigger: onUserCreated
 *
 * Automatically issues a personal, single-use 150 EGP promo code valid for 2 weeks (14 days)
 * to every newly registered customer and creates an in-app banner notification so the
 * popup appears immediately in the app.
 */
export const onUserCreated = onDocumentCreated(
  "users/{userId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const userId = event.params.userId;
    const userData = snapshot.data();
    if (!userData) return;

    // 1. Only grant welcome promo to customer accounts
    const userType = ((userData.type ?? userData.role ?? "customer") as string)
      .toString()
      .trim()
      .toLowerCase();

    if (userType !== "customer") {
      logger.info(
        `[onUserCreated] Skipping welcome promo for non-customer uid=${userId} (type=${userType})`,
      );
      return;
    }

    // 2. Skip if welcome promo was already assigned
    if (userData.welcomePromoCode) {
      logger.info(
        `[onUserCreated] User ${userId} already has welcomePromoCode=${userData.welcomePromoCode}`,
      );
      return;
    }

    const db = admin.firestore();

    // Optional overrides from sys_settings/app_settings
    let discountValue = WELCOME_DISCOUNT_EGP;
    let validityDays = WELCOME_VALIDITY_DAYS;
    let minOrderAmount = 0;
    try {
      const settingsDoc = await db.collection("sys_settings").doc("app_settings").get();
      if (settingsDoc.exists) {
        const s = settingsDoc.data() || {};
        if (s.welcomePromoEnabled === false) {
          logger.info(`[onUserCreated] welcomePromoEnabled is false in app_settings. Skipping for ${userId}.`);
          return;
        }
        if (typeof s.welcomePromoDiscount === "number" && s.welcomePromoDiscount > 0) {
          discountValue = s.welcomePromoDiscount;
        }
        if (typeof s.welcomePromoValidityDays === "number" && s.welcomePromoValidityDays > 0) {
          validityDays = s.welcomePromoValidityDays;
        }
        if (typeof s.welcomePromoMinOrderAmount === "number" && s.welcomePromoMinOrderAmount >= 0) {
          minOrderAmount = s.welcomePromoMinOrderAmount;
        }
      }
    } catch (err) {
      logger.warn("[onUserCreated] Could not read sys_settings/app_settings, using defaults:", err);
    }

    const nowMs = Date.now();
    const expiresAtDate = new Date(nowMs + validityDays * 24 * 60 * 60 * 1000);
    const expiresAtTimestamp = admin.firestore.Timestamp.fromDate(expiresAtDate);
    const expiresAtIso = expiresAtDate.toISOString();

    const userRef = db.collection("users").doc(userId);
    const notifRef = db.collection("notifications").doc(`welcome_promo_${userId}`);

    let assignedCode: string | null = null;

    try {
      await db.runTransaction(async (tx) => {
        const freshUserSnap = await tx.get(userRef);
        if (!freshUserSnap.exists) return;

        const freshUserData = freshUserSnap.data() || {};
        if (freshUserData.welcomePromoCode) {
          assignedCode = freshUserData.welcomePromoCode as string;
          return;
        }

        // Generate a unique code and verify no collision in promoCodes
        let candidateCode = `WELCOME${discountValue}-${userId.substring(0, 4).toUpperCase()}`;
        let promoRef = db.collection("promoCodes").doc(candidateCode);
        let existingPromo = await tx.get(promoRef);

        if (existingPromo.exists) {
          candidateCode = `WELCOME${discountValue}-${generatePromoSuffix(userId)}`;
          promoRef = db.collection("promoCodes").doc(candidateCode);
          existingPromo = await tx.get(promoRef);
          if (existingPromo.exists) {
            candidateCode = `WELCOME${discountValue}-${generatePromoSuffix(userId + nowMs)}`;
            promoRef = db.collection("promoCodes").doc(candidateCode);
          }
        }

        assignedCode = candidateCode;

        // 1. Create promo code document strictly bound to this user and valid for 2 weeks
        tx.set(promoRef, {
          id: candidateCode,
          code: candidateCode,
          type: "fixed",
          discountType: "fixed",
          discountValue,
          minOrderAmount,
          maxUsageCount: 1,
          usageCount: 0,
          maxUsagePerUser: 1,
          restaurantId: null,
          vendorId: null,
          assignedUserId: userId,
          isWelcomePromo: true,
          isActive: true,
          expiresAt: expiresAtTimestamp,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          createdBy: "system_welcome_promo",
        });

        // 2. Record on user profile
        tx.update(userRef, {
          welcomePromoCode: candidateCode,
          welcomePromoExpiresAt: expiresAtTimestamp,
          welcomePromoCreatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        // 3. Create in-app popup banner notification
        const titleEn = `Welcome Gift! ${discountValue} EGP OFF 🎉`;
        const bodyEn =
          `Welcome to Z Speed! Enjoy ${discountValue} EGP discount on your order with your personal promo code ${candidateCode}. Valid for 2 weeks!`;
        const titleAr = `هدية الترحيب! خصم ${discountValue} ج.م 🎉`;
        const bodyAr =
          `أهلاً بك في زد سبيد! استمتع بخصم ${discountValue} جنيه باستخدام كود الخصم الخاص بك ${candidateCode}. صالح لمدة أسبوعين!`;

        tx.set(notifRef, {
          userId,
          type: "general",
          title: titleEn,
          body: bodyEn,
          titleAr,
          bodyAr,
          imageUrl: "",
          read: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          data: {
            type: "welcome_promo",
            showAsBanner: "true",
            bannerId: `welcome_promo_${userId}`,
            bannerStyle: "rich_card",
            bannerSize: "standard",
            promoCode: candidateCode,
            showPromoCode: "true",
            promoDiscountText: `${discountValue} EGP OFF`,
            promoDiscountTextAr: `خصم ${discountValue} ج.م`,
            showTimer: "true",
            timerEndTime: expiresAtIso,
            expiresAt: expiresAtIso,
            validUntil: expiresAtIso,
            hideWhenExpired: "true",
            timerLabel: "VALID FOR 2 WEEKS — ENDS IN",
            timerLabelAr: "صالح لمدة أسبوعين — ينتهي خلال",
            showCtaButton: "true",
            ctaText: "Copy Code & Order Now",
            ctaTextAr: "انسخ الكود واطلب الآن",
            screen: "promo_code",
          },
        });
      });

      if (assignedCode) {
        logger.info(
          `[onUserCreated] Issued 150 EGP welcome promo ${assignedCode} (valid 14d) to user ${userId}`,
        );

        // Best-effort push notification if user already has FCM tokens
        try {
          await sendPushToUser(
            userId,
            `Welcome Gift! ${discountValue} EGP OFF 🎉`,
            `Use your personal promo code ${assignedCode} for ${discountValue} EGP off! Valid for 2 weeks.`,
            {
              type: "welcome_promo",
              showAsBanner: "true",
              bannerId: `welcome_promo_${userId}`,
              promoCode: assignedCode,
              showPromoCode: "true",
              promoDiscountText: `${discountValue} EGP OFF`,
              promoDiscountTextAr: `خصم ${discountValue} ج.م`,
              showTimer: "true",
              timerEndTime: expiresAtIso,
              expiresAt: expiresAtIso,
              screen: "promo_code",
            },
          );
        } catch (pushErr) {
          logger.warn(`[onUserCreated] Push notification skipped/failed for ${userId}:`, pushErr);
        }
      }
    } catch (error) {
      logger.error(`[onUserCreated] Failed to issue welcome promo for ${userId}:`, error);
    }
  },
);

