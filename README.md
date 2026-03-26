## How It Works: DeD-EyE User Protocol

DeD-EyE completely removes the friction of manual habit logging by operating silently in the background. Here is the step-by-step user lifecycle:

1. **System Initialization (Onboarding):** Users authenticate via Email/Password or Google Sign-In. During initialization, they link their external developer identities (GitHub and LeetCode usernames), which are securely cached locally using `shared_preferences`.
2. **Squad Formation & Asymmetrical Roles:** Users either create or join a "Squad". To ensure collective survival, members take on specialized roles:
   * **Lead Technician (Code):** Focuses on daily commits and problem-solving.
   * **System Scout (Fitness):** Focuses on physical movement and health metrics.
   * **Navigator (Sleep):** Focuses on recovery and limiting late-night screen time.
3. **Passive Telemetry Sync:** Instead of asking the user "Did you code today?", the app's Dashboard automatically queries the GitHub and LeetCode GraphQL APIs. It fetches the user's contribution graphs and active days, updating their local and group scores instantly. 
4. **The Balance Matrix:** Individual performance is visualized through "Cyber Meters" and Radar Charts. If a user slips, their individual score drops, which immediately pulls down the Squad's "Overall Synergy Rating".
5. **League Ascension:** Groups are ranked globally based on their aggregate scores. Consistent squads rise through the tiers (e.g., Bronze to Alters Prime League), unlocking premium UI aesthetics and potential real-world sponsorships.

## Under the Hood: Technical Implementation

The system is built to be a robust, real time data pipeline rather than a static checklist app.

* **Frontend Engine (Flutter):**
  * **High-Fidelity UI:** Features a custom "glassmorphism" aesthetic with blurred backdrops (`BackdropFilter`) and neon accents. 
  * **Custom Data Visualization:** Utilizes `fl_chart` for dynamic bar charts and radar charts. The circular "Cyber Meters" are built entirely from scratch using Flutter's `CustomPainter` to render precise progress arcs and dashed telemetry rings without relying on heavy image assets.
  * **State Management:** Combines standard `StatefulWidget` reactive updates with `ValueListenableBuilder` for smooth, localized re-renders of the live data streams.

* **Automated Verification Engine (Dart HTTP + GraphQL):**
  * The app sends raw GraphQL queries directly to `api.github.com/graphql` and `leetcode.com/graphql`.
  * It parses the returned JSON contribution calendars, isolates the last 7 days of activity using Unix timestamp manipulation, and maps those integers directly into the visual bar charts.

* **Backend Infrastructure (Firebase):**
  * **Authentication:** Handles secure user sessions via `FirebaseAuth`.
  * **Cloud Firestore:** Manages the complex, deeply nested JSON structures of Leagues, Groups, and Users. The UI listens to these collections via `StreamBuilder` for real-time leaderboard updates without manual refreshing.

* **AI Data Simulation (Python + Groq):**
  * To simulate a massive, active player base for the global leaderboards, we built a Python sub-routine.
  * It utilizes the `Groq` API (running `llama-3.1-8b-instant`) to procedurally generate hundreds of realistic "Rival Squads", assign them randomized but mathematically plausible performance curves, and batch-upload them to Firestore via `firebase_admin`.