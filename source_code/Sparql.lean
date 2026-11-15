-- lean --run Sparql.lean   (needs curl)
import Lean.Data.Json
open Lean (Json)

def run (cmd : String) (args : Array String) : IO String := do
  let out ← IO.Process.output { cmd, args }
  if out.exitCode != 0 then
    throw (IO.userError s!"{cmd} failed: {out.stderr}")
  return out.stdout

-- One result row: (variable, value) pairs
abbrev Row := List (String × String)

def parseRows (raw : String) : Except String (List Row) := do
  let json ← Json.parse raw
  let results ← json.getObjVal? "results"
  let bindings ← (← results.getObjVal? "bindings").getArr?
  bindings.toList.mapM fun row => do
    (← row.getObj?).toList.mapM fun (var, binding) => do
      return (var, ← (← binding.getObjVal? "value").getStr?)

def sparql (endpoint query : String) : IO (List Row) := do
  let raw ← run "curl" #["-sS", "-G", endpoint,
    "-H", "Accept: application/sparql-results+json",
    "-A", "Sparql.lean/1.0 (Lean 4 example)",
    "--data-urlencode", s!"query={query}"]
  match parseRows raw with
  | .ok rows => return rows
  | .error err => throw (IO.userError s!"{err}\nResponse: {raw}")

def dbpedia (query : String) : IO (List Row) :=
  sparql "https://dbpedia.org/sparql" query

def wikidata (query : String) : IO (List Row) :=
  sparql "https://query.wikidata.org/sparql" query

def main : IO Unit := do
  IO.println (← dbpedia
    "SELECT ?birth WHERE { dbr:Bill_Gates dbo:birthDate ?birth }")
  IO.println (← wikidata (
    "SELECT ?label WHERE { " ++
    "wd:Q5284 rdfs:label ?label FILTER(LANG(?label) = \"en\") }"))
