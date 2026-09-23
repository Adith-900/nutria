import os
import re
import sqlite3

def strip_comments(sql):
    # Strip single line comments
    sql = re.sub(r'--.*$', '', sql, flags=re.MULTILINE)
    # Strip multi line comments
    sql = re.sub(r'/\*.*?\*/', '', sql, flags=re.DOTALL)
    return sql.strip()

def split_sql_statements(sql_text):
    statements = []
    current_statement = []
    in_string = False
    
    chars = list(sql_text)
    i = 0
    while i < len(chars):
        char = chars[i]
        
        if char == "'":
            in_string = not in_string
            current_statement.append(char)
        elif char == ";" and not in_string:
            statements.append("".join(current_statement))
            current_statement = []
        else:
            current_statement.append(char)
        i += 1
        
    if current_statement:
        tail = "".join(current_statement).strip()
        if tail:
            statements.append(tail)
            
    return statements

def sanitize_postgresql_to_sqlite(sql_text):
    # Strip comments first to remove comment-based quotes
    sql_clean = strip_comments(sql_text)
    
    # Split statements
    raw_statements = split_sql_statements(sql_clean)
    insert_statements = []
    
    for stmt in raw_statements:
        stmt_stripped = stmt.strip()
        if not stmt_stripped:
            continue
            
        if stmt_stripped.upper().startswith("INSERT INTO"):
            # Sanitize ARRAY['a', 'b'] to '["a", "b"]'
            def replace_array(match):
                items_str = match.group(1)
                items = [item.strip().strip("'") for item in items_str.split(",") if item.strip()]
                import json
                json_str = json.dumps(items)
                json_str_esc = json_str.replace("'", "''")
                return f"'{json_str_esc}'"
            
            stmt_stripped = re.sub(r"ARRAY\s*\[(.*?)\]", replace_array, stmt_stripped, flags=re.DOTALL)
            
            # Sanitize JSONB casting: '...'::jsonb to just '...'
            stmt_stripped = re.sub(r"'(\{.*?\})'::jsonb", r"'\1'", stmt_stripped)
            stmt_stripped = re.sub(r"'(\[.*?\])'::jsonb", r"'\1'", stmt_stripped)
            stmt_stripped = re.sub(r"'\{\}'::jsonb", r"'{}'", stmt_stripped)
            
            insert_statements.append(stmt_stripped)
            
    return insert_statements

def seed():
    schema_path = os.path.join("..", "database", "schema.sql")
    db_path = "nutridiet.db"
    
    with open(schema_path, "r", encoding="utf-8") as f:
        sql_text = f.read()
        
    inserts = sanitize_postgresql_to_sqlite(sql_text)
    print(f"Extracted {len(inserts)} insert statements.")
    
    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    
    cursor.execute("DELETE FROM disease_food_compatibility;")
    cursor.execute("DELETE FROM foods;")
    cursor.execute("DELETE FROM diseases;")
    conn.commit()
    
    success_count = 0
    fail_count = 0
    
    for idx, insert in enumerate(inserts):
        try:
            if "INSERT INTO users" in insert:
                insert = insert.replace("INSERT INTO users", "INSERT OR IGNORE INTO users")
            cursor.execute(insert)
            success_count += 1
        except Exception as e:
            print(f"Error executing statement #{idx}: {e}")
            with open(f"failed_insert_{idx}.sql", "w", encoding="utf-8") as err_f:
                err_f.write(insert)
            fail_count += 1
            
    conn.commit()
    conn.close()
    
    print(f"Seeding complete: {success_count} succeeded, {fail_count} failed.")

if __name__ == "__main__":
    seed()
