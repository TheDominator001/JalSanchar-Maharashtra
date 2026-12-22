// Firestore security rules tests for the admin interface: official account
// management, tanker services, complaints, submissions and notifications.
//
// Run with `npm test` from this folder (Firestore emulator, demo project).

const { test, before, after, beforeEach } = require("node:test");
const assert = require("node:assert/strict");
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
  Bytes,
} = require("firebase/firestore");

const DAY = 24 * 60 * 60 * 1000;
const HOUR = 60 * 60 * 1000;
const ago = (ms) => Timestamp.fromMillis(Date.now() - ms);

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
  "gp-wagholi": {
    roles: ["gram_panchayat_officer"],
    scopeIds: ["Pune"],
    area: { type: "gram_panchayat", code: "123456", name: "Wagholi" },
  },
  "ward-12": {
    roles: ["ward_officer"],
    scopeIds: ["Pune"],
    area: { type: "ward", code: "12", name: "Ward 12" },
  },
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
    firstLevel: 2,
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

    const gpArea = { type: "gram_panchayat", code: "123460", name: "Kesnand" };
    const applications = {
      "app-gp": { requestedRole: "gram_panchayat_officer", scopeId: "Pune", requestedArea: gpArea, parentAreaCode: "4193" },
      "app-gp-mulshi": {
        requestedRole: "gram_panchayat_officer",
        scopeId: "Pune",
        requestedArea: { type: "gram_panchayat", code: "123470", name: "Paud" },
        parentAreaCode: "4190",
      },
      "app-ward": {
        requestedRole: "ward_officer",
        scopeId: "Pune",
        requestedArea: { type: "ward", code: "14", name: "Ward 14" },
        parentAreaCode: "802001",
      },
      "app-taluka": {
        requestedRole: "taluka_administrator",
        scopeId: "Pune",
        requestedArea: { type: "taluka", code: "4190", name: "Mulshi" },
      },
      "app-district": { requestedRole: "district_administrator", scopeId: "Pune" },
    };
    for (const [id, data] of Object.entries(applications)) {
      await setDoc(doc(admin, "official_applications", id), {
        uid: id,
        displayName: "Applicant " + id,
        status: "pending",
        submittedAt: Timestamp.now(),
        ...data,
      });
    }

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

    // Complaints that start at the Wagholi Gram Panchayat, filed a few
    // days ago, to check when each level can see them.
    await setDoc(doc(admin, "area_officials", "gram_panchayat_123456"), {
      uids: ["gp-wagholi"],
    });
    await setDoc(doc(admin, "area_officials", "ward_12"), { uids: ["ward-12"] });
    await setDoc(doc(admin, "area_officials", "taluka_4190"), { uids: [] });
    for (const days of [0, 4, 7, 10]) {
      await setDoc(doc(admin, "complaints", `e-${days}d`), {
        ...complaint(CITIZEN, {
          areaType: "rural",
          talukaCode: "4193",
          villageCode: "556327",
          gramPanchayatCode: "123456",
          firstLevel: 0,
        }),
        createdAt: Timestamp.fromMillis(Date.now() - days * DAY - 60000),
        updatedAt: Timestamp.now(),
      });
    }
    const legacy = complaint(CITIZEN);
    delete legacy.firstLevel;
    await setDoc(doc(admin, "complaints", "old-1"), {
      ...legacy,
      createdAt: Timestamp.fromDate(new Date("2026-12-20T10:00:00Z")),
      updatedAt: Timestamp.now(),
    });
    await setDoc(doc(admin, "complaints", "e-ward"), {
      ...complaint(CITIZEN, {
        areaType: "urban",
        urbanBodyCode: "802001",
        wardCode: "12",
        firstLevel: 0,
      }),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
    await setDoc(doc(admin, "complaints", "e-0d", "media", "0"), {
      kind: "photo",
      contentType: "image/jpeg",
      data: Bytes.fromUint8Array(new Uint8Array([1, 2, 3])),
    });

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

// Approves an application the way the app does: account, application,
// audit entry and, for an area, the list of staffed areas.
function approve(reviewer, id, { role, scope = "Pune", area = null, index = true } = {}) {
  const s = db(reviewer);
  const batch = writeBatch(s);
  const auditRef = doc(collection(s, "audit_logs"));
  batch.set(doc(s, "official_accounts", id), {
    displayName: "Applicant " + id,
    designation: null,
    status: "active",
    roles: [role],
    scopeIds: [scope],
    area,
    createdAt: serverTimestamp(),
    createdBy: reviewer,
    applicationId: id,
  });
  batch.update(doc(s, "official_applications", id), {
    status: "approved",
    assignedRole: role,
    assignedScopeIds: [scope],
    reviewedAt: serverTimestamp(),
    reviewedBy: reviewer,
    reviewRemarks: "",
    updatedBy: reviewer,
    updatedAt: serverTimestamp(),
    lastAuditId: auditRef.id,
  });
  batch.set(auditRef, {
    entityType: "official_applications",
    entityId: id,
    action: "application_approved",
    performedBy: reviewer,
    scopeId: scope,
    reason: null,
    createdAt: serverTimestamp(),
  });
  if (index && area) {
    batch.set(doc(s, "area_officials", `${area.type}_${area.code}`), {
      uids: [id],
      lastAddedUid: id,
      updatedBy: reviewer,
      updatedAt: serverTimestamp(),
    });
  }
  return batch.commit();
}

const KESNAND = { type: "gram_panchayat", code: "123460", name: "Kesnand" };

test("A taluka administrator approves Gram Panchayat officers of their taluka only", async () => {
  await assertSucceeds(
    getDocs(query(collection(db("haveli-taluka"), "official_applications"),
      where("status", "==", "pending"), where("scopeId", "==", "Pune"),
      where("requestedRole", "==", "gram_panchayat_officer"), where("parentAreaCode", "==", "4193")))
  );
  await assertFails(getDoc(doc(db("haveli-taluka"), "official_applications", "app-gp-mulshi")));
  await assertFails(getDoc(doc(db("haveli-taluka"), "official_applications", "app-ward")));
  await assertFails(
    approve("haveli-taluka", "app-gp-mulshi", {
      role: "gram_panchayat_officer",
      area: { type: "gram_panchayat", code: "123470", name: "Paud" },
    })
  );
  // Must give exactly the role and area asked for.
  await assertFails(approve("haveli-taluka", "app-gp", { role: "taluka_administrator", area: KESNAND }));
  await assertFails(
    approve("haveli-taluka", "app-gp", {
      role: "gram_panchayat_officer",
      area: { type: "gram_panchayat", code: "999", name: "Other" },
    })
  );
  await assertFails(approve("haveli-taluka", "app-gp", { role: "gram_panchayat_officer", area: KESNAND, scope: "Nashik" }));
  await assertSucceeds(approve("haveli-taluka", "app-gp", { role: "gram_panchayat_officer", area: KESNAND }));
  const indexed = await getDoc(doc(db(CITIZEN), "area_officials", "gram_panchayat_123460"));
  assert.deepEqual(indexed.data().uids, ["app-gp"]);
});

test("A municipal administrator approves ward officers of their city", async () => {
  await assertSucceeds(
    approve("pune-city", "app-ward", { role: "ward_officer", area: { type: "ward", code: "14", name: "Ward 14" } })
  );
  await assertFails(
    approve("pune-city", "app-gp", { role: "gram_panchayat_officer", area: KESNAND })
  );
});

test("A district administrator approves local officials of their district; only the State approves district ones", async () => {
  await assertSucceeds(getDoc(doc(db(PUNE_DISTRICT), "official_applications", "app-gp-mulshi")));
  await assertSucceeds(
    getDocs(query(collection(db(PUNE_DISTRICT), "official_applications"),
      where("status", "==", "pending"), where("scopeId", "==", "Pune"),
      where("requestedRole", "in", ["taluka_administrator", "municipal_administrator", "gram_panchayat_officer", "ward_officer"])))
  );
  await assertFails(
    getDocs(query(collection(db(PUNE_DISTRICT), "official_applications"), where("status", "==", "pending"), where("scopeId", "==", "Pune")))
  );
  await assertFails(getDoc(doc(db(PUNE_DISTRICT), "official_applications", "app-district")));
  await assertFails(getDoc(doc(db(NASHIK_DISTRICT), "official_applications", "app-taluka")));
  await assertFails(approve(PUNE_DISTRICT, "app-district", { role: "district_administrator" }));
  await assertFails(approve(NASHIK_DISTRICT, "app-taluka", { role: "taluka_administrator", area: { type: "taluka", code: "4190", name: "Mulshi" } }));
  await assertSucceeds(
    approve(PUNE_DISTRICT, "app-taluka", { role: "taluka_administrator", area: { type: "taluka", code: "4190", name: "Mulshi" } })
  );
  // Steps in for a taluka that has nobody to approve.
  await assertSucceeds(
    approve(PUNE_DISTRICT, "app-gp-mulshi", {
      role: "gram_panchayat_officer",
      area: { type: "gram_panchayat", code: "123470", name: "Paud" },
    })
  );
  await assertSucceeds(approve(STATE_ADMIN, "app-district", { role: "district_administrator" }));
});

test("Gram Panchayat officers can't approve anyone, and the area list can't be padded", async () => {
  await assertFails(approve("gp-wagholi", "app-gp", { role: "gram_panchayat_officer", area: KESNAND }));
  // An approver can only add the official they are creating.
  await assertFails(
    setDoc(doc(db("haveli-taluka"), "area_officials", "gram_panchayat_123460"), {
      uids: ["someone"],
      lastAddedUid: "someone",
      updatedBy: "haveli-taluka",
      updatedAt: serverTimestamp(),
    })
  );
});

test("An application names a real district and a matching area", async () => {
  const apply = (data) =>
    setDoc(doc(db("new-applicant"), "official_applications", "new-applicant"), {
      uid: "new-applicant",
      displayName: "New",
      status: "pending",
      submittedAt: serverTimestamp(),
      ...data,
    });
  await assertFails(apply({ requestedRole: "ward_officer", scopeId: "Pune", requestedArea: KESNAND }));
  await assertFails(apply({ requestedRole: "gram_panchayat_officer", scopeId: "Atlantis", requestedArea: KESNAND }));
  await assertSucceeds(
    apply({ requestedRole: "gram_panchayat_officer", scopeId: "Pune", requestedArea: KESNAND, parentAreaCode: "4193" })
  );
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

test("Complaints can't carry a name or phone number", async () => {
  const c = db(CITIZEN);
  await assertFails(
    setDoc(doc(c, "complaints", "c-n"), complaint(CITIZEN, { complainantName: "A Person" }))
  );
  await assertFails(
    setDoc(doc(c, "complaints", "c-p"), complaint(CITIZEN, { contactPhone: "+919812345678" }))
  );
});

// Photos and voice notes are saved in Firestore with the complaint.
function fileWithMedia(uid, id, items, overrides = {}) {
  const s = db(uid);
  const batch = writeBatch(s);
  items.forEach((m, i) => {
    batch.set(doc(s, "complaints", id, "media", String(i)), m);
  });
  batch.set(
    doc(s, "complaints", id),
    complaint(uid, {
      attachments: items.map((m, i) => ({
        kind: m.kind,
        mediaId: String(i),
        sizeBytes: m.data.toUint8Array().length,
      })),
      ...overrides,
    })
  );
  return batch.commit();
}

const photo = (size = 1000) => ({
  kind: "photo",
  contentType: "image/jpeg",
  data: Bytes.fromUint8Array(new Uint8Array(size)),
});
const voice = () => ({
  kind: "audio",
  contentType: "audio/mp4",
  data: Bytes.fromUint8Array(new Uint8Array(2048)),
});

test("A citizen attaches photos and a voice note; video is not accepted", async () => {
  await assertSucceeds(
    fileWithMedia(CITIZEN, "m-ok", [voice(), photo()], { submissionMode: "recording" })
  );
  await assertSucceeds(getDoc(doc(db(CITIZEN), "complaints", "m-ok", "media", "1")));
  await assertFails(getDoc(doc(db(OTHER_CITIZEN), "complaints", "m-ok", "media", "1")));
  await assertFails(
    fileWithMedia(CITIZEN, "m-video", [
      { kind: "video", contentType: "video/mp4", data: Bytes.fromUint8Array(new Uint8Array(10)) },
    ])
  );
  await assertFails(fileWithMedia(CITIZEN, "m-big", [photo(800000)]));
  await assertFails(
    fileWithMedia(CITIZEN, "m-many", Array.from({ length: 6 }, () => photo(10)))
  );
  // An attachment must point to a file saved with the complaint.
  await assertFails(
    setDoc(
      doc(db(CITIZEN), "complaints", "m-missing"),
      complaint(CITIZEN, { attachments: [{ kind: "photo", mediaId: "0", sizeBytes: 10 }] })
    )
  );
  // Files can't be added to someone else's complaint or after filing.
  await assertFails(setDoc(doc(db(OTHER_CITIZEN), "complaints", "m-ok", "media", "3"), photo()));
  await assertFails(setDoc(doc(db(CITIZEN), "complaints", "m-ok", "media", "3"), photo()));
});

// ------------------------------------------------------------------
// Complaint levels: lowest office first, one level up every 3 days
// ------------------------------------------------------------------

test("A complaint starts at the lowest office of its area that has an official", async () => {
  const c = db(CITIZEN);
  const rural = (gp, taluka, firstLevel) =>
    complaint(CITIZEN, {
      areaType: "rural",
      talukaCode: taluka,
      gramPanchayatCode: gp,
      firstLevel,
    });
  // Wagholi Gram Panchayat has an officer.
  await assertSucceeds(setDoc(doc(c, "complaints", "l-gp"), rural("123456", "4193", 0)));
  await assertFails(setDoc(doc(c, "complaints", "l-gp2"), rural("123456", "4193", 2)));
  // No Gram Panchayat officer and no taluka officer: the district.
  await assertSucceeds(setDoc(doc(c, "complaints", "l-d"), rural("999999", "4190", 2)));
  await assertFails(setDoc(doc(c, "complaints", "l-d2"), rural("999999", "4190", 1)));
  await assertFails(setDoc(doc(c, "complaints", "l-x"), complaint(CITIZEN, { firstLevel: 0 })));
  // A city ward with a ward officer.
  await assertSucceeds(
    setDoc(
      doc(c, "complaints", "l-w"),
      complaint(CITIZEN, { areaType: "urban", urbanBodyCode: "802001", wardCode: "12", firstLevel: 0 })
    )
  );
});

test("Each level sees a complaint only from its turn, and lower levels keep it", async () => {
  const sees = {
    "gp-wagholi": ["e-0d", "e-4d", "e-7d", "e-10d"],
    "haveli-taluka": ["e-4d", "e-7d", "e-10d"],
    [PUNE_DISTRICT]: ["e-7d", "e-10d"],
    "pune-taluka-unassigned": ["e-7d", "e-10d"],
    [STATE_ADMIN]: ["e-10d"],
  };
  for (const [uid, visible] of Object.entries(sees)) {
    for (const id of ["e-0d", "e-4d", "e-7d", "e-10d"]) {
      const read = getDoc(doc(db(uid), "complaints", id));
      if (visible.includes(id)) await assertSucceeds(read);
      else await assertFails(read);
    }
  }
  await assertFails(getDoc(doc(db(NASHIK_DISTRICT), "complaints", "e-10d")));
  await assertFails(getDoc(doc(db("pune-city"), "complaints", "e-10d")));
  // Photos and voice notes follow the complaint.
  await assertSucceeds(getDoc(doc(db("gp-wagholi"), "complaints", "e-0d", "media", "0")));
  await assertFails(getDoc(doc(db("haveli-taluka"), "complaints", "e-0d", "media", "0")));
});

test("Only an official who can see a complaint can act on it", async () => {
  const act = (uid, id) =>
    audited(uid, "complaints", id, "complaints", "complaint_in_progress", {
      status: "in_progress",
    }, { scopeId: "Pune" });
  await assertSucceeds(act("gp-wagholi", "e-0d"));
  await assertFails(act("haveli-taluka", "e-0d"));
  await assertSucceeds(act("haveli-taluka", "e-4d"));
  await assertFails(act(PUNE_DISTRICT, "e-4d"));
});

test("Ward officers handle complaints from their ward", async () => {
  await assertSucceeds(getDoc(doc(db("ward-12"), "complaints", "e-ward")));
  await assertFails(getDoc(doc(db("pune-city"), "complaints", "e-ward")));
  await assertFails(getDoc(doc(db("ward-12"), "complaints", "e-0d")));
});

test("Officials' lists ask only for complaints that have reached them", async () => {
  const complaints = (uid) => collection(db(uid), "complaints");
  const step = (n) => ago(n * 3 * DAY + HOUR);
  // Gram Panchayat officer: everything from their Gram Panchayat.
  await assertSucceeds(
    getDocs(query(complaints("gp-wagholi"), where("scopeId", "==", "Pune"),
      where("gramPanchayatCode", "==", "123456"), where("firstLevel", ">=", 0)))
  );
  // Taluka: their own level and up at once; the Gram Panchayat's after 3 days.
  const taluka = (...extra) =>
    getDocs(query(complaints("haveli-taluka"), where("scopeId", "==", "Pune"),
      where("talukaCode", "==", "4193"), ...extra));
  await assertSucceeds(taluka(where("firstLevel", ">=", 1)));
  await assertSucceeds(taluka(where("firstLevel", "==", 0), where("createdAt", "<=", step(1))));
  await assertFails(taluka(where("firstLevel", "==", 0)));
  await assertFails(taluka(where("firstLevel", "==", 0), where("createdAt", "<=", ago(DAY))));
  // District.
  const district = (...extra) =>
    getDocs(query(complaints(PUNE_DISTRICT), where("scopeId", "==", "Pune"), ...extra));
  await assertSucceeds(district(where("firstLevel", ">=", 2)));
  await assertSucceeds(district(where("firstLevel", "==", 1), where("createdAt", "<=", step(1))));
  await assertSucceeds(district(where("firstLevel", "==", 0), where("createdAt", "<=", step(2))));
  await assertFails(district());
  await assertFails(district(where("firstLevel", "==", 0), where("createdAt", "<=", step(1))));
  // State Administrator, across all districts.
  const state = (...extra) => getDocs(query(complaints(STATE_ADMIN), ...extra));
  await assertSucceeds(state(where("firstLevel", "==", 2), where("createdAt", "<=", step(1))));
  await assertSucceeds(state(where("firstLevel", "==", 1), where("createdAt", "<=", step(2))));
  await assertSucceeds(state(where("firstLevel", "==", 0), where("createdAt", "<=", step(3))));
  await assertFails(state());
  const listed = await state(where("firstLevel", "==", 0), where("createdAt", "<=", step(3)));
  assert.deepEqual(listed.docs.map((d) => d.id), ["e-10d"]);
});

test("The State Administrator sends complaints filed before levels to the district", async () => {
  const cutoff = Timestamp.fromDate(new Date("2026-12-22T13:15:00Z"));
  const state = db(STATE_ADMIN);
  await assertSucceeds(getDocs(query(collection(state, "complaints"), where("createdAt", "<", cutoff))));
  await assertFails(getDocs(collection(state, "complaints")));
  await assertFails(getDoc(doc(db(PUNE_DISTRICT), "complaints", "old-1")));
  const route = (uid, id, firstLevel) =>
    audited(uid, "complaints", id, "complaints", "complaint_routed", { firstLevel }, { scopeId: "Pune" });
  await assertFails(route(PUNE_DISTRICT, "old-1", 2));
  await assertFails(route(STATE_ADMIN, "old-1", 0));
  await assertFails(route(STATE_ADMIN, "e-10d", 2));
  await assertSucceeds(route(STATE_ADMIN, "old-1", 2));
  await assertSucceeds(getDoc(doc(db(PUNE_DISTRICT), "complaints", "old-1")));
});

test("Only the State Administrator keeps the list of staffed areas", async () => {
  const entry = (uid) => ({ uids: ["gp-wagholi"], updatedBy: uid, updatedAt: serverTimestamp() });
  await assertSucceeds(setDoc(doc(db(STATE_ADMIN), "area_officials", "gram_panchayat_777"), entry(STATE_ADMIN)));
  await assertFails(setDoc(doc(db(PUNE_DISTRICT), "area_officials", "gram_panchayat_778"), entry(PUNE_DISTRICT)));
  await assertFails(setDoc(doc(db(CITIZEN), "area_officials", "taluka_4193"), entry(CITIZEN)));
  await assertFails(setDoc(doc(db(STATE_ADMIN), "area_officials", "district_Pune"), entry(STATE_ADMIN)));
  await assertSucceeds(getDoc(doc(db(CITIZEN), "area_officials", "gram_panchayat_123456")));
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
  await assertSucceeds(
    change("pune-taluka-unassigned", { type: "gram_panchayat", code: "123457", name: "Lohegaon" }, "gram_panchayat_officer")
  );
  await assertSucceeds(change("ward-12", { type: "ward", code: "13", name: "Ward 13" }, "ward_officer"));
  await assertFails(change("ward-12", { type: "gram_panchayat", code: "13", name: "Ward 13" }, "ward_officer"));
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
  for (const name of ["tanker_operators", "tankers", "video_submissions"]) {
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
