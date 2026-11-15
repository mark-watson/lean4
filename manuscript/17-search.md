# Web Search with Exa and Brave

File: `Search.lean`

Exa and Brave both offer web search APIs. Their requests and replies differ, but this program returns results from both in one structure.

## The Two APIs

| | Exa | Brave |
|---|---|---|
| Method | POST | GET |
| Auth header | `x-api-key` | `X-Subscription-Token` |
| Parameters | JSON body | URL parameters |
| Results path | `results` | `web.results` |
| Snippet field | `text` | `description` |
| Count field | `numResults` | `count` |

Both return a list of objects, but the field names and the wrapper differ. `results` takes a snippet key so one function reads both replies.

## The Code

```lean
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
```

## How It Works

- `Hit` is a structure with three string fields. The `ToString` instance prints a hit on three lines.
- `results` turns a JSON array into a list of hits. Its local function `str` reads a string field and returns `""` if the field is absent or is not a string. `.toOption` converts the `Except` to an `Option`, and `.getD ""` supplies the default.
- `{ title := ..., url := ..., text := ... }` builds a `Hit`. Lean knows the type from the return type of `results`.
- `exaSearch` sends a JSON body with POST. `n` is a `Nat`, and Lean converts it to a JSON number.
- `braveSearch` sends its parameters in the URL with GET. Its results are one level deeper, under `web`, and the snippet field is `description`.
- `{← getEnv "EXA_SEARCH_API_KEY"}` runs an `IO` action inside a string interpolation.

`maxCharacters` cuts each snippet at 300 characters, so the printed text may stop mid-sentence. `str` returns `""` for a missing or non-string field, which hides an API change; print the raw object when a result looks empty.

`curlJson` passes `-sS` and `--fail-with-body`. `-s` hides the progress meter and `-S` still prints errors. With `--fail-with-body`, an HTTP error status such as 401 or 429 makes `curl` exit with code 22 but still print the body, so the error shows the status and the API's own message. A bad Brave key gives `curl: (22) The requested URL returned error: 422` followed by a JSON object with the code `SUBSCRIPTION_TOKEN_INVALID`.

`exaSearch` and `braveSearch` pass each API key to `curl` as a command-line argument, so another user on the same machine can read the keys with `ps` while `curl` runs. The Gemini chapter explains the risk and how to avoid it. The code here keeps the simple form.

## Lean 4 Notes

**Structures.** `structure Hit where` defines a type with three named fields. Lean creates a constructor, `Hit.mk`, and a function for each field, so `h.title` reads the title of `h`. Structures are immutable. To change one field, write `{ h with title := "new" }`, which returns a copy.

**Three ways to build a structure.** You can write `{ title := a, url := b, text := c }`, or `⟨a, b, c⟩`, or `Hit.mk a b c`. The first form names each field and is the clearest for strings that are easy to mix up.

**Instances for your own types.** `instance : ToString Hit` has one function, `toString`, written here with a named parameter `h`. Once it exists, `IO.println hit` and `s!"{hit}"` both work.

**Chained calls.** In `str`, read `((h.getObjVal? key).bind (·.getStr?)).toOption.getD ""` from left to right. `getObjVal?` returns an `Except`. `bind` applies the next step if the first one worked. `toOption` drops the error message. `getD ""` supplies the default. This is a `do` block written as one expression.

**A step in the loop header.** `for hit in ← exaSearch "..." 3 do` runs the search and then loops over its result.

**A typed literal.** `(300 : Nat)` gives the literal a type so that Lean can find the coercion from `Nat` to `Json`.

## Running It

Set both keys:

```bash
export EXA_SEARCH_API_KEY=your-exa-key
export BRAVE_SEARCH_API_KEY=your-brave-key
```

The program prints three hits from each service. I show the first hit from each and cut the Exa text short.

```text
$ lean --run Search.lean
Theorem Proving in Lean 4
  https://leanprover.github.io/theorem_proving_in_lean4/
  Theorem Proving in Lean 4
...

Hiking in Sedona, Arizona
  https://visitsedona.com/things-to-do/hiking/
  Sedona and the Verde Valley offer some of the most picturesque hikes in the world. ...
```

## Using It

Change the queries and the result counts in `main`. To use one service, delete the other loop. Pass the text of the hits to one of the LLM chapters to answer a question from current web pages. Try this: merge both result lists, deduplicate by URL, and print a single ranked list.
