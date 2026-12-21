// Firestore security rules tests for the admin interface: official account
// management, tanker services, complaints, submissions and notifications.
//
// Run with `npm test` from this folder (Firestore emulator, demo project).

const { test, before, after, beforeEach } = require("node:test");
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  collection,
  getDocs,
  query,
  where,
  serverTimestamp,
  Timestamp,
  writeBatch,
} = require("firebase/firestore");

let env;

const STATE_ADMIN = "state-admin";
const PERSONAL_ADMIN = "personal-admin";
const PUNE_DISTRICT = "pune-district";
const NASHIK_DISTRICT = "nashik-district";
const PUNE_ENTRY = "pune-entry";
const CITIZEN = "citizen-1";
const OTHER_CITIZEN = "citizen-2";
const APPLICANT = "operator-applicant";

const officials = {
  [STATE_ADMIN]: { roles: ["state_administrator"], scopeIds: ["*"] },
  [PERSONAL_ADMIN]: { roles: ["personal_administrator"], scopeIds: ["*"] },
  [PUNE_DISTRICT]: { roles: ["district_administrator"], scopeIds: ["Pune"] },
  [NASHIK_DISTRICT]: {
    roles: ["district_administrator"],
    scopeIds: ["Nashik"],
  },
  [PUNE_ENTRY]: { roles: ["data_entry_officer"], scopeIds: ["Pune"] },
};

function db(uid) {
  return uid
    ? env.authenticatedContext(uid).firestore()
    : env.unauthenticatedContext().firestore();
}

// Writes `changes` to the document and its audit entry in one batch.
function audited(uid, collectionName, id, entityType, action, changes, opts = {}) {
  const s = db(uid);
  const batch = writeBatch(s);
  const auditRef = doc(collection(s, "audit_logs"));
  const target = doc(s, collectionName, id);
  const data = {
    ...changes,
    updatedBy: uid,
    updatedAt: serverTimestamp(),
    lastAuditId: auditRef.id,
  };
  if (opts.create) {
    batch.set(target, data);
  } else {
    batch.update(target, data);
  }
  batch.set(auditRef, {
    entityType,
    entityId: id,
    action,
    performedBy: uid,
    scopeId: opts.scopeId ?? null,
    reason: opts.reason ?? null,
    createdAt: serverTimestamp(),
  });
  return batch.commit();
}

function operator(overrides = {}) {
  return {
    name: "Pune Water Tankers",
    operatorType: "private",
    organisation: null,
    contactPhone: "+919876543210",
    scopeId: "Pune",
    serviceAreas: ["Haveli"],
    verificationStatus: "pending",
    verifiedBy: null,
    verifiedAt: null,
    statusReason: null,
    createdBy: PUNE_DISTRICT,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

function tanker(overrides = {}) {
  return {
    registrationNumber: "MH12AB1234",
    capacityLitres: 10000,
    operatorId: "op-verified",
    operatorName: "Verified Tankers",
    operatorType: "private",
    scopeId: "Pune",
    status: "active",
    createdBy: PUNE_DISTRICT,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

function waterRequest(uid, overrides = {}) {
  return {
    requesterUid: uid,
    requesterName: "Test Citizen",
    contactPhone: "+919812345678",
    scopeId: "Pune",
    areaType: "rural",
    locationText: "Haveli, Wagholi village",
    quantityLitres: 5000,
    purpose: "drinking",
    notes: null,
    status: "submitted",
    createdAt: serverTimestamp(),
    updatedBy: uid,
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

function complaint(uid, overrides = {}) {
  return {
    referenceNumber: "JSC-ABC12345",
    userId: uid,
    complainantName: "Test Citizen",
    contactPhone: null,
    scopeId: "Pune",
    locationText: "Ward 5, Kothrud",
    category: "no_supply",
    description: "No water supply for three days in our lane.",
    status: "submitted",
    createdAt: serverTimestamp(),
    updatedBy: uid,
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

const seeded = (data) => ({
  ...data,
  createdAt: Timestamp.now(),
  updatedAt: Timestamp.now(),
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-jalsanchar",
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, "..", "firestore.rules"),
        "utf8"
      ),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const admin = context.firestore();

    for (const [uid, data] of Object.entries(officials)) {
      await setDoc(doc(admin, "official_accounts", uid), {
        displayName: uid,
        status: "active",
        ...data,
      });
    }

    await setDoc(doc(admin, "official_applications", "applicant-1"), {
      uid: "applicant-1",
      displayName: "New Officer",
      status: "pending",
      requestedRole: "data_entry_officer",
      submittedAt: Timestamp.now(),
    });

    await setDoc(
      doc(admin, "tanker_operators", "op-verified"),
      seeded(
        operator({
          name: "Verified Tankers",
          verificationStatus: "verified",
          verifiedBy: PUNE_DISTRICT,
          verifiedAt: Timestamp.now(),
        })
      )
    );
    await setDoc(
      doc(admin, "tanker_operators", "op-pending"),
      seeded(operator({ name: "Pending Tankers" }))
    );
    await setDoc(
      doc(admin, "tanker_operators", "op-nashik"),
      seeded(
        operator({
          name: "Nashik Tankers",
          scopeId: "Nashik",
          verificationStatus: "verified",
        })
      )
    );

    await setDoc(doc(admin, "tankers", "MH12AB1234"), seeded(tanker()));
    await setDoc(
      doc(admin, "tankers", "MH15CD5678"),
      seeded(
        tanker({
          registrationNumber: "MH15CD5678",
          operatorId: "op-nashik",
          scopeId: "Nashik",
        })
      )
    );

    await setDoc(
      doc(admin, "water_requests", "r-1"),
      seeded(waterRequest(CITIZEN))
    );
    await setDoc(
      doc(admin, "water_requests", "r-assigned"),
      seeded(
        waterRequest(CITIZEN, {
          status: "assigned",
          assignedOperatorId: "op-verified",
          assignedOperatorName: "Verified Tankers",
          assignedTankerId: "MH12AB1234",
        })
      )
    );

    await setDoc(doc(admin, "complaints", "c-1"), seeded(complaint(CITIZEN)));

    await setDoc(doc(admin, "video_submissions", "v-1"), {
      submittedBy: CITIZEN,
      submitterName: "Test Citizen",
      videoUrl: "https://example.org/video",
      scopeId: "Pune",
      taluka: "Haveli",
      village: "Wagholi",
      colony: null,
      remarks: null,
      reviewStatus: "pending",
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
      updatedBy: CITIZEN,
    });

    await setDoc(doc(admin, "feedback", "f-1"), {
      userId: CITIZEN,
      rating: 4,
      reason: "Useful schedules",
      reviewStatus: "new",
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
      updatedBy: CITIZEN,
    });
  });
});

// ------------------------------------------------------------------
// Official accounts
// ------------------------------------------------------------------

test("State Administrator can suspend an official with an audit entry", async () => {
  await assertSucceeds(
    audited(STATE_ADMIN, "official_accounts", PUNE_ENTRY, "official_accounts", "account_suspended", {
      status: "suspended",
      statusReason: "Transferred out of district",
    })
  );
});

test("State Administrator can reassign an official's district", async () => {
  await assertSucceeds(
    audited(STATE_ADMIN, "official_accounts", PUNE_ENTRY, "official_accounts", "account_reassigned", {
      roles: ["approving_officer"],
      scopeIds: ["Satara"],
    })
  );
});

test("Account changes without an audit entry are refused", async () => {
  await assertFails(
    updateDoc(doc(db(STATE_ADMIN), "official_accounts", PUNE_ENTRY), {
      status: "suspended",
      updatedBy: STATE_ADMIN,
      updatedAt: serverTimestamp(),
    })
  );
});

test("Accounts cannot be given global scope or an unknown district", async () => {
  for (const scopeIds of [["*"], ["Atlantis"]]) {
    await assertFails(
      audited(STATE_ADMIN, "official_accounts", PUNE_ENTRY, "official_accounts", "account_reassigned", {
        scopeIds,
      })
    );
  }
});

test("The administrator accounts cannot be changed from the app", async () => {
  await assertFails(
    audited(STATE_ADMIN, "official_accounts", PERSONAL_ADMIN, "official_accounts", "account_suspended", {
      status: "suspended",
    })
  );
});

test("A district administrator cannot change official accounts", async () => {
  await assertFails(
    audited(PUNE_DISTRICT, "official_accounts", PUNE_ENTRY, "official_accounts", "account_suspended", {
      status: "suspended",
    })
  );
});

test("Approving an application writes the account and an audit entry", async () => {
  const s = db(STATE_ADMIN);
  const batch = writeBatch(s);
  const auditRef = doc(collection(s, "audit_logs"));
  batch.set(doc(s, "official_accounts", "applicant-1"), {
    displayName: "New Officer",
    designation: null,
    status: "active",
    roles: ["data_entry_officer"],
    scopeIds: ["Pune"],
    createdAt: serverTimestamp(),
    createdBy: STATE_ADMIN,
    applicationId: "applicant-1",
  });
  batch.update(doc(s, "official_applications", "applicant-1"), {
    status: "approved",
    assignedRole: "data_entry_officer",
    assignedScopeIds: ["Pune"],
    reviewedAt: serverTimestamp(),
    reviewedBy: STATE_ADMIN,
    reviewRemarks: "",
    updatedBy: STATE_ADMIN,
    updatedAt: serverTimestamp(),
    lastAuditId: auditRef.id,
  });
  batch.set(auditRef, {
    entityType: "official_applications",
    entityId: "applicant-1",
    action: "application_approved",
    performedBy: STATE_ADMIN,
    scopeId: "Pune",
    reason: null,
    createdAt: serverTimestamp(),
  });
  await assertSucceeds(batch.commit());
});

test("An audit entry cannot be written without the change it records", async () => {
  await assertFails(
    setDoc(doc(db(STATE_ADMIN), "audit_logs", "fake"), {
      entityType: "official_accounts",
      entityId: PUNE_ENTRY,
      action: "account_suspended",
      performedBy: STATE_ADMIN,
      createdAt: serverTimestamp(),
    })
  );
});

test("Only the two administrators can read audit logs", async () => {
  await assertSucceeds(getDocs(collection(db(STATE_ADMIN), "audit_logs")));
  await assertFails(getDocs(collection(db(PUNE_DISTRICT), "audit_logs")));
  await assertFails(getDocs(collection(db(CITIZEN), "audit_logs")));
});

// ------------------------------------------------------------------
// Tanker operators
// ------------------------------------------------------------------

test("State Administrator can add an authorised government operator", async () => {
  await assertSucceeds(
    audited(
      STATE_ADMIN,
      "tanker_operators",
      "op-gov",
      "tanker_operators",
      "operator_added",
      operator({
        name: "Zilla Parishad Pune",
        operatorType: "government",
        verificationStatus: "verified",
        verifiedBy: STATE_ADMIN,
        verifiedAt: serverTimestamp(),
        createdBy: STATE_ADMIN,
      }),
      { create: true }
    )
  );
});

test("A district administrator adds a private operator as pending only", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "tanker_operators", "op-new", "tanker_operators", "operator_added", operator(), {
      create: true,
    })
  );
  await assertFails(
    audited(
      PUNE_DISTRICT,
      "tanker_operators",
      "op-new2",
      "tanker_operators",
      "operator_added",
      operator({
        verificationStatus: "verified",
        verifiedBy: PUNE_DISTRICT,
        verifiedAt: serverTimestamp(),
      }),
      { create: true }
    )
  );
});

test("A district administrator cannot add operators in another district", async () => {
  await assertFails(
    audited(
      NASHIK_DISTRICT,
      "tanker_operators",
      "op-new",
      "tanker_operators",
      "operator_added",
      operator({ createdBy: NASHIK_DISTRICT }),
      { create: true }
    )
  );
});

test("The Personal Administrator and data entry officers cannot manage tankers", async () => {
  for (const uid of [PERSONAL_ADMIN, PUNE_ENTRY]) {
    await assertFails(
      audited(uid, "tanker_operators", "op-new", "tanker_operators", "operator_added", operator({ createdBy: uid }), {
        create: true,
      })
    );
  }
});

test("A private operator can apply for themselves, pending verification", async () => {
  const s = db(APPLICANT);
  await assertSucceeds(
    setDoc(
      doc(s, "tanker_operators", APPLICANT),
      operator({ applicantUid: APPLICANT, createdBy: APPLICANT })
    )
  );
  await assertFails(
    setDoc(
      doc(db(OTHER_CITIZEN), "tanker_operators", OTHER_CITIZEN),
      operator({
        applicantUid: OTHER_CITIZEN,
        createdBy: OTHER_CITIZEN,
        verificationStatus: "verified",
      })
    )
  );
});

test("A district administrator verifies a pending operator with an audit entry", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "tanker_operators", "op-pending", "tanker_operators", "operator_verified", {
      verificationStatus: "verified",
      verifiedBy: PUNE_DISTRICT,
      verifiedAt: serverTimestamp(),
    })
  );
});

test("Rejecting or suspending an operator needs a reason", async () => {
  await assertFails(
    audited(PUNE_DISTRICT, "tanker_operators", "op-pending", "tanker_operators", "operator_rejected", {
      verificationStatus: "rejected",
    })
  );
  await assertSucceeds(
    audited(PUNE_DISTRICT, "tanker_operators", "op-pending", "tanker_operators", "operator_rejected", {
      verificationStatus: "rejected",
      statusReason: "Licence documents missing",
    })
  );
});

test("Citizens see verified operators only", async () => {
  const s = db(CITIZEN);
  await assertSucceeds(
    getDocs(
      query(
        collection(s, "tanker_operators"),
        where("verificationStatus", "==", "verified")
      )
    )
  );
  await assertFails(getDoc(doc(s, "tanker_operators", "op-pending")));
  await assertFails(getDocs(collection(s, "tanker_operators")));
});

// ------------------------------------------------------------------
// Tankers
// ------------------------------------------------------------------

test("A tanker can be registered to a verified operator", async () => {
  await assertSucceeds(
    audited(
      PUNE_DISTRICT,
      "tankers",
      "MH12XY9999",
      "tankers",
      "tanker_registered",
      tanker({ registrationNumber: "MH12XY9999" }),
      { create: true }
    )
  );
});

test("An active tanker cannot belong to an unverified operator", async () => {
  await assertFails(
    audited(
      PUNE_DISTRICT,
      "tankers",
      "MH12XY9999",
      "tankers",
      "tanker_registered",
      tanker({ registrationNumber: "MH12XY9999", operatorId: "op-pending" }),
      { create: true }
    )
  );
});

test("A tanker registration number must be valid and match its ID", async () => {
  await assertFails(
    audited(
      PUNE_DISTRICT,
      "tankers",
      "BAD",
      "tankers",
      "tanker_registered",
      tanker({ registrationNumber: "BAD" }),
      { create: true }
    )
  );
});

test("Citizens cannot read tanker vehicle records", async () => {
  await assertFails(getDoc(doc(db(CITIZEN), "tankers", "MH12AB1234")));
});

// ------------------------------------------------------------------
// Water requests
// ------------------------------------------------------------------

test("A citizen can request tanker water and read only their own requests", async () => {
  await assertSucceeds(
    setDoc(doc(db(CITIZEN), "water_requests", "r-new"), waterRequest(CITIZEN))
  );
  await assertFails(getDoc(doc(db(OTHER_CITIZEN), "water_requests", "r-1")));
  await assertSucceeds(
    getDocs(
      query(
        collection(db(CITIZEN), "water_requests"),
        where("requesterUid", "==", CITIZEN)
      )
    )
  );
});

test("A citizen cannot submit a request that is already assigned", async () => {
  await assertFails(
    setDoc(
      doc(db(CITIZEN), "water_requests", "r-new"),
      waterRequest(CITIZEN, { status: "assigned" })
    )
  );
});

test("An official assigns a request to an eligible tanker", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "water_requests", "r-1", "water_requests", "request_assigned", {
      status: "assigned",
      assignedOperatorId: "op-verified",
      assignedOperatorName: "Verified Tankers",
      assignedTankerId: "MH12AB1234",
      assignedBy: PUNE_DISTRICT,
      assignedAt: serverTimestamp(),
    })
  );
});

test("A request cannot be assigned to another district's tanker", async () => {
  await assertFails(
    audited(PUNE_DISTRICT, "water_requests", "r-1", "water_requests", "request_assigned", {
      status: "assigned",
      assignedOperatorId: "op-nashik",
      assignedOperatorName: "Nashik Tankers",
      assignedTankerId: "MH15CD5678",
      assignedBy: PUNE_DISTRICT,
      assignedAt: serverTimestamp(),
    })
  );
});

test("Delivery is recorded after dispatch, and not from submitted", async () => {
  await assertFails(
    audited(PUNE_DISTRICT, "water_requests", "r-1", "water_requests", "request_delivered", {
      status: "in_transit",
    })
  );
  await assertSucceeds(
    audited(PUNE_DISTRICT, "water_requests", "r-assigned", "water_requests", "request_delivered", {
      status: "delivered",
      deliveredAt: serverTimestamp(),
      deliveryNote: "5000 litres delivered",
    })
  );
});

test("A citizen can cancel their own pending request", async () => {
  await assertSucceeds(
    updateDoc(doc(db(CITIZEN), "water_requests", "r-1"), {
      status: "cancelled",
      updatedBy: CITIZEN,
      updatedAt: serverTimestamp(),
    })
  );
  await assertFails(
    updateDoc(doc(db(OTHER_CITIZEN), "water_requests", "r-assigned"), {
      status: "cancelled",
      updatedBy: OTHER_CITIZEN,
      updatedAt: serverTimestamp(),
    })
  );
});

// ------------------------------------------------------------------
// Complaints
// ------------------------------------------------------------------

test("A citizen can file a complaint; others cannot read it", async () => {
  await assertSucceeds(
    setDoc(doc(db(CITIZEN), "complaints", "c-new"), complaint(CITIZEN))
  );
  await assertFails(getDoc(doc(db(OTHER_CITIZEN), "complaints", "c-1")));
  await assertFails(
    setDoc(doc(db(CITIZEN), "complaints", "c-x"), complaint(OTHER_CITIZEN))
  );
});

test("An official resolves a complaint with a response and audit entry", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "complaints", "c-1", "complaints", "complaint_resolved", {
      status: "resolved",
      officialResponse: "Valve repaired, supply restored.",
      respondedBy: PUNE_DISTRICT,
      respondedAt: serverTimestamp(),
    })
  );
});

test("Resolving without a response, or outside scope, is refused", async () => {
  await assertFails(
    audited(PUNE_DISTRICT, "complaints", "c-1", "complaints", "complaint_resolved", {
      status: "resolved",
    })
  );
  await assertFails(
    audited(NASHIK_DISTRICT, "complaints", "c-1", "complaints", "complaint_in_progress", {
      status: "in_progress",
    })
  );
});

// ------------------------------------------------------------------
// Submissions, feedback and notifications
// ------------------------------------------------------------------

test("A district administrator approves a project video with an audit entry", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "video_submissions", "v-1", "video_submissions", "video_approved", {
      reviewStatus: "approved",
      reviewNote: null,
      reviewedBy: PUNE_DISTRICT,
      reviewedAt: serverTimestamp(),
    })
  );
});

test("Only the State Administrator reviews feedback", async () => {
  const changes = (uid) => ({
    reviewStatus: "reviewed",
    reviewNote: "Noted",
    reviewedBy: uid,
    reviewedAt: serverTimestamp(),
  });
  await assertFails(
    audited(PUNE_DISTRICT, "feedback", "f-1", "feedback", "feedback_reviewed", changes(PUNE_DISTRICT))
  );
  await assertSucceeds(
    audited(STATE_ADMIN, "feedback", "f-1", "feedback", "feedback_reviewed", changes(STATE_ADMIN))
  );
});

test("Officials notify a citizen, who alone can read and mark it read", async () => {
  await assertSucceeds(
    setDoc(doc(db(PUNE_DISTRICT), "notifications", "n-1"), {
      recipientUid: CITIZEN,
      title: "Tanker assigned",
      body: "Your request has been assigned to tanker MH12AB1234.",
      category: "water_request",
      refId: "r-1",
      createdBy: PUNE_DISTRICT,
      createdAt: serverTimestamp(),
    })
  );
  await assertFails(getDoc(doc(db(OTHER_CITIZEN), "notifications", "n-1")));
  await assertSucceeds(
    getDocs(
      query(
        collection(db(CITIZEN), "notifications"),
        where("recipientUid", "==", CITIZEN)
      )
    )
  );
  await assertSucceeds(
    updateDoc(doc(db(CITIZEN), "notifications", "n-1"), {
      readAt: serverTimestamp(),
    })
  );
});

test("Citizens cannot create notifications", async () => {
  await assertFails(
    setDoc(doc(db(CITIZEN), "notifications", "n-2"), {
      recipientUid: OTHER_CITIZEN,
      title: "Fake",
      body: "Fake message",
      category: "account",
      createdBy: CITIZEN,
      createdAt: serverTimestamp(),
    })
  );
});

test("An applicant can check their own operator record before applying", async () => {
  await assertSucceeds(getDoc(doc(db(APPLICANT), "tanker_operators", APPLICANT)));
  await assertFails(getDoc(doc(db(APPLICANT), "tanker_operators", OTHER_CITIZEN)));
});

test("Officials can check whether a tanker registration number is free", async () => {
  await assertSucceeds(getDoc(doc(db(PUNE_DISTRICT), "tankers", "MH12ZZ0001")));
  await assertFails(getDoc(doc(db(NASHIK_DISTRICT), "tankers", "MH12AB1234")));
  await assertFails(getDoc(doc(db(CITIZEN), "tankers", "MH12ZZ0001")));
});

test("A district administrator lists operators, requests and complaints in their district", async () => {
  const s = db(PUNE_DISTRICT);
  for (const name of ["tanker_operators", "tankers", "water_requests", "complaints", "video_submissions"]) {
    await assertSucceeds(
      getDocs(query(collection(s, name), where("scopeId", "==", "Pune")))
    );
  }
  await assertFails(getDocs(collection(s, "water_requests")));
});

test("An applicant records their verification documents", async () => {
  await assertSucceeds(
    setDoc(doc(db(APPLICANT), "operator_verifications", APPLICANT), {
      documents: [{ label: "Licence", reference: "TL-123" }],
      updatedBy: APPLICANT,
      updatedAt: serverTimestamp(),
    })
  );
  await assertFails(
    getDoc(doc(db(OTHER_CITIZEN), "operator_verifications", APPLICANT))
  );
});
