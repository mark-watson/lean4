-- lean --run Search.lean   (Exa and Brave Search APIs; needs curl,
-- EXA_SEARCH_API_KEY and BRAVE_SEARCH_API_KEY)
import Lean.Data.Json
open Lean (Json)

structure Hit where
  title : String
  url : String
  text : String

instance : ToString Hit where
  toString h := s!"{h.title}\n  {h.url}\n  {h.text}\n"

-- --fail-with-body makes curl exit nonzero on an HTTP error
-- status but still print the body, which holds the API's message.
def curlJson (args : Array String) : IO Json := do
  let out ← IO.Process.output {
    cmd := "curl", args := #["-sS", "--fail-with-body"] ++ args }
  if out.exitCode != 0 then
    throw (IO.userError
      s!"curl exited with {out.exitCode}: {out.stderr}{out.stdout}")
  match Json.parse out.stdout with
  | .ok json => return json
  | .error err =>
    throw (IO.userError s!"{err}\nResponse: {out.stdout}")

def getEnv (name : String) : IO String := do
  let some value ← IO.getEnv name
    | throw (IO.userError s!"{name} is not set")
  return value

-- textKey names the field that holds the snippet
def results (items : Json) (textKey : String) :
    Except String (List Hit) := do
  let str (h : Json) (key : String) : String :=
    ((h.getObjVal? key).bind (·.getStr?)).toOption.getD ""
  return (← items.getArr?).toList.map fun h =>
    { title := str h "title", url := str h "url", text := str h textKey }

def exaSearch (query : String) (n : Nat := 5) : IO (List Hit) := do
  let text := Json.mkObj [("maxCharacters", (300 : Nat))]
  let body := Json.mkObj [
    ("query", query), ("numResults", n),
    ("contents", Json.mkObj [("text", text)])]
  let json ← curlJson #["https://api.exa.ai/search",
    "-H", s!"x-api-key: {← getEnv "EXA_SEARCH_API_KEY"}",
    "-H", "Content-Type: application/json",
    "-d", body.compress]
  IO.ofExcept do results (← json.getObjVal? "results") "text"

def braveSearch (query : String) (n : Nat := 5) : IO (List Hit) := do
  let json ← curlJson #["-G",
    "https://api.search.brave.com/res/v1/web/search",
    "-H", s!"X-Subscription-Token: {← getEnv "BRAVE_SEARCH_API_KEY"}",
    "-H", "Accept: application/json",
    "--data-urlencode", s!"q={query}",
    "--data-urlencode", s!"count={n}"]
  IO.ofExcept do
    let web ← json.getObjVal? "web"
    results (← web.getObjVal? "results") "description"

def main : IO Unit := do
  for hit in ← exaSearch "Lean 4 theorem prover tutorial" 3 do
    IO.println hit
  for hit in ← braveSearch "Sedona Arizona hiking" 3 do
    IO.println hit
