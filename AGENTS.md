# AGENTS.md — AI Coding Agent Instructions

This file provides workspace context, conventions, and guardrails for any AI coding assistant working in the **SupplyCloset** repository.

---

## 1. Quick Orientation

- **Product:** **SupplyCloset** (`supplycloset.app`) is an AR supply-finding game for hospital nurses. Nurses tag, confirm and find supplies in real rooms.
- **Owner:** Texas AI Consulting, LLC (SDVOSB).
- **Nurse access:** SupplyCloset is always free for nurses. Revenue must come from other payers. Institutional plans and partnerships are options to validate.
- **Authoritative Trackers:**
  - [`HANDOFF.md`](HANDOFF.md) — Latest session handoff, current phone test state, and immediate next tasks.
  - [`ROADMAP.md`](ROADMAP.md) — Current work, planned post-MVP improvements and production-optional wishlist ideas.
  - [`DECISIONS.md`](DECISIONS.md) — Single source of truth when older docs (`prd.md`, `tech-architecture.md`) differ from newer decisions.
  - [`USER.md`](USER.md) — Simple phone setup, USB connection, and room-mapping guide for the user's test device (**Moto G Stylus 5G - 2024**).
  - [`CHANGELOG.md`](CHANGELOG.md) — Chronological history of changes.

### Who we design for and why they play

Design for women ages 25–35 who work as bedside nurses. Think especially of a new hire, travel nurse or float nurse on an unfamiliar floor. A shelf and bin that a regular knows by heart can save a teammate a trip asking around. In an emergency such as chest tube placement, finding a rarely used supply quickly gives the nurse more time with the patient.

Gamification is central to the product and business. **The player's goal is to earn ownership of a supply closet in the game.** Make it enjoyable to tag a real location, confirm a bin, or fill a teammate's supply bounty. Show the target, the result and progress toward ownership. Keep AR prominent and shelf/bin directions easy to reach, including during urgent lookups.

The existing Room Captain title rewards the room's top tagger and unlocks hints. Build on it for ownership and the ability to rename the room in the app. XP exists today. Additional points, owner-placed AR decorations, and procedure links to videos or general guidelines are roadmap items. Check their priority before implementing them.

---

## 2. Shared Skills (`skills/`)

Before modifying code, backend rules, or project docs, read the relevant agent-agnostic skill in [`skills/`](skills/README.md):

| Task Area | Skill File |
| :--- | :--- |
| **Flutter UI, Barcode, AR, Providers** | [`skills/flutter-supply-dev/SKILL.md`](skills/flutter-supply-dev/SKILL.md) |
| **Firestore Rules & Cloud Functions** | [`skills/firebase-backend-rules/SKILL.md`](skills/firebase-backend-rules/SKILL.md) |
| **Roadmap, Decisions & Docs Sync** | [`skills/docs-and-roadmap-sync/SKILL.md`](skills/docs-and-roadmap-sync/SKILL.md) |

---

## 3. Workspace Layout & Scratch Directory

- **`supply-closet/`** — Flutter mobile app (`lib/`, `test/`, `assets/data/`) and Firebase backend (`firebase/firestore.rules`, `firebase/functions/`). SupplyCloset owns Firestore rules on `gen-lang-client-0675309660`; see guardrail 6 for Auth-sharing notes.
- **`skills/`** — Shared AI-agent-agnostic skill instructions.
- **`reviews/`** — Deep-dive research and architecture reviews (e.g., [`reviews/2026-10-21-spatial-product-research.md`](reviews/2026-10-21-spatial-product-research.md)).
- **`.tmp/`** — Git-ignored scratch directory at the repository root. **Always place temporary files, scratch scripts, or test outputs inside `.tmp/`** rather than cluttering the root or app folders.
- **No Graphify:** Do not run or generate `graphify-out/` artifacts in this project.

---

## 4. Essential Verification Commands

Run these checks after modifying Dart or Cloud Functions code:

```powershell
# Flutter static analysis and unit tests (run from supply-closet/)
cd supply-closet
flutter analyze --no-pub
flutter test --no-pub

# Firebase Cloud Functions lint (run from repo root)
npm --prefix supply-closet/firebase/functions run lint
```

### Pushing Software to the User's Connected Phone (Moto G Stylus 5G - 2024)

When the user connects their **Moto G Stylus 5G (2024)** (device ID `ZY22KP4X7C`) via USB and asks to push/install the app:

```powershell
# 1. Verify the phone is connected and authorized
& "C:\Users\Eliud\development\android-sdk\platform-tools\adb.exe" devices -l

# 2. Build the debug APK (from supply-closet/)
cd supply-closet
flutter build apk --debug

# 3. Install and launch directly on the Moto G Stylus 5G (2024)
& "C:\Users\Eliud\development\android-sdk\platform-tools\adb.exe" -s ZY22KP4X7C install -r "e:\PROJECTS\SupplyCloset\supply-closet\build\app\outputs\flutter-apk\app-debug.apk"
& "C:\Users\Eliud\development\android-sdk\platform-tools\adb.exe" -s ZY22KP4X7C shell am start -n app.supplycloset/.MainActivity
```

---

## 5. Non-Negotiable Guardrails

1. **Zero PHI & On-Device Camera Privacy (`DEC-002`):**
   - Never collect patient information.
   - Camera frames (barcode scanning, AR tracking) must stay strictly on-device and never be uploaded to Firebase or external servers.
2. **Server-Verified Gamification & Concurrency (`DEC-006`):**
   - Never write `xp`, `level`, `badges`, or `role` directly from the Flutter client. All XP goes through the `awardXp` Cloud Function with `supplyId` and `roomId`.
   - Every update to an existing supply document (`tagSupply()`, `reportNotFound()`) must run inside a Firestore transaction and increment `version` by `+1`.
3. **Clinical UX & Text Fallback (`DEC-007`):**
   - Touch targets must be at least **48×48 dp** (glove-friendly) with high-contrast colors for fluorescent supply rooms.
   - Always display plain **Shelf + Bin** text directions so a nurse is never blocked if AR is unavailable or uncalibrated.
4. **Documentation & Roadmap Style:**
   - Use plain language in roadmap tables. Mark completed work 🟢, required MVP or current-track work 🔴, planned post-MVP improvements 🟡, and future wishlist ideas optional for production 🔵.
5. **Secrets Protection:**
   - Never commit `.env`, `google-services.json`, `GoogleService-Info.plist`, or service account keys.
6. **Firebase Project Ownership (`gen-lang-client-0675309660`):**
   - On 2026-11-23, 3DPrintPosters / 3DPrintYou migrated to its own dedicated Firebase project (`app-3dprintyou`), so SupplyCloset again owns `supply-closet/firebase/firestore.rules` and deploys Firestore rules directly from `supply-closet/firebase/` (`firebase deploy --only firestore:rules --project gen-lang-client-0675309660`).
   - `gen-lang-client-0675309660` still shares Firebase Auth with the Texas AI Consulting website admin sign-in (`E:\PROJECTS\TexasAI Landing Page`, Auth only), so deleting or disabling Firebase Auth users can affect that app.
   - Always deploy with explicit `--only` targets (`--only firestore:rules`, `--only firestore:indexes`, `--only functions`) and never pass `--force` on indexes. Keep this repo's Functions codebase name `default`.
