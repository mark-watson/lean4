# Querying Knowledge Graphs with SPARQL

File: `Sparql.lean`

DBpedia and Wikidata publish facts as triples and answer queries in the SPARQL language over HTTP. This program sends a query to each and returns the rows as lists of variable and value pairs.

## The Code

```lean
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
  let raw ← run "curl" #["-s", "-G", endpoint,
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
```

## How It Works

- A `Row` is a list of pairs: a variable name and its value.
- `parseRows` reads the standard SPARQL JSON result format. The rows are in the `bindings` array inside `results`. Each row is an object with one field per variable, and each field holds an object with a `value`.
- `getObj?` returns the fields of an object, and `toList` turns them into pairs of name and value.
- `mapM` is `map` for a function that can fail. The two nested `mapM` calls visit every variable of every row. The first failure ends the whole call with its error.
- `curl -G --data-urlencode` adds the query to the URL and escapes it.
- `IO.println` can print the result with no extra code. Lean has `ToString` instances for strings, pairs, and lists, and it combines them.

## The Result Format

```text
{
  "head": { "vars": ["birth"] },
  "results": {
    "bindings": [
      { "birth": { "type": "literal", "value": "1955-10-28" } }
    ]
  }
}
```

`parseRows` reads `results.bindings`, then each row object's fields, then each field's `value`. `head.vars` names the selected variables and is unused here.

| Prefix | Namespace | Source |
|---|---|---|
| `dbr:` | `http://dbpedia.org/resource/` | DBpedia |
| `dbo:` | `http://dbpedia.org/ontology/` | DBpedia ontology |
| `wd:` | `http://www.wikidata.org/entity/` | Wikidata |
| `rdfs:` | `http://www.w3.org/2000/01/rdf-schema#` | RDF Schema |

SPARQL endpoints define these prefixes themselves, so a query can use `dbr:Bill_Gates` without a `PREFIX` line. Another endpoint may use different prefixes; add `PREFIX` lines when it does.

`parseRows` keeps only `value`. A typed literal also carries `type` and `datatype`, and a label carries `xml:lang`, so dates and language tags become plain strings. Add those fields to `Row` when the type matters.

## Lean 4 Notes

**Parameters that share a type.** `(endpoint query : String)` declares two parameters of the same type in one group.

**`mapM`.** `list.mapM f` applies `f` to each element, where `f` returns a value in a monad such as `Except`. The result is one `Except` that holds the whole list, or the first error. Compare `list.map f`, which would return a list of separate `Except` values.

**A step inside `return`.** `return (var, ← (← binding.getObjVal? "value").getStr?)` runs two steps and builds a pair from the result. Read it from the inside: get the `value` field, read it as a string, pair it with the variable name.

**Functions as arguments to `mapM`.** `fun row => do ...` starts a new `do` block for each row. The inner `fun (var, binding) => do ...` takes apart each pair of field name and field value.

**Returning an action.** `dbpedia` has no `do` block. Its body is the action that `sparql` returns. You need `do` only when you join several steps.

**Parentheses around a long argument.** The second query in `main` is three strings joined with `++`. The parentheses make the whole expression one argument to `wikidata`.

## Running It

```text
$ lean --run Sparql.lean
[[(birth, 1955-10-28)]]
[[(label, Bill Gates)]]
```

## Using It

Change the queries in `main`. The triple store chapter matches patterns against a list in memory. A SPARQL endpoint does the same matching against billions of triples. To use a third endpoint, add a function like `dbpedia` with its URL.

Public endpoints impose timeouts and rate limits. Keep queries small, add `LIMIT`, and send a User-Agent that names your program, as `sparql` does. A query that scans millions of triples may time out even when it is correct. Try this: add `OPTIONAL`, `ORDER BY`, and `LIMIT` to a query, then compare the rows with the triple store query.
