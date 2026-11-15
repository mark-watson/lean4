-- lean --run Gemini.lean   (needs curl + GOOGLE_API_KEY)
import Lean.Data.Json
open Lean (Json)

def run (cmd : String) (args : Array String) : IO String := do
  let out ← IO.Process.output { cmd, args }
  if out.exitCode != 0 then
    throw (IO.userError s!"{cmd} failed: {out.stderr}")
  return out.stdout

def extractText (raw : String) : Except String String := do
  let json ← Json.parse raw
  let candidate ← (← json.getObjVal? "candidates").getArrVal? 0
  let content ← candidate.getObjVal? "content"
  let part ← (← content.getObjVal? "parts").getArrVal? 0
  (← part.getObjVal? "text").getStr?

def gemini (prompt : String)
    (model : String := "gemini-3.5-flash-lite") : IO String := do
  let some key ← IO.getEnv "GOOGLE_API_KEY"
    | throw (IO.userError "GOOGLE_API_KEY is not set")
  let base := "https://generativelanguage.googleapis.com/v1beta/models/"
  let url := s!"{base}{model}:generateContent"
  let parts := Json.arr #[Json.mkObj [("text", prompt)]]
  let body := Json.mkObj [
    ("contents", Json.arr #[Json.mkObj [("parts", parts)]])]
  let raw ← run "curl" #["-sS", url,
    "-H", "Content-Type: application/json",
    "-H", s!"x-goog-api-key: {key}",
    "-d", body.compress]
  match extractText raw with
  | .ok text => return text
  | .error err => throw (IO.userError s!"{err}\nResponse: {raw}")

def main : IO Unit := do
  IO.println (← gemini "what is 1 + 10?")
