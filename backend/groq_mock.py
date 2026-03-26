import json
import random
import os
from groq import Groq
import firebase_admin
from firebase_admin import credentials, firestore
from main import generate_groups, assign_users_to_groups, calculate_group_scores

# ---------- CONFIG ----------
GROQ_API_KEY = ""
  # ✅ FIXED
FIREBASE_CRED_PATH = "serviceAccountKey.json"

BADGES = [
    "Bronze","Silver","Gold","Platinum","Diamond",
    "Consistency King","Night Owl","Early Bird",
    "Fitness Freak","Code Master"
]

TASK_POOL = [
    "Go to gym", "Solve LeetCode", "Sleep 8 hours",
    "Read book", "Meditate", "Drink water",
    "Walk 10k steps", "Revise notes"
]

NUM_USERS = int(input("Enter number of users: "))

# ---------- INIT ----------

groq_client = Groq(api_key=GROQ_API_KEY)

cred = credentials.Certificate(FIREBASE_CRED_PATH)
firebase_admin.initialize_app(cred)

db = firestore.client()

# ---------- PROMPT ----------

prompt = f"""
Generate {NUM_USERS} users in JSON.

Each user must have:
uid, name, description, profile_pic.

Return ONLY JSON array.
"""

# ---------- FETCH FROM GROQ ----------

response = groq_client.chat.completions.create(
    model="llama-3.1-8b-instant",
    messages=[{"role": "user", "content": prompt}]
)

raw_text = response.choices[0].message.content
cleaned = raw_text.strip().replace("```json", "").replace("```", "")

try:
    users = json.loads(cleaned)

except Exception as e:
    print("❌ JSON Error from Groq")
    print(cleaned)
    exit()

# ---------- POST PROCESS (MAIN LOGIC) ----------

for i, user in enumerate(users):

    # ✅ UID FIX
    user["uid"] = str(i + 1)

    # ✅ GROUP
    user["group_id"] = None

    # ✅ DESCRIPTION FIX
    if "description" not in user or not user["description"]:
        user["description"] = f"User {i+1} focused on self improvement and growth."

    # ✅ PROFILE PIC DEFAULT
    if "profile_pic" not in user:
        user["profile_pic"] = f"https://api.dicebear.com/7.x/initials/svg?seed=User{i+1}"

    # ---------- TODOS ----------
    todos = []
    for _ in range(random.randint(3, 6)):
        todos.append({
            "task": random.choice(TASK_POOL),
            "completed": random.choice([True, False])
        })
    user["todos"] = todos

    # ---------- SETTINGS ----------
    '''user["settings"] = {
        "setting1": random.choice([True, False]),
        "setting2": random.randint(1, 10),
        "setting3": random.choice(["low", "medium", "high"]),
        "setting4": random.choice([True, False])
    }'''
    user["settings"] = {
    "notifications_enabled": random.choice([True, False]),
    "dark_mode": random.choice([True, False]),
    "auto_sync": random.choice([True, False]),
    "reminder_enabled": random.choice([True, False])
}

    # ---------- SCORES ----------
    scores = {}

    for category in ["sleep", "fitness", "code"]:
        scores[category] = {
            "daily": random.randint(40, 100),
            "long_term": random.randint(40, 100)
        }

    daily_avg = (
        scores["sleep"]["daily"] +
        scores["fitness"]["daily"] +
        scores["code"]["daily"]
    ) // 3

    long_avg = (
        scores["sleep"]["long_term"] +
        scores["fitness"]["long_term"] +
        scores["code"]["long_term"]
    ) // 3

    scores["overall"] = {
        "daily": daily_avg,
        "long_term": long_avg
    }

    user["scores"] = scores

    # ---------- BADGE ----------
    user["badge"] = random.choice(BADGES)

# ---------- GROUP LOGIC ----------

NUM_GROUPS = int(input("Enter number of groups: "))

groups = generate_groups(NUM_GROUPS)
assign_users_to_groups(users, groups)
calculate_group_scores(groups, users)

print(f"✅ Generated {len(users)} users")

# ---------- FIREBASE UPLOAD ----------

for user in users:
    db.collection("users").document(user["uid"]).set(user)

for group in groups:
    db.collection("groups").document(group["group_id"]).set(group)

print("🔥 Data uploaded to Firebase successfully")