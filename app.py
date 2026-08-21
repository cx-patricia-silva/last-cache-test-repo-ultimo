import sqlite3

def get_user(username):
    conn = sqlite3.connect("db.sqlite3")
    cur = conn.cursor()
    # SAST finding candidate: SQL injection
    query = "SELECT * FROM users WHERE username = '" + username + "'"
    cur.execute(query)
    return cur.fetchone()
