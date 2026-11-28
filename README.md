# SupplyCloset (`supplycloset.app`)

SupplyCloset is an AR game for hospital nurses. **The goal is to earn ownership of a supply closet** by helping teammates find what's actually on the shelves. Each time a nurse tags a bin or confirms a location, the next person on the floor has a better map.

**Always free for nurses.** The business will seek revenue from other payers. Hospital and unit services, partnerships, and supplier analytics are options to evaluate.

**Owner:** Texas AI Consulting, LLC (SDVOSB)  
**Primary Trackers:** [ROADMAP.md](ROADMAP.md) · [DECISIONS.md](DECISIONS.md) · [USER.md](USER.md) · [CHANGELOG.md](CHANGELOG.md) · [AGENTS.md](AGENTS.md)

---

## Why SupplyCloset Exists

SupplyCloset is designed for women ages 25–35 who work as bedside nurses. New hires, travel nurses and float nurses have the most to learn about an unfamiliar floor. During an emergency such as chest tube placement, even an experienced nurse may need equipment they rarely handle. The aim is less time searching and more time with patients.

### How the game helps the floor

1. **Choose a target.** Search for a supply or start with one of the 20 procedure supply checklists. Finder shows the shelf and bin. For a mapped bin on Android, start an AR hunt, confirm the doorway and follow the marker.
2. **Help the next nurse.** Tag a new location, confirm an existing bin or claim a supply bounty. These contributions earn XP and build progress on the unit leaderboard.
3. **Earn a place in the room.** Today, the room's top tagger becomes **Room Captain** and can pin hints. The ownership goal builds on that role. The first planned owner privilege is changing the room's in-app name. Additional points and the option to decorate an owned closet in AR are future features.

The business depends on nurses enjoying the game enough to contribute again when stock moves. Its value to the floor is whether another nurse can use that contribution to find a supply faster. Future procedure pages can also link to an instructional video or general guidelines alongside the supply checklist.

---

## Project Snapshot

| Area | Status | Details |
| :---: | :---: | :--- |
| **Flutter Mobile App** | 🟢 | Auth, 20 procedures, ~200 seeded supplies, quick-search + 1-tap tagging, gamification, and AR finder session built (`supply-closet/`) |
| **Firebase Backend** | 🟢 | Firestore security rules (21/21 audit fixes complete) + Cloud Functions (`lookupUdi`, `awardXp`, `decayConfidence`, `syncRecalls`) |
| **"God's Eye View" 3D Twin** | 🔴 | Next spatial milestone: 3-layer room model (Point Cloud anchors + Clickable 3D Bin Boxes + Gaussian Splat visual layer) for 1 room (30–50 items) |
| **NSF SBIR Phase I Pitch** | 🔴 | Funding strategy and Project Pitch drafted (`nsf-project-pitch-draft.md`); ready for SBA/Research.gov registration and submission |

See [ROADMAP.md](ROADMAP.md) for the complete status table.

---

## Repository Structure

```text
SupplyCloset/
├── README.md                                 # Project overview and doc index (you are here)
├── ROADMAP.md                                # Completed work, MVP priorities, post-MVP plans and wishlist
├── DECISIONS.md                              # Product, technical, GTM, and funding decision log
├── AGENTS.md                                 # Instructions and guardrails for AI coding agents
├── CHANGELOG.md                              # Release and milestone history
├── skills/                                   # Shared AI-agent-agnostic skills (SKILL.md format)
├── .tmp/                                     # Git-ignored scratch folder for temporary scripts/files
├── supply-closet/                            # Flutter mobile app & Firebase backend
│   ├── lib/                                  # Dart source (models, providers, screens, services, widgets)
│   ├── test/                                 # Flutter unit and smoke tests
│   ├── assets/data/                          # Seeded procedures (JSON) and supplies catalog (CSV)
│   ├── firebase/                             # Firestore security rules, indexes, and Cloud Functions
│   ├── README.md                             # Android device & build quickstart
│   └── SETUP.md                              # Full local + GCP/Firebase deployment guide
└── reviews/
    └── 2026-10-21-spatial-product-research.md # "God's Eye View" 3D room & AR localization research
```

---

## Documentation Index

| Document | Purpose |
| :--- | :--- |
| **[ROADMAP.md](ROADMAP.md)** | 🟢 Done · 🔴 Required/current work · 🟡 Planned after MVP · 🔵 Optional production wishlist |
| **[DECISIONS.md](DECISIONS.md)** | Authoritative log reconciling product, architecture, security, GTM, and grant decisions |
| **[USER.md](USER.md)** | Simple step-by-step phone setup & room-testing guide (**Moto G Stylus 5G - 2024**) |
| **[AGENTS.md](AGENTS.md)** | Workspace instructions, commands, and safety invariants for AI assistants |
| **[prd.md](prd.md)** | Original Product Requirements Document (user flows, personas, gamification design) |
| **[consumer-wedge-gtm.md](consumer-wedge-gtm.md)** | Free nurse adoption and revenue options with institutional and partner payers |
| **[tech-architecture.md](tech-architecture.md)** | Mobile, Firebase, and GCP system architecture |
| **[data-strategy.md](data-strategy.md)** | Cold-start solution using FDA GUDID, openFDA, procedure kits, and "Founding Tagger" mechanics |
| **[branding-brief.md](branding-brief.md)** | Brand voice, color palette, typography, and clinical UX principles (30-second & glove-friendly rules) |
| **[market-research.md](market-research.md)** | TAM/SAM/SOM sizing, competitive landscape, and vendor data monetization model |
| **[mvp-launch-recommendations-checklist.md](mvp-launch-recommendations-checklist.md)** | Pre-launch engineering & positioning checklist |
| **[reviews/2026-10-21-spatial-product-research.md](reviews/2026-10-21-spatial-product-research.md)** | Architecture plan for the one-room digital twin ("God's Eye View") and shared AR anchors |
| **[funding-strategy.md](funding-strategy.md)** | Non-dilutive SBIR/STTR funding roadmap (NSF, NIH, DoD) |
| **[nsf-project-pitch-draft.md](nsf-project-pitch-draft.md)** | Ready-to-review NSF SBIR Phase I Project Pitch |

---

## Quickstart (Development)

Full setup instructions live in [supply-closet/SETUP.md](supply-closet/SETUP.md) and [supply-closet/README.md](supply-closet/README.md).

```powershell
# 1. Run Flutter static analysis and unit tests
cd supply-closet
flutter analyze
flutter test

# 2. Lint Firebase Cloud Functions
npm --prefix firebase/functions run lint

# 3. Build a debug APK or run on a connected Android phone
flutter build apk --debug
flutter run -d <device-id>
```

---

## Privacy & Security Highlights

- **Zero PHI:** SupplyCloset never collects patient data or connects to hospital EHRs.
- **On-Device Camera Processing:** Camera frames used for barcode scanning and AR tracking stay on the phone and are never uploaded.
- **Server-Verified Gamification:** XP, levels, and badges are validated server-side via Cloud Functions (`awardXp`), and Firestore security rules enforce facility scoping and optimistic concurrency (`version` checks).
