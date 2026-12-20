# Google Play Data safety answers

**Does your app collect or share any of the required user data types?** No.

- Collected data: none
- Shared data: none
- Is all of the user data collected by your app encrypted in transit? Not applicable, no data is collected or transmitted.
- Do you provide a way for users to request that their data is deleted? Not applicable, no data is collected. (On-device profiles can be removed in the grown-up area.)

Why this is accurate: the release build has no INTERNET permission (checked in CI on every build), no analytics, ads or crash reporting libraries (checked by tools/audit/policy_check.py), and cloud backup is turned off. Names typed for a profile stay on the device and are never transmitted, so under Google's definitions they are not "collected".

# Target audience and content

- Target age groups: 5 and under, 6 to 8
- Appeals to children: yes. Designed for Families: yes
- Ads: the app contains no ads
- In-app purchases: none
- Teacher Approved: optional application after release

# Content rating questionnaire (IARC)

Category: Reference, News, or Educational. Answers: no violence, no fear, no sexuality, no gambling, no language, no controlled substances, no crude humor, no user interaction or chat, no sharing of location or personal information, no purchases. Expected rating: Everyone / PEGI 3 / USK 0.

# App access

All functionality is available without special access. The grown-up area uses a parent gate: read the written instruction and tap the three numbers it names.

# Families policy checklist

- [x] No ads, so no ad SDK certification needed
- [x] No personal information collected, no identifiers, no location
- [x] Parent gate before the grown-up area and before turning off the play limit
- [x] No links out of the app, no social features
- [x] Privacy policy link in the store listing (hosting to be confirmed)
- [x] Target API level meets Google Play's current requirement (set by Flutter 3.50)
