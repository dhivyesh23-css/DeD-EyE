import json
import random
import re
from datetime import datetime, timedelta
from groq import Groq
import firebase_admin
from firebase_admin import credentials, firestore

# ---------- CONFIG ----------
GROQ_API_KEY = ""
FIREBASE_CRED_PATH = "serviceAccountKey.json"

NUM_GROUPS = int(input("Enter number of groups: "))
EXTRA_USERS = int(input("Enter number of users with no group: "))

groq_client = Groq(api_key=GROQ_API_KEY)

# ---------- FIREBASE INIT ----------
cred = credentials.Certificate(FIREBASE_CRED_PATH)

try:
    firebase_admin.get_app()
except:
    firebase_admin.initialize_app(cred)

db = firestore.client()

# ---------- JSON FIX ----------
def extract_json_array(text):
    matches = re.findall(r'\[\s*{.*?}\s*\]', text, re.DOTALL)
    if not matches:
        raise ValueError("No valid JSON array found")
    return matches[0]

# ---------- HELPERS ----------
def random_date():
    start = datetime.now() - timedelta(days=365)
    return (start + timedelta(days=random.randint(0, 365))).isoformat()

def random_name():
    return random.choice([
        "Code Titans", "Alpha Warriors", "Night Hackers",
        "Early Birds", "Fitness Squad", "Dream Chasers",
        "Logic Legends", "Peak Performers"
    ])

def random_desc(name):
    return f"{name} is focused on growth, discipline, and consistency."

def random_image(seed):
    return f"https://api.dicebear.com/7.x/shapes/svg?seed={seed}"

def assign_league(score):
    if score < 50: return "Bronze"
    elif score < 60: return "Silver"
    elif score < 70: return "Gold"
    elif score < 85: return "Platinum"
    else: return "Diamond"

# ---------- GENERATE USERS ----------
def generate_users(count, start_id):
    prompt = f"""
    Generate {count} users.

    STRICT:
    - Return ONLY JSON array
    - No explanation
    - No extra text

    Format:
    [
      {{
        "uid": "1",
        "name": "..."
      }}
    ]
    """

    response = groq_client.chat.completions.create(
        model="llama-3.1-8b-instant",
        messages=[{"role": "user", "content": prompt}]
    )

    raw = response.choices[0].message.content
    cleaned = raw.strip().replace("```json", "").replace("```", "")

    try:
        users = json.loads(cleaned)
    except:
        cleaned = extract_json_array(cleaned)
        users = json.loads(cleaned)

    # ---------- POST PROCESS ----------
    for i, u in enumerate(users):
        u["uid"] = str(start_id + i)

        if "name" not in u:
            u["name"] = f"User {start_id+i}"

        # Scores
        scores = {}
        for cat in ["sleep", "fitness", "code"]:
            scores[cat] = {
                "daily": random.randint(40, 100),
                "long_term": random.randint(40, 100)
            }

        scores["overall"] = {
            "daily": (scores["sleep"]["daily"] + scores["fitness"]["daily"] + scores["code"]["daily"]) // 3,
            "long_term": (scores["sleep"]["long_term"] + scores["fitness"]["long_term"] + scores["code"]["long_term"]) // 3
        }

        u["scores"] = scores

    return users

# ---------- MAIN ----------
all_users = []
groups = []
uid_counter = 1

for g in range(1, NUM_GROUPS + 1):

    size = random.randint(5, 10)
    users = generate_users(size, uid_counter)
    uid_counter += size

    member_ids = []

    for u in users:
        u["group_id"] = f"group_{g}"
        member_ids.append(u["uid"])

    def avg(cat, typ):
        return sum(u["scores"][cat][typ] for u in users) // len(users)

    group_scores = {
        "sleep": {"daily": avg("sleep", "daily"), "long_term": avg("sleep", "long_term")},
        "fitness": {"daily": avg("fitness", "daily"), "long_term": avg("fitness", "long_term")},
        "code": {"daily": avg("code", "daily"), "long_term": avg("code", "long_term")}
    }

    group_scores["overall"] = {
        "daily": (group_scores["sleep"]["daily"] + group_scores["fitness"]["daily"] + group_scores["code"]["daily"]) // 3,
        "long_term": (group_scores["sleep"]["long_term"] + group_scores["fitness"]["long_term"] + group_scores["code"]["long_term"]) // 3
    }

    owner = random.choice(member_ids)
    collaborators = random.sample(
        [m for m in member_ids if m != owner],
        k=min(len(member_ids)-1, random.randint(1, 3))
    )

    name = random_name()

    group = {
        "group_id": f"group_{g}",
        "name": name,
        "description": random_desc(name),
        "profile_pic": random_image(name),
        "banner": random_image(name + "_banner"),

        "is_private": random.choice([True, False]),
        "is_premium": random.choice([True, False]),

        "owner": owner,
        "collaborators": collaborators,

        "members": member_ids,
        "member_count": len(member_ids),

        "group_scores": group_scores,
        "league": assign_league(group_scores["overall"]["long_term"]),

        "created_at": random_date()
    }

    groups.append(group)
    all_users.extend(users)

# ---------- EXTRA USERS ----------
if EXTRA_USERS > 0:
    extra = generate_users(EXTRA_USERS, uid_counter)
    for u in extra:
        u["group_id"] = None
    all_users.extend(extra)

# ---------- DEBUG ----------
print("Users:", len(all_users))
print("Groups:", len(groups))

# ---------- FIREBASE UPLOAD ----------
try:
    print("🚀 Uploading to Firebase...")

    for user in all_users:
        db.collection("users").document(user["uid"]).set(user, merge=True)

    for group in groups:
        db.collection("groups").document(group["group_id"]).set(group)

    print("🔥 Data uploaded successfully!")

except Exception as e:
    print("❌ FIREBASE ERROR:", e)