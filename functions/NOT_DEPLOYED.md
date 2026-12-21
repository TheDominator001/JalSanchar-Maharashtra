# Cloud Functions are not deployed

The Firebase project runs on the free Spark plan, which cannot host Cloud
Functions. Measurement verification, rejection and publication now run from
the app (`lib/features/admin/data/services/measurement_workflow_service.dart`)
and are enforced by `firestore.rules`, which require a matching entry in
`audit_logs` written in the same transaction.

Do not run `firebase deploy` without `--only firestore:rules,firestore:indexes`
unless the project has moved to the Blaze plan and this code has been
reviewed again.
