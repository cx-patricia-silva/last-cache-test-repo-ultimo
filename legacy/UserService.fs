module UserService

open System
open System.Data.SqlClient
open System.Diagnostics
open System.IO

// SAST finding candidate: SQL Injection (string concatenation into query)
let getUserByName (name: string) =
    let conn = new SqlConnection("Server=localhost;Database=app;Trusted_Connection=True;")
    let query = "SELECT * FROM Users WHERE UserName = '" + name + "'"
    let cmd = new SqlCommand(query, conn)
    conn.Open()
    cmd.ExecuteReader()

// SAST finding candidate: hardcoded credentials / secret
let dbPassword = "SuperSecretP@ssw0rd123"
let apiKey = "sk_live_4242424242424242"

// SAST finding candidate: OS command injection
let runDiagnostics (userInput: string) =
    let psi = ProcessStartInfo("cmd.exe", "/c " + userInput)
    psi.UseShellExecute <- false
    Process.Start(psi) |> ignore

// SAST finding candidate: path traversal
let readUserFile (fileName: string) =
    let basePath = "/var/app/uploads/"
    File.ReadAllText(basePath + fileName)

// SAST finding candidate: insecure randomness used for a token
let generateToken () =
    let rnd = Random()
    rnd.Next(100000, 999999).ToString()
