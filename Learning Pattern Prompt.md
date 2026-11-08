# Learning Pattern Prompt — Current Project Implementation

Act as an expert Godot 4 developer and game systems architect. Update the existing Mandarin vocabulary game project to support a mobile-friendly, vertically scrollable stage map and stage-based vocabulary selection. This prompt targets the current Godot project; do not create a disconnected standalone demo or duplicate systems that already exist.

## Before implementation

1. Inspect the current project scenes, scripts, assets, autoloads, and vocabulary CSV before editing. Reuse the current Play page/map and navigation bar. Do not replace the navigation bar or add another fixed navigation overlay; the current app navigation already works.
2. Use the current CSV only as the temporary vocabulary source and to understand its columns. I will provide an updated CSV with the final categories later. Do not invent final category names or permanently hard-code category mappings before that file is provided. Read the replacement CSV when I provide it.
3. Keep artwork provisional until I provide the final map/button assets. Reuse assets already in the project where appropriate, and use clearly named `_placeholder` assets only when a new visual placeholder is needed.
4. Work with the project's actual scene and script names. Do not assume a separate `SagaMap.gd` or create a second map if the current Play page already owns the map UI.

## Progress and saving

- `Global` is the single source of truth for campaign progress, vocabulary learning, cleared stages, scores, and unlocked power-ups. It already saves progress locally using `ConfigFile` under `user://`.
- `DatabaseManager` handles Firebase authentication and Firestore cloud synchronization for signed-in accounts. Keep account progress saved locally and synchronized to Firebase. Guest progress is local-only and must not be sent to Firebase.
- Do not treat `DatabaseManager` as the local progress store or `Global` as the Firebase client. Keep their responsibilities separate and have `DatabaseManager` synchronize data owned by `Global`.
- Preserve existing saves and migrate fields safely if progression fields need to change.
- The player's highest-cleared-stage value means the highest stage they have actually completed. Clearing stage N marks N completed and makes stage N+1 accessible; unlocking N+1 does not mean N+1 has been cleared. Keep these two concepts distinct in the state and UI. Stage 1 is available at the start.
- A stage counts as cleared when the player defeats the stage's enemies and completes the battle, even if some answers were wrong, provided the player did not lose to the enemy. Do not mark a stage cleared merely because it was entered or its vocabulary was studied.

## Existing Play page and stage map

- Integrate the map into the existing Play page and retain the current app navigation and established flow.
- The map is a mobile-friendly portrait layout with a vertical `ScrollContainer`, map background, and 20 stage buttons positioned along the map path. Disable horizontal scrolling.
- Keep stage button assets configurable because I will provide the final per-state assets later. Each button may have separate locked, available/current, normal-completed, and boss-completed artwork. Do not guess filenames that are not present.
- Stage buttons must reflect completion and access correctly: completed stages use their completed state, the next accessible stage is playable, and future stages remain locked until the preceding stage is cleared. Support boss-specific completed visuals when the corresponding asset is supplied.
- Tapping an accessible stage should retain the existing choice flow: offer the player a choice to learn its vocabulary first or enter the battle. Reuse the current campfire and battle panels/scenes and pass the selected stage and its vocabulary through the existing project flow.
- Do not add the proposed extra fixed Play/Menus/Settings buttons. The current navigation buttons already serve that role.

## Curriculum and vocabulary rules

- Each regular stage is assigned one vocabulary category. The final category names and stage-to-category assignments will come from the updated CSV and my later instructions.
- Some individual categories may contain fewer words than the combat question demand. Do not fill a regular stage's pool with words from unrelated categories. Reuse/reshuffle that stage's own category words as needed by the existing battle question loop.
- Boss battles may combine categories only within their own world grouping. Do not pull categories from the preceding world into a boss pool.
- Provisional boss-pool interpretation to confirm when the updated CSV is provided: a world-ending boss uses the categories assigned to that world's stages (for example, Stages 1–3 for the first world, 4–6 for the second, and 7–9 for the third), with no more than two questions from any one category. Stage 20 is the final mixed-review boss and may draw from all campaign categories, with no more than two questions from any one category.
- The phrase “combine two categories from the two stages before the boss” may instead mean only the categories from the two immediately preceding stages, excluding the boss stage's own category. Do not silently choose between these interpretations: keep the curriculum configuration flexible and ask me to confirm the exact boss-pool rule before finalizing category assignments.
- Preserve the intended combat loop of two grunt encounters and a boss encounter where the current battle design uses one. Aim for at least 12 distinct vocabulary entries in each stage pool when the assigned categories contain enough words. If the assigned pool is smaller, use the existing repeat/reshuffle behavior rather than importing unrelated words. Do not claim there are 136 words unless the replacement CSV confirms that count.

## Stage selection and combat handoff

- Connect each accessible stage button to the existing stage-selection handler or an equivalent handler in the current project.
- On selection, filter the current vocabulary data using the configured category/topic rules for that stage. For a boss, apply only the confirmed same-world boss-pool rule; Stage 20 uses the final mixed-review rule above.
- Pass the chosen stage number and its vocabulary pool to the existing combat flow. Log the selected stage and number of distinct vocabulary entries loaded to the console for development diagnostics.
- Handle missing/empty category matches clearly. Do not silently substitute unrelated vocabulary; report the missing mapping/data and allow it to be corrected when the updated CSV is supplied.

## Deliverable

Implement the agreed changes directly in the existing Godot project, preserving the current UI structure and navigation wherever possible. Summarize which existing files/scenes changed, explain any assumptions or CSV-dependent items left configurable, and report any project errors encountered. Do not make unrelated design changes.

