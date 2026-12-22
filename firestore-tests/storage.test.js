// Cloud Storage rules tests for complaint photos, videos and voice
// recordings. Runs against the local Storage and Firestore emulators with a
// demo project.

const { test, before, after, beforeEach } = require("node:test");
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");
const { doc, setDoc } = require("firebase/firestore");
const { ref, uploadBytes, getBytes, deleteObject } = require("firebase/storage");

let env;
const CITIZEN = "citizen-1";
const OTHER = "citizen-2";
const PHONE = { phone_number: "+919800000001" };

const officials = {
  "state-admin": { roles: ["state_administrator"], scopeIds: ["*"] },
  "pune-district": { roles: ["district_administrator"], scopeIds: ["Pune"] },
  "nashik-district": { roles: ["district_administrator"], scopeIds: ["Nashik"] },
  "personal-admin": { roles: ["personal_administrator"], scopeIds: ["*"] },
  "haveli-taluka": { roles: ["taluka_administrator"], scopeIds: ["Pune"], area: { type: "taluka", code: "4193", name: "Haveli" } },
  "mulshi-taluka": { roles: ["taluka_administrator"], scopeIds: ["Pune"], area: { type: "taluka", code: "4190", name: "Mulshi" } },
};

const storage = (uid, token = PHONE) =>
  uid ? env.authenticatedContext(uid, token).storage() : env.unauthenticatedContext().storage();
const bytes = (n) => new Uint8Array(n);
const filed = `complaint_media/${CITIZEN}/c-filed/0_photo.jpg`;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-jalsanchar",
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8"),
    },
    storage: {
      rules: fs.readFileSync(path.join(__dirname, "..", "storage.rules"), "utf8"),
    },
  });
});

after(async () => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [uid, data] of Object.entries(officials)) {
      await setDoc(doc(db, "official_accounts", uid), { status: "active", ...data });
    }
    await setDoc(doc(db, "complaints", "c-filed"), {
      userId: CITIZEN,
      scopeId: "Pune",
      talukaCode: "4193",
      status: "submitted",
    });
    await uploadBytes(ref(ctx.storage(), filed), bytes(10), { contentType: "image/jpeg" });
  });
});

test("A signed-in citizen uploads a photo, video or voice note for a new complaint", async () => {
  const s = storage(CITIZEN);
  await assertSucceeds(
    uploadBytes(ref(s, `complaint_media/${CITIZEN}/c-new/0_photo.jpg`), bytes(100), { contentType: "image/jpeg" })
  );
  await assertSucceeds(
    uploadBytes(ref(s, `complaint_media/${CITIZEN}/c-new/1_video.mp4`), bytes(100), { contentType: "video/mp4" })
  );
  await assertSucceeds(
    uploadBytes(ref(s, `complaint_media/${CITIZEN}/c-new/2_audio.m4a`), bytes(100), { contentType: "audio/mp4" })
  );
});

test("Uploads are refused into another citizen's folder, after filing, of the wrong type, or without phone sign-in", async () => {
  await assertFails(
    uploadBytes(ref(storage(CITIZEN), `complaint_media/${OTHER}/c-new/0_photo.jpg`), bytes(10), { contentType: "image/jpeg" })
  );
  await assertFails(
    uploadBytes(ref(storage(CITIZEN), `complaint_media/${CITIZEN}/c-filed/1_photo.jpg`), bytes(10), { contentType: "image/jpeg" })
  );
  await assertFails(
    uploadBytes(ref(storage(CITIZEN), `complaint_media/${CITIZEN}/c-new/0_photo.jpg`), bytes(10), { contentType: "text/html" })
  );
  await assertFails(
    uploadBytes(ref(storage(CITIZEN), `complaint_media/${CITIZEN}/c-new/0_script.js`), bytes(10), { contentType: "image/jpeg" })
  );
  await assertFails(
    uploadBytes(ref(storage(CITIZEN, {}), `complaint_media/${CITIZEN}/c-new/0_photo.jpg`), bytes(10), { contentType: "image/jpeg" })
  );
  await assertFails(
    uploadBytes(ref(storage(null), `complaint_media/${CITIZEN}/c-new/0_photo.jpg`), bytes(10), { contentType: "image/jpeg" })
  );
});

test("Only the citizen and officials handling the complaint can open its files", async () => {
  await assertSucceeds(getBytes(ref(storage(CITIZEN), filed)));
  await assertSucceeds(getBytes(ref(storage("state-admin", {}), filed)));
  await assertSucceeds(getBytes(ref(storage("pune-district", {}), filed)));
  await assertFails(getBytes(ref(storage("nashik-district", {}), filed)));
  await assertSucceeds(getBytes(ref(storage("haveli-taluka", {}), filed)));
  await assertFails(getBytes(ref(storage("mulshi-taluka", {}), filed)));
  await assertFails(getBytes(ref(storage("personal-admin", {}), filed)));
  await assertFails(getBytes(ref(storage(OTHER), filed)));
  await assertFails(getBytes(ref(storage(null), filed)));
});

test("Files of a filed complaint can't be deleted or replaced", async () => {
  await assertFails(deleteObject(ref(storage(CITIZEN), filed)));
  await assertFails(
    uploadBytes(ref(storage(CITIZEN), filed), bytes(10), { contentType: "image/jpeg" })
  );
});
