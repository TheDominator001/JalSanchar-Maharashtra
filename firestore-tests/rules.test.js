// Firestore security rules tests for Jal Sanchar Maharashtra.
//
// Run with `npm test` from this folder. It starts the Firestore emulator for
// the throwaway project "demo-jalsanchar", so it can never read or write the
// live jalsanchar project.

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
  deleteDoc,
  collection,
  getDocs,
  query,
  where,
  orderBy,
  serverTimestamp,
  Timestamp,
  writeBatch,
} = require("firebase/firestore");

let env;

const STATE_ADMIN = "state-admin";
const PERSONAL_ADMIN = "personal-admin";
const BOTH_ADMIN = "both-admin";
const PUNE_ENTRY = "pune-entry";
const PUNE_DAM_AUTHORITY = "pune-dam-authority";
const NASHIK_ENTRY = "nashik-entry";
const PUNE_APPROVER = "pune-approver";
const PUNE_DISTRICT = "pune-district";

const officials = {
  [STATE_ADMIN]: { roles: ["state_administrator"], scopeIds: ["*"] },
  [PERSONAL_ADMIN]: { roles: ["personal_administrator"], scopeIds: ["*"] },
  [BOTH_ADMIN]: {
    roles: ["state_administrator", "personal_administrator"],
    scopeIds: ["*"],
  },
  [PUNE_ENTRY]: { roles: ["data_entry_officer"], scopeIds: ["Pune"] },
  [PUNE_DAM_AUTHORITY]: { roles: ["dam_authority"], scopeIds: ["Pune"] },
  [NASHIK_ENTRY]: { roles: ["data_entry_officer"], scopeIds: ["Nashik"] },
  [PUNE_APPROVER]: { roles: ["approving_officer"], scopeIds: ["Pune"] },
  [PUNE_DISTRICT]: { roles: ["district_administrator"], scopeIds: ["Pune"] },
};

function db(uid) {
  return uid
    ? env.authenticatedContext(uid).firestore()
    : env.unauthenticatedContext().firestore();
}

function draftMeasurement(uid, scopeId = "Pune") {
  return {
    damId: "dam-1",
    scopeId,
    measuredAt: "2026-12-20T06:00:00.000Z",
    liveStorageMcm: 10,
    recordedBy: uid,
    verificationStatus: "pending",
    publicationStatus: "draft",
    verifiedAt: null,
  };
}

function newSchedule(uid, scopeId = "Pune", overrides = {}) {
  return {
    scopeId,
    scheduleType: "water_supply",
    title: "Alternate-day supply",
    areaDescription: null,
    damId: null,
    damName: null,
    effectiveFrom: Timestamp.fromDate(new Date("2026-12-01")),
    effectiveTo: Timestamp.fromDate(new Date("2026-12-31")),
    timings: "6:00 AM to 8:00 AM",
    frequency: "Alternate days",
    notes: null,
    dataSource: "Test order 1",
    publicationStatus: "draft",
    createdBy: uid,
    createdAt: serverTimestamp(),
    updatedBy: uid,
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

function newUpdate(uid, scopeId = "Pune", overrides = {}) {
  return {
    kind: "announcement",
    scopeId,
    category: "supply",
    priority: "normal",
    title: "Supply update",
    message: "Supply will be reduced on Monday for maintenance.",
    areaDescription: null,
    effectiveFrom: null,
    effectiveTo: null,
    dataSource: "Test office",
    publicationStatus: "draft",
    createdBy: uid,
    createdAt: serverTimestamp(),
    updatedBy: uid,
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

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

    await setDoc(doc(admin, "dams", "dam-1"), {
      damName: "Test dam",
      scopeId: "Pune",
      publicationStatus: "draft",
    });

    await setDoc(doc(admin, "dams", "dam-unassigned"), {
      damName: "Unmapped dam",
      scopeId: "unassigned",
      publicationStatus: "draft",
    });

    await setDoc(
      doc(admin, "dam_measurements", "m-draft"),
      draftMeasurement(PUNE_ENTRY)
    );

    await setDoc(
      doc(admin, "dam_measurements", "m-own"),
      draftMeasurement(PERSONAL_ADMIN)
    );

    await setDoc(
      doc(admin, "dam_measurements", "m-nashik"),
      draftMeasurement(NASHIK_ENTRY, "Nashik")
    );

    await setDoc(doc(admin, "dam_measurements", "m-verified"), {
      ...draftMeasurement(PUNE_ENTRY),
      verificationStatus: "verified",
      publicationStatus: "pending_publication",
      verifiedBy: PUNE_APPROVER,
      verifiedAt: Timestamp.now(),
    });

    await setDoc(doc(admin, "dam_measurements", "m-published"), {
      ...draftMeasurement(PUNE_ENTRY),
      verificationStatus: "verified",
      publicationStatus: "published",
    });

    await setDoc(doc(admin, "announcements", "a-draft"), {
      ...newUpdate(PUNE_DISTRICT),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });

    await setDoc(doc(admin, "announcements", "a-published"), {
      ...newUpdate(STATE_ADMIN, "Maharashtra"),
      publicationStatus: "published",
      publishedBy: STATE_ADMIN,
      publishedAt: Timestamp.now(),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });

    await setDoc(doc(admin, "water_supply_schedules", "s-1"), {
      ...newSchedule(PUNE_DISTRICT),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });

    await setDoc(doc(admin, "water_supply_schedules", "s-published"), {
      ...newSchedule(PUNE_DISTRICT),
      publicationStatus: "published",
      publishedBy: PUNE_DISTRICT,
      publishedAt: Timestamp.now(),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
  });
});

// ------------------------------------------------------------------
// State Administrator: no dam, measurement or schedule access
// ------------------------------------------------------------------

test("State Administrator cannot read unpublished dams", async () => {
  await assertFails(getDoc(doc(db(STATE_ADMIN), "dams", "dam-1")));
});

test("State Administrator cannot create, edit or delete dams", async () => {
  const s = db(STATE_ADMIN);
  await assertFails(
    setDoc(doc(s, "dams", "dam-new"), { scopeId: "Pune", damName: "X" })
  );
  await assertFails(updateDoc(doc(s, "dams", "dam-1"), { damName: "Y" }));
  await assertFails(deleteDoc(doc(s, "dams", "dam-1")));
});

test("State Administrator cannot read or create draft measurements", async () => {
  const s = db(STATE_ADMIN);
  await assertFails(getDoc(doc(s, "dam_measurements", "m-draft")));
  await assertFails(
    setDoc(doc(s, "dam_measurements", "m-new"), draftMeasurement(STATE_ADMIN))
  );
});

test("State Administrator cannot read or write water schedules", async () => {
  const s = db(STATE_ADMIN);
  await assertFails(getDoc(doc(s, "water_supply_schedules", "s-1")));
  await assertFails(
    setDoc(doc(s, "water_supply_schedules", "s-new"), newSchedule(STATE_ADMIN))
  );
});

test("An account with both administrator roles gets no dam access", async () => {
  await assertFails(getDoc(doc(db(BOTH_ADMIN), "dams", "dam-1")));
});

// ------------------------------------------------------------------
// Personal Administrator: full dam, measurement and schedule access
// ------------------------------------------------------------------

test("Personal Administrator can list all dams without a filter", async () => {
  await assertSucceeds(getDocs(collection(db(PERSONAL_ADMIN), "dams")));
});

test("Personal Administrator can create, edit and delete dams", async () => {
  const s = db(PERSONAL_ADMIN);
  await assertSucceeds(
    setDoc(doc(s, "dams", "dam-new"), { scopeId: "Satara", damName: "X" })
  );
  await assertSucceeds(updateDoc(doc(s, "dams", "dam-1"), { damName: "Y" }));
  await assertSucceeds(deleteDoc(doc(s, "dams", "dam-unassigned")));
});

test("Personal Administrator can import a dam with the unassigned scope", async () => {
  await assertSucceeds(
    setDoc(doc(db(PERSONAL_ADMIN), "dams", "dam-import"), {
      damName: "Imported",
      scopeId: "unassigned",
      district: null,
      publicationStatus: "draft",
    })
  );
});

test("Personal Administrator cannot write a dam with no scope", async () => {
  await assertFails(
    setDoc(doc(db(PERSONAL_ADMIN), "dams", "dam-bad"), {
      damName: "No scope",
      scopeId: null,
    })
  );
});

test("Personal Administrator can list and create measurements", async () => {
  const s = db(PERSONAL_ADMIN);
  await assertSucceeds(getDocs(collection(s, "dam_measurements")));
  await assertSucceeds(
    setDoc(
      doc(s, "dam_measurements", "m-new"),
      draftMeasurement(PERSONAL_ADMIN, "Satara")
    )
  );
});

test("Personal Administrator can manage water schedules", async () => {
  const s = db(PERSONAL_ADMIN);
  await assertSucceeds(getDocs(collection(s, "water_supply_schedules")));
  await assertSucceeds(
    setDoc(
      doc(s, "water_supply_schedules", "s-new"),
      newSchedule(PERSONAL_ADMIN, "Satara")
    )
  );
});

test("Personal Administrator cannot read other official accounts", async () => {
  const s = db(PERSONAL_ADMIN);
  await assertFails(getDoc(doc(s, "official_accounts", PUNE_ENTRY)));
});

test("Personal Administrator can read audit logs", async () => {
  await assertSucceeds(getDocs(collection(db(PERSONAL_ADMIN), "audit_logs")));
});

test("Personal Administrator cannot publish directly from the app", async () => {
  await assertFails(
    updateDoc(doc(db(PERSONAL_ADMIN), "dam_measurements", "m-draft"), {
      publicationStatus: "published",
    })
  );
});

// ------------------------------------------------------------------
// Jurisdiction-scoped officials
// ------------------------------------------------------------------

test("Entry officer can create a draft in their own scope", async () => {
  await assertSucceeds(
    setDoc(
      doc(db(PUNE_ENTRY), "dam_measurements", "m-new"),
      draftMeasurement(PUNE_ENTRY)
    )
  );
});

test("Entry officer cannot record a measurement under another user", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_ENTRY), "dam_measurements", "m-new"),
      draftMeasurement(PUNE_DAM_AUTHORITY)
    )
  );
});

test("Entry officer cannot change recordedBy on a draft", async () => {
  await assertFails(
    updateDoc(doc(db(PUNE_ENTRY), "dam_measurements", "m-draft"), {
      recordedBy: PUNE_DAM_AUTHORITY,
    })
  );
});

test("Entry officer cannot create in another scope", async () => {
  await assertFails(
    setDoc(
      doc(db(NASHIK_ENTRY), "dam_measurements", "m-new"),
      draftMeasurement(NASHIK_ENTRY)
    )
  );
});

test("Entry officer cannot create a verified or published record", async () => {
  await assertFails(
    setDoc(doc(db(PUNE_ENTRY), "dam_measurements", "m-new"), {
      ...draftMeasurement(PUNE_ENTRY),
      verificationStatus: "verified",
      publicationStatus: "published",
    })
  );
});

test("Entry officer cannot delete dams", async () => {
  await assertFails(deleteDoc(doc(db(PUNE_ENTRY), "dams", "dam-1")));
});

test("Scoped official can query measurements filtered to their scope", async () => {
  const s = db(PUNE_APPROVER);
  await assertSucceeds(
    getDocs(
      query(
        collection(s, "dam_measurements"),
        where("scopeId", "==", "Pune"),
        where("damId", "==", "dam-1")
      )
    )
  );
});

test("Scoped official cannot query measurements without a scope filter", async () => {
  await assertFails(
    getDocs(
      query(
        collection(db(PUNE_APPROVER), "dam_measurements"),
        where("damId", "==", "dam-1")
      )
    )
  );
});

test("District administrator can manage schedules in their scope", async () => {
  await assertSucceeds(
    setDoc(
      doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-new"),
      newSchedule(PUNE_DISTRICT)
    )
  );
});

// ------------------------------------------------------------------
// Public access
// ------------------------------------------------------------------

test("The public can read only published, verified measurements", async () => {
  const s = db(null);
  await assertSucceeds(getDoc(doc(s, "dam_measurements", "m-published")));
  await assertFails(getDoc(doc(s, "dam_measurements", "m-draft")));
});

test("The public cannot read unpublished dams", async () => {
  await assertFails(getDoc(doc(db(null), "dams", "dam-1")));
});

// ------------------------------------------------------------------
// Water schedules
// ------------------------------------------------------------------

test("A new schedule must start as a draft", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-new"),
      newSchedule(PUNE_DISTRICT, "Pune", { publicationStatus: "published" })
    )
  );
});

test("A schedule cannot end before it starts", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-new"),
      newSchedule(PUNE_DISTRICT, "Pune", {
        effectiveTo: Timestamp.fromDate(new Date("2026-11-01")),
      })
    )
  );
});

test("A schedule needs an official source", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-new"),
      newSchedule(PUNE_DISTRICT, "Pune", { dataSource: "" })
    )
  );
});

test("A schedule cannot be recorded under another user", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-new"),
      newSchedule(PUNE_APPROVER)
    )
  );
});

test("An official can publish a draft in their scope", async () => {
  await assertSucceeds(
    updateDoc(doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-1"), {
      publicationStatus: "published",
      publishedBy: PUNE_DISTRICT,
      publishedAt: serverTimestamp(),
      updatedBy: PUNE_DISTRICT,
      updatedAt: serverTimestamp(),
    })
  );
});

test("Publishing must name the official who published", async () => {
  await assertFails(
    updateDoc(doc(db(PUNE_DISTRICT), "water_supply_schedules", "s-1"), {
      publicationStatus: "published",
      publishedBy: PERSONAL_ADMIN,
      publishedAt: serverTimestamp(),
      updatedBy: PUNE_DISTRICT,
      updatedAt: serverTimestamp(),
    })
  );
});

test("A schedule cannot move to another district", async () => {
  await assertFails(
    updateDoc(doc(db(PERSONAL_ADMIN), "water_supply_schedules", "s-1"), {
      scopeId: "Satara",
      updatedBy: PERSONAL_ADMIN,
      updatedAt: serverTimestamp(),
    })
  );
});

test("Published schedules cannot be deleted, only drafts", async () => {
  const s = db(PERSONAL_ADMIN);
  await assertFails(deleteDoc(doc(s, "water_supply_schedules", "s-published")));
  await assertSucceeds(deleteDoc(doc(s, "water_supply_schedules", "s-1")));
});

test("Citizens can list published schedules for their district", async () => {
  await assertSucceeds(
    getDocs(
      query(
        collection(db(null), "water_supply_schedules"),
        where("scopeId", "==", "Pune"),
        where("publicationStatus", "==", "published"),
        orderBy("effectiveFrom", "desc")
      )
    )
  );
});

test("Citizens cannot read draft schedules", async () => {
  await assertFails(getDoc(doc(db(null), "water_supply_schedules", "s-1")));
});

test("Scoped officials can list schedules in their scope", async () => {
  await assertSucceeds(
    getDocs(
      query(
        collection(db(PUNE_DISTRICT), "water_supply_schedules"),
        where("scopeId", "in", ["Pune"]),
        orderBy("effectiveFrom", "desc")
      )
    )
  );
});

// ------------------------------------------------------------------
// Announcements and important notices
// ------------------------------------------------------------------

test("State Administrator can draft a state-wide announcement", async () => {
  await assertSucceeds(
    setDoc(
      doc(db(STATE_ADMIN), "announcements", "a-new"),
      newUpdate(STATE_ADMIN, "Maharashtra")
    )
  );
});

test("State Administrator can list all announcements", async () => {
  await assertSucceeds(getDocs(collection(db(STATE_ADMIN), "announcements")));
});

test("District administrator cannot post state-wide", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "announcements", "a-new"),
      newUpdate(PUNE_DISTRICT, "Maharashtra")
    )
  );
});

test("District administrator can draft a notice for their district", async () => {
  await assertSucceeds(
    setDoc(
      doc(db(PUNE_DISTRICT), "announcements", "a-new"),
      newUpdate(PUNE_DISTRICT, "Pune", {
        kind: "notice",
        category: "maintenance",
        priority: "urgent",
      })
    )
  );
});

test("Personal Administrator cannot post announcements", async () => {
  await assertFails(
    setDoc(
      doc(db(PERSONAL_ADMIN), "announcements", "a-new"),
      newUpdate(PERSONAL_ADMIN, "Pune")
    )
  );
});

test("A new announcement must start as a draft", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "announcements", "a-new"),
      newUpdate(PUNE_DISTRICT, "Pune", { publicationStatus: "published" })
    )
  );
});

test("An announcement needs a message and an issuing office", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "announcements", "a-new"),
      newUpdate(PUNE_DISTRICT, "Pune", { message: "short" })
    )
  );
  await assertFails(
    setDoc(
      doc(db(PUNE_DISTRICT), "announcements", "a-new2"),
      newUpdate(PUNE_DISTRICT, "Pune", { dataSource: "" })
    )
  );
});

test("A district administrator can publish their draft", async () => {
  await assertSucceeds(
    updateDoc(doc(db(PUNE_DISTRICT), "announcements", "a-draft"), {
      publicationStatus: "published",
      publishedBy: PUNE_DISTRICT,
      publishedAt: serverTimestamp(),
      updatedBy: PUNE_DISTRICT,
      updatedAt: serverTimestamp(),
    })
  );
});

test("Published announcements cannot be deleted", async () => {
  await assertFails(
    deleteDoc(doc(db(STATE_ADMIN), "announcements", "a-published"))
  );
  await assertSucceeds(deleteDoc(doc(db(PUNE_DISTRICT), "announcements", "a-draft")));
});

test("Citizens can list published updates for their district and state-wide", async () => {
  await assertSucceeds(
    getDocs(
      query(
        collection(db(null), "announcements"),
        where("scopeId", "in", ["Maharashtra", "Pune"]),
        where("publicationStatus", "==", "published"),
        orderBy("publishedAt", "desc")
      )
    )
  );
});

test("Citizens cannot read draft announcements", async () => {
  await assertFails(getDoc(doc(db(null), "announcements", "a-draft")));
});

// ------------------------------------------------------------------
// Dam publication
// ------------------------------------------------------------------

test("Personal Administrator can verify and publish a dam", async () => {
  await assertSucceeds(
    updateDoc(doc(db(PERSONAL_ADMIN), "dams", "dam-1"), {
      publicationStatus: "published",
      verificationStatus: "verified",
      lastVerifiedAt: serverTimestamp(),
    })
  );
});

test("A scoped dam official cannot publish a dam", async () => {
  await assertFails(
    updateDoc(doc(db(PUNE_DAM_AUTHORITY), "dams", "dam-1"), {
      publicationStatus: "published",
    })
  );
});

test("A scoped dam official can still edit dam details", async () => {
  await assertSucceeds(
    updateDoc(doc(db(PUNE_DAM_AUTHORITY), "dams", "dam-1"), {
      river: "Mula",
    })
  );
});

test("A scoped dam official cannot create an already published dam", async () => {
  await assertFails(
    setDoc(doc(db(PUNE_DAM_AUTHORITY), "dams", "dam-new"), {
      damName: "New",
      scopeId: "Pune",
      publicationStatus: "published",
    })
  );
});

test("Citizens can list published dams", async () => {
  await assertSucceeds(
    getDocs(
      query(
        collection(db(null), "dams"),
        where("publicationStatus", "==", "published")
      )
    )
  );
});

// ------------------------------------------------------------------
// Measurement review workflow (verify, reject, publish)
// ------------------------------------------------------------------

function auditEntry(uid, measurementId, action, scopeId = "Pune", reason = null) {
  return {
    entityType: "dam_measurement",
    entityId: measurementId,
    action,
    performedBy: uid,
    scopeId,
    reason,
    createdAt: serverTimestamp(),
  };
}

function verifyBatch(uid, measurementId, scopeId = "Pune", withAudit = true) {
  const s = db(uid);
  const batch = writeBatch(s);
  batch.update(doc(s, "dam_measurements", measurementId), {
    verificationStatus: "verified",
    publicationStatus: "pending_publication",
    verifiedBy: uid,
    verifiedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  if (withAudit) {
    batch.set(
      doc(s, "audit_logs", `${measurementId}_measurement_verified`),
      auditEntry(uid, measurementId, "measurement_verified", scopeId)
    );
  }
  return batch.commit();
}

function rejectBatch(uid, measurementId, reason) {
  const s = db(uid);
  const batch = writeBatch(s);
  batch.update(doc(s, "dam_measurements", measurementId), {
    verificationStatus: "rejected",
    publicationStatus: "rejected",
    rejectionReason: reason,
    rejectedBy: uid,
    rejectedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  batch.set(
    doc(s, "audit_logs", `${measurementId}_measurement_rejected`),
    auditEntry(uid, measurementId, "measurement_rejected", "Pune", reason)
  );
  return batch.commit();
}

function publishBatch(uid, measurementId) {
  const s = db(uid);
  const batch = writeBatch(s);
  batch.update(doc(s, "dam_measurements", measurementId), {
    publicationStatus: "published",
    publishedBy: uid,
    publishedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  batch.set(
    doc(s, "audit_logs", `${measurementId}_measurement_published`),
    auditEntry(uid, measurementId, "measurement_published")
  );
  return batch.commit();
}

test("An approving officer can verify a draft with its audit entry", async () => {
  await assertSucceeds(verifyBatch(PUNE_APPROVER, "m-draft"));
});

test("The Personal Administrator can verify another official's draft", async () => {
  await assertSucceeds(verifyBatch(PERSONAL_ADMIN, "m-draft"));
});

test("Verification without an audit entry is refused", async () => {
  await assertFails(verifyBatch(PUNE_APPROVER, "m-draft", "Pune", false));
});

test("Nobody can verify a measurement they recorded", async () => {
  await assertFails(verifyBatch(PERSONAL_ADMIN, "m-own"));
});

test("The State Administrator cannot verify measurements", async () => {
  await assertFails(verifyBatch(STATE_ADMIN, "m-draft"));
});

test("An approving officer cannot verify outside their jurisdiction", async () => {
  await assertFails(verifyBatch(PUNE_APPROVER, "m-nashik", "Nashik"));
});

test("An entry officer cannot verify", async () => {
  await assertFails(verifyBatch(PUNE_DAM_AUTHORITY, "m-draft"));
});

test("A draft can be rejected with a reason and audit entry", async () => {
  await assertSucceeds(
    rejectBatch(PUNE_APPROVER, "m-draft", "Reading does not match gauge")
  );
});

test("A rejection needs a reason of at least 5 characters", async () => {
  await assertFails(rejectBatch(PUNE_APPROVER, "m-draft", "bad"));
});

test("The Personal Administrator can publish a verified measurement", async () => {
  await assertSucceeds(publishBatch(PERSONAL_ADMIN, "m-verified"));
});

test("An approving officer cannot publish", async () => {
  await assertFails(publishBatch(PUNE_APPROVER, "m-verified"));
});

test("A draft cannot be published before verification", async () => {
  await assertFails(publishBatch(PERSONAL_ADMIN, "m-draft"));
});

test("An audit entry cannot be written on its own", async () => {
  await assertFails(
    setDoc(
      doc(db(PUNE_APPROVER), "audit_logs", "m-draft_measurement_verified"),
      auditEntry(PUNE_APPROVER, "m-draft", "measurement_verified")
    )
  );
});

test("An audit entry cannot name another official", async () => {
  const s = db(PUNE_APPROVER);
  const batch = writeBatch(s);
  batch.update(doc(s, "dam_measurements", "m-draft"), {
    verificationStatus: "verified",
    publicationStatus: "pending_publication",
    verifiedBy: PUNE_APPROVER,
    verifiedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  batch.set(
    doc(s, "audit_logs", "m-draft_measurement_verified"),
    auditEntry(PERSONAL_ADMIN, "m-draft", "measurement_verified")
  );
  await assertFails(batch.commit());
});

test("Audit entries cannot be edited or deleted", async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "audit_logs", "x"), { action: "a" });
  });
  await assertFails(
    updateDoc(doc(db(PERSONAL_ADMIN), "audit_logs", "x"), { action: "b" })
  );
  await assertFails(deleteDoc(doc(db(STATE_ADMIN), "audit_logs", "x")));
});
