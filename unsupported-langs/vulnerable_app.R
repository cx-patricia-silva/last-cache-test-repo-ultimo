library(DBI)
library(RSQLite)

# VULN: Hardcoded credentials
db_password <- "SuperSecretP@ssw0rd123"
api_key <- "TESTKEY_51Hc9f3aBcDeFgHiJkLmNoPqRsT"

# VULN: SQL Injection - string concatenation into query
find_user <- function(username) {
  con <- dbConnect(RSQLite::SQLite(), "app.db")
  query <- paste0("SELECT * FROM users WHERE username = '", username, "'")
  result <- dbGetQuery(con, query)
  dbDisconnect(con)
  return(result)
}

# VULN: OS Command Injection
ping_host <- function(host) {
  cmd <- paste("ping -c 4", host)
  system(cmd)
}

# VULN: Insecure deserialization of untrusted data
load_session <- function(serialized_blob) {
  session <- unserialize(serialized_blob)
  return(session)
}

# VULN: Arbitrary code execution via eval(parse())
run_user_expression <- function(expr_string) {
  result <- eval(parse(text = expr_string))
  return(result)
}

# VULN: Path Traversal
read_uploaded_file <- function(filename) {
  path <- file.path("/var/app/uploads", filename)
  readLines(path)
}

# VULN: Insecure temp file handling (predictable name, no O_EXCL)
write_temp_report <- function(content) {
  temp_path <- paste0("/tmp/report_", Sys.getpid(), ".txt")
  writeLines(content, temp_path)
  return(temp_path)
}
