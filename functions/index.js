const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const {
  getFirestore,
  FieldValue,
} = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

const COLLECTIONS = {
  officials: "official_accounts",
  measurements: "dam_measurements",
  auditLogs: "audit_logs",
};

const ROLES = {
  STATE_ADMIN: "state_administrator",
  PERSONAL_ADMIN: "personal_administrator",
  APPROVING_OFFICER: "approving_officer",
};

async function getOfficialAccount(uid) {
  const accountRef = db.collection(COLLECTIONS.officials).doc(uid);
  const accountSnapshot = await accountRef.get();

  if (!accountSnapshot.exists) {
    throw new HttpsError(
      "permission-denied",
      "Official account not found."
    );
  }

  const account = accountSnapshot.data();

  if (account.status !== "active") {
    throw new HttpsError(
      "permission-denied",
      "Your official account is not active."
    );
  }

  return account;
}

function requireAuthentication(request) {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  return request.auth.uid;
}

function hasRole(account, role) {
  return Array.isArray(account.roles) &&
    account.roles.includes(role);
}

// The Personal Administrator owns dam measurements. An account that also
// holds the State Administrator role is not treated as one, matching the
// Firestore rules.
function isPersonalAdmin(account) {
  const scopes = Array.isArray(account.scopeIds) ? account.scopeIds : [];

  return hasRole(account, ROLES.PERSONAL_ADMIN) &&
    !hasRole(account, ROLES.STATE_ADMIN) &&
    scopes.includes("*");
}

function checkScope(account, scopeId) {
  if (!scopeId || typeof scopeId !== "string") {
    throw new HttpsError(
      "failed-precondition",
      "Measurement jurisdiction is missing."
    );
  }

  if (isPersonalAdmin(account)) {
    return;
  }

  const scopes = Array.isArray(account.scopeIds)
    ? account.scopeIds
    : [];

  // Only the Personal Administrator may act state-wide on measurements.
  if (scopes.includes("*")) {
    throw new HttpsError(
      "permission-denied",
      "Global scope is not permitted for this account."
    );
  }

  if (!scopes.includes(scopeId)) {
    throw new HttpsError(
      "permission-denied",
      "You cannot manage records outside your assigned jurisdiction."
    );
  }
}

async function writeAuditLog({
  measurementId,
  action,
  performedBy,
  scopeId,
  reason = null,
}) {
  await db.collection(COLLECTIONS.auditLogs).add({
    entityType: "dam_measurement",
    entityId: measurementId,
    action,
    performedBy,
    scopeId,
    reason,
    createdAt: FieldValue.serverTimestamp(),
  });
}

// Verify a submitted measurement.
// Only the active Personal Administrator or an approving officer can do this,
// and never for a measurement they recorded themselves.
exports.verifyDamMeasurement = onCall(async (request) => {
  const uid = requireAuthentication(request);
  const { measurementId } = request.data || {};

  if (!measurementId || typeof measurementId !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "A valid measurement ID is required."
    );
  }

  const account = await getOfficialAccount(uid);

  // The State Administrator has no access to dam measurements.
  const allowed =
    !hasRole(account, ROLES.STATE_ADMIN) &&
    (isPersonalAdmin(account) ||
      hasRole(account, ROLES.APPROVING_OFFICER));

  if (!allowed) {
    throw new HttpsError(
      "permission-denied",
      "You are not authorized to verify measurements."
    );
  }

  const measurementRef = db
    .collection(COLLECTIONS.measurements)
    .doc(measurementId);

  let scopeId;

  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(measurementRef);

    if (!snapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Measurement not found."
      );
    }

    const measurement = snapshot.data();

    scopeId = measurement.scopeId;

    checkScope(account, scopeId);

    if (measurement.publicationStatus !== "draft") {
      throw new HttpsError(
        "failed-precondition",
        "Only draft measurements can be verified."
      );
    }

    if (measurement.verificationStatus === "verified") {
      throw new HttpsError(
        "already-exists",
        "This measurement is already verified."
      );
    }

    if (measurement.recordedBy === uid) {
      throw new HttpsError(
        "permission-denied",
        "A measurement must be verified by someone other than the " +
          "official who recorded it."
      );
    }

    transaction.update(measurementRef, {
      verificationStatus: "verified",
      verifiedBy: uid,
      verifiedAt: FieldValue.serverTimestamp(),
      publicationStatus: "pending_publication",
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  await writeAuditLog({
    measurementId,
    action: "measurement_verified",
    performedBy: uid,
    scopeId,
  });

  return {
    success: true,
    message: "Measurement verified successfully.",
  };
});

// Reject a submitted measurement with a mandatory reason.
exports.rejectDamMeasurement = onCall(async (request) => {
  const uid = requireAuthentication(request);

  const { measurementId, reason } = request.data || {};

  if (
    !measurementId ||
    typeof measurementId !== "string" ||
    !reason ||
    typeof reason !== "string" ||
    reason.trim().length < 5
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Measurement ID and a rejection reason are required."
    );
  }

  const account = await getOfficialAccount(uid);

  // The State Administrator has no access to dam measurements.
  const allowed =
    !hasRole(account, ROLES.STATE_ADMIN) &&
    (isPersonalAdmin(account) ||
      hasRole(account, ROLES.APPROVING_OFFICER));

  if (!allowed) {
    throw new HttpsError(
      "permission-denied",
      "You are not authorized to reject measurements."
    );
  }

  const measurementRef = db
    .collection(COLLECTIONS.measurements)
    .doc(measurementId);

  let scopeId;

  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(measurementRef);

    if (!snapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Measurement not found."
      );
    }

    const measurement = snapshot.data();

    scopeId = measurement.scopeId;

    checkScope(account, scopeId);

    if (measurement.publicationStatus !== "draft") {
      throw new HttpsError(
        "failed-precondition",
        "Only draft measurements can be rejected."
      );
    }

    transaction.update(measurementRef, {
      verificationStatus: "rejected",
      rejectionReason: reason.trim(),
      rejectedBy: uid,
      rejectedAt: FieldValue.serverTimestamp(),
      publicationStatus: "rejected",
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  await writeAuditLog({
    measurementId,
    action: "measurement_rejected",
    performedBy: uid,
    scopeId,
    reason: reason.trim(),
  });

  return {
    success: true,
    message: "Measurement rejected.",
  };
});

// Publish only measurements that have already been verified.
// Publication is restricted to the Personal Administrator.
exports.publishDamMeasurement = onCall(async (request) => {
  const uid = requireAuthentication(request);
  const { measurementId } = request.data || {};

  if (!measurementId || typeof measurementId !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "A valid measurement ID is required."
    );
  }

  const account = await getOfficialAccount(uid);

  if (!isPersonalAdmin(account)) {
    throw new HttpsError(
      "permission-denied",
      "Only the Personal Administrator can publish measurements."
    );
  }

  const measurementRef = db
    .collection(COLLECTIONS.measurements)
    .doc(measurementId);

  let scopeId;

  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(measurementRef);

    if (!snapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Measurement not found."
      );
    }

    const measurement = snapshot.data();

    scopeId = measurement.scopeId;

    checkScope(account, scopeId);

    if (measurement.verificationStatus !== "verified") {
      throw new HttpsError(
        "failed-precondition",
        "Only verified measurements can be published."
      );
    }

    if (measurement.publicationStatus !== "pending_publication") {
      throw new HttpsError(
        "failed-precondition",
        "This measurement is not awaiting publication."
      );
    }

    transaction.update(measurementRef, {
      publicationStatus: "published",
      publishedBy: uid,
      publishedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  await writeAuditLog({
    measurementId,
    action: "measurement_published",
    performedBy: uid,
    scopeId,
  });

  return {
    success: true,
    message: "Measurement published successfully.",
  };
});