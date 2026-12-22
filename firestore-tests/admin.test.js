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
  deleteDoc,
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
  "haveli-taluka": {
    roles: ["taluka_administrator"],
    scopeIds: ["Pune"],
    area: { type: "taluka", code: "4193", name: "Haveli" },
  },
  "pune-city": {
    roles: ["municipal_administrator"],
    scopeIds: ["Pune"],
    area: { type: "urban_body", code: "802001", name: "Pune Municipal Corporation" },
  },
  "pune-taluka-unassigned": { roles: ["taluka_administrator"], scopeIds: ["Pune"] },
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

    await setDoc(doc(admin, "complaints", "c-1"), seeded(complaint(CITIZEN)));
    await setDoc(
      doc(admin, "complaints", "c-haveli"),
      seeded(complaint(CITIZEN, { areaType: "rural", talukaCode: "4193", villageCode: "556327" }))
    );
    await setDoc(
      doc(admin, "complaints", "c-mulshi"),
      seeded(complaint(CITIZEN, { areaType: "rural", talukaCode: "4190", villageCode: "555000" }))
    );
    await setDoc(
      doc(admin, "complaints", "c-city"),
      seeded(complaint(CITIZEN, { areaType: "urban", urbanBodyCode: "802001", wardCode: "12" }))
    );

    await setDoc(doc(admin, "video_submissions", "v-1"), {
      submittedBy: CITIZEN,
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

function governmentOperator(uid) {
  return operator({
    name: "Zilla Parishad Pune",
    operatorType: "government",
    verificationStatus: "verified",
    verifiedBy: uid,
    verifiedAt: serverTimestamp(),
    createdBy: uid,
  });
}

test("A local administrator can add an authorised government operator", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "tanker_operators", "op-gov", "tanker_operators", "operator_added", governmentOperator(PUNE_DISTRICT), { create: true })
  );
});

test("The State Administrator can view sellers but not add or approve them", async () => {
  await assertSucceeds(getDocs(collection(db(STATE_ADMIN), "tanker_operators")));
  await assertSucceeds(getDoc(doc(db(STATE_ADMIN), "tanker_operators", "op-pending")));
  await assertFails(
    audited(STATE_ADMIN, "tanker_operators", "op-gov", "tanker_operators", "operator_added", governmentOperator(STATE_ADMIN), { create: true })
  );
  await assertFails(
    audited(STATE_ADMIN, "tanker_operators", "op-pending", "tanker_operators", "operator_verified", {
      verificationStatus: "verified",
      verifiedBy: STATE_ADMIN,
      verifiedAt: serverTimestamp(),
    })
  );
  await assertFails(
    audited(STATE_ADMIN, "tankers", "MH12XY9999", "tankers", "tanker_registered", tanker({ registrationNumber: "MH12XY9999", createdBy: STATE_ADMIN }), { create: true })
  );
});

test("Citizens see an approved seller's contact number", async () => {
  const snapshot = await assertSucceeds(
    getDoc(doc(db(CITIZEN), "tanker_operators", "op-verified"))
  );
  if (snapshot.data().contactPhone !== "+919876543210") {
    throw new Error("contact number missing");
  }
});

test("Water requests are no longer stored", async () => {
  await assertFails(
    setDoc(doc(db(CITIZEN), "water_requests", "r-new"), {
      requesterUid: CITIZEN,
      status: "submitted",
    })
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

test("Complaints can't carry a name or phone number, and attachments must be the citizen's own files", async () => {
  const c = db(CITIZEN);
  await assertFails(
    setDoc(doc(c, "complaints", "c-n"), complaint(CITIZEN, { complainantName: "A Person" }))
  );
  await assertFails(
    setDoc(doc(c, "complaints", "c-p"), complaint(CITIZEN, { contactPhone: "+919812345678" }))
  );
  await assertSucceeds(
    setDoc(
      doc(c, "complaints", "c-media"),
      complaint(CITIZEN, {
        submissionMode: "recording",
        category: "damaged_road",
        attachments: [
          { kind: "audio", path: `complaint_media/${CITIZEN}/c-media/0_audio.m4a`, sizeBytes: 2048 },
          { kind: "photo", path: `complaint_media/${CITIZEN}/c-media/1_photo.jpg`, sizeBytes: 4096 },
        ],
      })
    )
  );
  await assertFails(
    setDoc(
      doc(c, "complaints", "c-steal"),
      complaint(CITIZEN, {
        attachments: [
          { kind: "photo", path: `complaint_media/${OTHER_CITIZEN}/c-1/0_photo.jpg`, sizeBytes: 10 },
        ],
      })
    )
  );
  await assertFails(
    setDoc(
      doc(c, "complaints", "c-many"),
      complaint(CITIZEN, {
        attachments: Array.from({ length: 6 }, (_, i) => ({
          kind: "photo",
          path: `complaint_media/${CITIZEN}/c-many/${i}_photo.jpg`,
          sizeBytes: 10,
        })),
      })
    )
  );
});

// ------------------------------------------------------------------
// Complaint routing to the taluka or city office
// ------------------------------------------------------------------

test("A taluka administrator with a taluka sees and acts only on complaints from that taluka", async () => {
  const s = db("haveli-taluka");
  await assertSucceeds(getDoc(doc(s, "complaints", "c-haveli")));
  await assertFails(getDoc(doc(s, "complaints", "c-mulshi")));
  await assertFails(getDoc(doc(s, "complaints", "c-city")));
  await assertSucceeds(
    getDocs(query(collection(s, "complaints"), where("scopeId", "==", "Pune"), where("talukaCode", "==", "4193")))
  );
  await assertFails(getDocs(query(collection(s, "complaints"), where("scopeId", "==", "Pune"))));
  await assertSucceeds(
    audited("haveli-taluka", "complaints", "c-haveli", "complaints", "complaint_in_progress", {
      status: "in_progress",
    }, { scopeId: "Pune" })
  );
  await assertFails(
    audited("haveli-taluka", "complaints", "c-mulshi", "complaints", "complaint_in_progress", {
      status: "in_progress",
    }, { scopeId: "Pune" })
  );
});

test("A municipal administrator with a city sees only that city's complaints", async () => {
  const s = db("pune-city");
  await assertSucceeds(getDoc(doc(s, "complaints", "c-city")));
  await assertFails(getDoc(doc(s, "complaints", "c-haveli")));
  await assertSucceeds(
    getDocs(query(collection(s, "complaints"), where("scopeId", "==", "Pune"), where("urbanBodyCode", "==", "802001")))
  );
});

test("Without an area, local administrators keep the whole district; district administrators always do", async () => {
  for (const uid of ["pune-taluka-unassigned", PUNE_DISTRICT]) {
    const s = db(uid);
    await assertSucceeds(getDocs(query(collection(s, "complaints"), where("scopeId", "==", "Pune"))));
    await assertSucceeds(getDoc(doc(s, "complaints", "c-mulshi")));
  }
});

test("Complaints carry valid LGD codes only", async () => {
  await assertSucceeds(
    setDoc(doc(db(CITIZEN), "complaints", "c-coded"), complaint(CITIZEN, { areaType: "urban", urbanBodyCode: "802001", wardCode: "7" }))
  );
  await assertFails(
    setDoc(doc(db(CITIZEN), "complaints", "c-bad"), complaint(CITIZEN, { talukaCode: "Haveli" }))
  );
  await assertFails(
    setDoc(doc(db(CITIZEN), "complaints", "c-bad2"), complaint(CITIZEN, { areaType: "town" }))
  );
});

test("The State Administrator gives a taluka administrator a taluka, matching the role", async () => {
  const change = (uid, area, role = "taluka_administrator") =>
    audited(STATE_ADMIN, "official_accounts", uid, "official_accounts", "account_reassigned", {
      roles: [role],
      scopeIds: ["Pune"],
      area,
    }, { scopeId: "Pune" });
  await assertSucceeds(change("pune-taluka-unassigned", { type: "taluka", code: "4190", name: "Mulshi" }));
  await assertSucceeds(change("haveli-taluka", null));
  await assertFails(change("pune-taluka-unassigned", { type: "urban_body", code: "802001", name: "Pune" }));
  await assertFails(change("pune-taluka-unassigned", { type: "taluka", code: "abc", name: "Mulshi" }));
  await assertFails(
    audited(PUNE_DISTRICT, "official_accounts", "pune-taluka-unassigned", "official_accounts", "account_reassigned", {
      area: { type: "taluka", code: "4193", name: "Haveli" },
    }, { scopeId: "Pune" })
  );
});

test("Video submissions carry no name; anyone can list approved videos for the gallery", async () => {
  const video = (extra = {}) => ({
    submittedBy: CITIZEN,
    videoUrl: "https://www.youtube.com/watch?v=abcdefghijk",
    scopeId: "Pune",
    taluka: "Haveli",
    village: "Wagholi",
    reviewStatus: "pending",
    createdAt: serverTimestamp(),
    updatedBy: CITIZEN,
    updatedAt: serverTimestamp(),
    ...extra,
  });
  await assertSucceeds(setDoc(doc(db(CITIZEN), "video_submissions", "v-new"), video()));
  await assertFails(
    setDoc(doc(db(CITIZEN), "video_submissions", "v-named"), video({ submitterName: "A Person" }))
  );
  await assertSucceeds(
    getDocs(query(collection(db(null), "video_submissions"), where("reviewStatus", "==", "approved")))
  );
  await assertFails(getDocs(collection(db(null), "video_submissions")));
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
      title: "Complaint resolved",
      body: "Your complaint JSC-ABC12345 has been resolved.",
      category: "complaint",
      refId: "c-1",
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
  for (const name of ["tanker_operators", "tankers", "complaints", "video_submissions"]) {
    await assertSucceeds(
      getDocs(query(collection(s, name), where("scopeId", "==", "Pune")))
    );
  }
  await assertFails(getDocs(collection(s, "complaints")));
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

// ------------------------------------------------------------------
// Citizen profile, data requests and information directory
// ------------------------------------------------------------------

function profile(overrides = {}) {
  return {
    displayName: "Test Citizen",
    phoneNumber: null,
    areaType: "rural",
    district: "Pune",
    taluka: "Haveli",
    village: "Wagholi",
    colony: "Lane 3",
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

test("No citizen profile can be written; an old one can be read and deleted by its owner", async () => {
  await assertFails(setDoc(doc(db(CITIZEN), "users", CITIZEN), profile()));
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), "users", CITIZEN), { displayName: "Old" });
  });
  await assertSucceeds(getDoc(doc(db(CITIZEN), "users", CITIZEN)));
  await assertFails(getDoc(doc(db(OTHER_CITIZEN), "users", CITIZEN)));
  await assertFails(updateDoc(doc(db(CITIZEN), "users", CITIZEN), { displayName: "New" }));
  await assertSucceeds(deleteDoc(doc(db(CITIZEN), "users", CITIZEN)));
});

test("A citizen requests deletion, and the State Administrator records the outcome", async () => {
  await assertSucceeds(
    setDoc(doc(db(CITIZEN), "data_requests", CITIZEN), {
      requestType: "deletion",
      details: "Please delete my complaints and profile.",
      status: "pending",
      createdAt: serverTimestamp(),
      updatedBy: CITIZEN,
      updatedAt: serverTimestamp(),
    })
  );
  await assertFails(getDoc(doc(db(PUNE_DISTRICT), "data_requests", CITIZEN)));
  await assertFails(
    audited(PUNE_DISTRICT, "data_requests", CITIZEN, "data_requests", "data_request_completed", {
      status: "completed",
      outcomeNote: "Deleted from the console.",
    })
  );
  await assertSucceeds(
    audited(STATE_ADMIN, "data_requests", CITIZEN, "data_requests", "data_request_completed", {
      status: "completed",
      outcomeNote: "Deleted from the console.",
    })
  );
});

function infoEntry(uid, overrides = {}) {
  return {
    kind: "scheme",
    scopeId: "Maharashtra",
    title: "Jal Jeevan Mission",
    description: "Functional household tap connections for rural homes.",
    eligibility: null,
    phone: null,
    email: null,
    website: "https://jaljeevanmission.gov.in",
    officialSource: "Ministry of Jal Shakti",
    publicationStatus: "published",
    createdBy: uid,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

test("The State Administrator publishes a state-wide scheme; citizens read it", async () => {
  await assertSucceeds(
    audited(STATE_ADMIN, "info_directory", "i-1", "info_directory", "info_published", infoEntry(STATE_ADMIN), { create: true })
  );
  await assertSucceeds(
    getDocs(query(collection(db(CITIZEN), "info_directory"), where("publicationStatus", "==", "published")))
  );
});

test("A district administrator adds contacts only for their district", async () => {
  await assertSucceeds(
    audited(PUNE_DISTRICT, "info_directory", "i-2", "info_directory", "info_published",
      infoEntry(PUNE_DISTRICT, { kind: "contact", scopeId: "Pune", phone: "020-1234567" }), { create: true })
  );
  await assertFails(
    audited(PUNE_DISTRICT, "info_directory", "i-3", "info_directory", "info_published",
      infoEntry(PUNE_DISTRICT, { scopeId: "Maharashtra" }), { create: true })
  );
  await assertFails(
    audited(PUNE_DISTRICT, "info_directory", "i-4", "info_directory", "info_published",
      infoEntry(PUNE_DISTRICT, { scopeId: "Nashik" }), { create: true })
  );
});

test("Information entries need an official source and an https website", async () => {
  await assertFails(
    audited(STATE_ADMIN, "info_directory", "i-5", "info_directory", "info_published",
      infoEntry(STATE_ADMIN, { officialSource: "" }), { create: true })
  );
  await assertFails(
    audited(STATE_ADMIN, "info_directory", "i-6", "info_directory", "info_published",
      infoEntry(STATE_ADMIN, { website: "http://example.org" }), { create: true })
  );
});
