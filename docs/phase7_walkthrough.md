# Phase VII Walkthrough: documentation and innovation

**Built:** README, `innovation/`, `docs/pipeline/pipeline_spec.md`, presentation, `docs/demo_script.md`.

## Likely defence questions
**Can the app avoid the triggers?** No. It only calls procedures, and its accounts have no table privileges.

**Where are the passwords?** In `.env`, which Git ignores. `.env.example` has placeholders.

**Where is COMMIT?** In `call()` in `app.py`. The app is the calling program. On an error it rolls back.

**What is thin mode?** python-oracledb talks directly to the database, without an Oracle client.

**Is the dashboard live?** Yes. Each page reads the PDB again. Record a session and the numbers change.

**Why three accounts and not one?** Each has only what it needs. The audit log also shows who did what.
