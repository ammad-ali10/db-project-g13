# FitVerse: Multi-Sport Performance, Recovery & Competition Database
## 1. Group Information
* **Group Name:** FitVerse
* **Member 1:** Muhammad Ammad Ali (`BCSF25M022`) — Primary Lead: Data Modeling & Database Architecture *(co-owns queries, testing & viva defense)*
* **Member 2:** Muhammad Kamil (`BCSF25M044`) — Primary Lead: Requirements Analysis & QA Testing *(co-owns schema, queries & viva defense)*
* **GitHub Repository:** https://github.com/ammad-ali10/db-project-g13/
* **DBMS:** PostgreSQL
* **Optional AI-Built Application Track:** No (Pure SQL / CLI end-to-end workflow and test suite; both members write, review, and defend all database designs and SQL scripts)
---
## 2. Project Title
**FitVerse: A Unified Multi-Sport Activity, Recovery, and Rule-Enforced Competition Database**
---
## 3. Problem Statement
Athletes who train across multiple disciplines—lifting weights in the gym, running outdoor routes, and playing team football—typically keep their logs scattered across phone notes, stopwatches, smartwatch screens, and group chats. Because these records are disconnected, athletes cannot see how nightly sleep stages and recovery affect their athletic performance, track personal milestones across sports, or organize fair community challenges with transparent scoring and tie handling. **FitVerse** is a relational PostgreSQL database that unifies multi-sport activity logs, standardized running routes, an exercise variation library, nightly smartwatch sleep and biometric records, team rosters, and sport-specific competitions into a single normalized system. Rather than acting as a basic activity log, the database enforces sport-specific validation rules, maintains personal records automatically, prevents overbooking in capped competitions, and generates accurate tie-aware leaderboards.
---
## 4. Stakeholders
* **Athletes (Members):** Register profiles, log gym sets, outdoor runs, and football matches, record smartwatch sleep stages and daily biometrics, join teams, enter competitions, and track personal records.
* **Team Captains & Competition Organizers:** Create squads, manage team rosters, and host sport-specific competitions with clear scoring metrics, participant caps, and registration deadlines.
* **Platform Administrator:** Maintains the master exercise variation catalog, standardized running routes, and overall data integrity.
---
## 5. Why This Topic Is Important and Unique
* **Solves Real Multi-Sport Data Fragmentation:** Brings strength training, outdoor running, team football, and smartwatch recovery logs together under one consistent athlete profile.
* **Rich, Non-Trivial Relational Structure:** Models 14 normalized entities featuring activity specialization (`Activities` generalized over `RunDetails` and `FootballStats`), a dependent weak entity (`WorkoutSets`), multiple many-to-many relationships (`TeamMembers`, `CompetitionEntries`), and a self-referencing hierarchy (`Exercises` variations).
* **Database-Enforced Fairness & Integrity:** Enforces sport eligibility, competition deadlines, roster capacity limits, sleep-stage duration checks, and automatic personal record updates directly inside PostgreSQL rather than relying on application-side checks.
* **High Analytical Value:** Enables cross-domain queries comparing sleep recovery and sleep stages against running pace, tracking strength progression across exercise families, and ranking competition participants with proper tie handling.
---
## 6. Three Sample Questions the Database Must Answer
1. **Tie-Aware Competition Leaderboards:** For any given competition (whether ranked by lowest finish time or highest weight/goals), what is the final leaderboard of participants where tied scores share the exact same rank and the subsequent rank is skipped (e.g., `1, 1, 3`)?
2. **Sleep Recovery vs. Running Performance:** How does each athlete's average running pace (`min/km`) on standardized routes compare after nights with 7 or more hours of sleep (and high deep/REM ratios) versus nights with under 6 hours of sleep?
3. **Exercise Variation Family Analytics:** Across a base exercise (such as *Bench Press*) and all of its linked variations, what is each athlete's total weight lifted, historical strength progression over time from logged sets, and current all-time personal record?
---
## 7. Initial List of Entities (14 Entities)
1. **Users** — Athlete accounts, profile details, and system roles.
2. **Teams** — Sports squads and community groups with a designated team captain.
3. **TeamMembers** — Associative entity tracking athlete memberships and join dates across teams.
4. **SleepRecords** — Nightly smartwatch sleep logs capturing bedtime, wake time, and light, deep, and REM sleep minutes (from which total sleep duration and sleep quality score are derived).
5. **DailyBiometrics** — Independent daily smartwatch health metrics including resting heart rate, daily step count, and readiness score.
6. **Routes** — Standardized outdoor running paths with fixed distance and difficulty level.
7. **Activities** — Supertype activity log capturing athlete, sport category (`GYM`, `RUN`, `FOOTBALL`), date, and session duration.
8. **RunDetails** — Subtype entity storing route reference and pace details for running activities.
9. **Exercises** — Master exercise catalog with a self-referencing relationship linking exercise variations to base movements.
10. **WorkoutSets** — Weak dependent entity recording individual gym sets (`set_number`, `reps`, `weight_kg`) within an activity.
11. **PersonalRecords** — Deliberate, trigger-maintained summary table storing each athlete's current best weight lifted per exercise for fast profile lookups.
12. **FootballStats** — Subtype entity recording team represented, goals, assists, and minutes played for football matches.
13. **Competitions** — Sport-specific challenges defining the sport category, scoring metric (e.g., fastest route time, max weight, total goals), ranking direction, registration deadline, start/end dates, and maximum participants.
14. **CompetitionEntries** — Associative entity recording athlete registrations, verified competition scores matching the challenge's metric, and submission timestamps.
---
## 8. Topic Rule Check
* **10+ Entities:** 14 normalized entities defined above.
* **Required Relationships:** Includes 1:1 specialization (`Activities` to `RunDetails` and `FootballStats`), 1:N with a dependent weak entity (`Activities` to `WorkoutSets`), M:N relationships (`TeamMembers`, `CompetitionEntries`), and a self-referencing hierarchy (`Exercises` variations).
* **Database-Enforced Rules:** 10 business rules enforced via PostgreSQL constraints, triggers, and transactions (detailed in Phase 2 and Phase 3).
* **Out of Scope:** Live GPS mapping, real-time Bluetooth watch syncing, medical diagnostics, calorie/nutrition tracking, and a web/mobile frontend.
