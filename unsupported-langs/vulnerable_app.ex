defmodule VulnerableApp do
  # VULN: Hardcoded credentials
  @db_password "SuperSecretP@ssw0rd123"
  @api_key "TESTKEY_51Hc9f3aBcDeFgHiJkLmNoPqRsT"

  # VULN: SQL Injection - raw fragment built via string interpolation
  def find_user(repo, username) do
    query = "SELECT * FROM users WHERE username = '#{username}'"
    Ecto.Adapters.SQL.query(repo, query, [])
  end

  # VULN: OS Command Injection - shell interpolation
  def ping_host(host) do
    System.cmd("sh", ["-c", "ping -c 4 #{host}"])
  end

  # VULN: Insecure deserialization of untrusted data
  # :safe option intentionally omitted, allowing atom/function reconstruction
  def load_session(binary_blob) do
    :erlang.binary_to_term(binary_blob)
  end

  # VULN: Atom exhaustion / DoS - unbounded dynamic atom creation from user input
  def to_role_atom(user_supplied_role) do
    String.to_atom(user_supplied_role)
  end

  # VULN: Path Traversal
  def read_uploaded_file(filename) do
    path = Path.join("/var/app/uploads", filename)
    File.read!(path)
  end

  # VULN: Code injection via Code.eval_string on user-controlled input
  def run_user_expression(expr_string) do
    {result, _binding} = Code.eval_string(expr_string)
    result
  end
end
