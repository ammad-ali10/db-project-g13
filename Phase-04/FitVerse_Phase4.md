# FitVerse | Phase 4: ERD and design justification
**Group 13 — Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)**

**Repository:** https://github.com/ammad-ali10/db-project-g13/ | **DBMS:** PostgreSQL 16

## Diagram
The attached editable Graphviz source and PNG/PDF show all 15 relations, 20 foreign keys, primary and alternate keys and endpoint cardinalities. A question mark denotes an optional column. UQ labels denote participation in a unique constraint; the user/date pairs and user/exercise pair are composite unique keys, as listed in the Phase 5 relational mapping. Physical (currently enforced) endpoints are shown; conditional minimum participation is stated below.

- Activity is a supertype. RunDetails and FootballStats have activity_id as both PK and FK, establishing at most one subtype row per parent. They are disjoint by sport, validated in Phase 6 and enforced for writes in Phase 8. Gym activities have dependent WorkoutSets; their identifying key is (activity_id,set_number).
- TeamMembers and CompetitionEntries are associative entities. Users and teams/competitions are many-to-many.
- Exercises has a recursive optional parent; multi-node cycles are not allowed.
- The metric lookup and fixed-route relation are new in this revision. They prevent conflicting ranking directions and incomparable fastest-route distances.

## Three design decisions and alternatives
| Decision | Rejected alternative | Reason |
|---|---|---|
| Shared Activities supertype with subtype/detail relations | Single wide table with dozens of nullable sport-specific columns; separate unrelated activity tables | Shared history query and explicit specialization while avoiding sparse columns |
| Separate CompetitionMetrics catalog and route reference | Repeating sport and direction in each competition; ranking finish times across arbitrary routes | Removes transitive dependency; one route makes raw finishing times comparable |
| Weak WorkoutSets and associative roster/entry tables | Repeating sets or member arrays; global set ID without local uniqueness | Atomic rows, local identity, actual M:N relationships and referential integrity |

**Participation caveat:** the physical diagram allows a parent activity without a child while a multi-table insert is in progress. At final commit the domain requires the correct subtype, a gym set for GYM, and captain membership. Those multi-row rules are Phase 8 work; current seed data is separately checked.

**Files:** FitVerse_ERD_v5.dot (editable source), FitVerse_ERD_v5.png (preview), FitVerse_ERD_v5.pdf (zoomable). The vector diagram is appended to this report.
