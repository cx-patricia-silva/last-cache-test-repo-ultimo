module VulnerableApp

open System
open System.Data.SqlClient
open System.Diagnostics
open System.Xml
open System.IO

// VULN: Hardcoded credentials
let connectionString = "Server=prod-sql.internal;Database=AppDB;User Id=sa;Password=Admin@12345;"
let apiKey = "Bearer FAKEJWT_IUzI1NiIsInR5cCI6IkpXVCJ9_notarealtoken"

// VULN: SQL Injection - string interpolation in query
let findUser (username: string) =
    use conn = new SqlConnection(connectionString)
    conn.Open()
    let query = sprintf "SELECT * FROM Users WHERE Username = '%s'" username
    use cmd = new SqlCommand(query, conn)
    cmd.ExecuteReader()

// VULN: SQL Injection - concatenation
let deleteUser (userId: string) =
    use conn = new SqlConnection(connectionString)
    conn.Open()
    let query = "DELETE FROM Users WHERE Id = " + userId
    use cmd = new SqlCommand(query, conn)
    cmd.ExecuteNonQuery() |> ignore

// VULN: Command Injection
let pingServer (host: string) =
    let psi = ProcessStartInfo("/bin/sh", sprintf "-c \"ping -c 4 %s\"" host)
    psi.RedirectStandardOutput <- true
    let proc = Process.Start(psi)
    proc.StandardOutput.ReadToEnd()

// VULN: XXE - External entity processing enabled
let parseXml (xmlString: string) =
    let settings = XmlReaderSettings()
    settings.DtdProcessing <- DtdProcessing.Parse  // XXE vulnerable
    settings.XmlResolver <- XmlUrlResolver()        // Resolves external entities
    use reader = XmlReader.Create(new IO.StringReader(xmlString), settings)
    let doc = XmlDocument()
    doc.Load(reader)
    doc

// VULN: Path Traversal
let readUploadedFile (fileName: string) =
    File.ReadAllText(Path.Combine("/var/app/uploads/", fileName))

[<EntryPoint>]
let main _ =
    printfn "Connection: %s" connectionString
    0
