import requests
import time
import json

def get_detailed_stats(username):
    url = "https://leetcode.com/graphql"
    query = """
    query userProfileCalendar($username: String!) {
      matchedUser(username: $username) {
        userCalendar {
          submissionCalendar
          totalActiveDays
        }
        submitStats {
          totalSubmissionNum {
            difficulty
            count
            submissions
          }
        }
      }
    }
    """
    
    response = requests.post(url, json={'query': query, 'variables': {"username": username}})
    data = response.json()['data']['matchedUser']
    
    # 1. Total Submissions (Lifetime)
    total_stats = data['submitStats']['totalSubmissionNum'][0] # 'All' difficulty
    print(f"--- Lifetime Stats ---")
    print(f"Total Submissions: {total_stats['submissions']}")
    print(f"Total Active Days: {data['userCalendar']['totalActiveDays']}")
    
    # 2. Parse the Calendar for "Today" and "Last Week"
    # The calendar is a JSON string: {"timestamp": count, "timestamp": count}
    calendar = json.loads(data['userCalendar']['submissionCalendar'])
    
    now = time.time()
    seconds_in_day = 86400
    
    today_ts = str(int(now // seconds_in_day * seconds_in_day))
    last_week_ts = now - (7 * seconds_in_day)
    
    subs_today = calendar.get(today_ts, 0)
    subs_last_week = sum(count for ts, count in calendar.items() if int(ts) >= last_week_ts)

    print(f"\n--- Recent Activity ---")
    print(f"Submissions Today: {subs_today}")
    print(f"Submissions (Last 7 Days): {subs_last_week}")

get_detailed_stats("dhivyesh23")