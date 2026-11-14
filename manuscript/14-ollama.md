# Local LLMs with Ollama

File: `Ollama.lean`

Ollama runs language models on your own computer and serves them over HTTP on port 11434. This program sends a prompt and prints the reply. It is the first program in the book that builds and reads JSON.

## The Code

```lean
-- lean --run Ollama.lean   (needs curl + a local Ollama server)
import Lean.Data.Json
open Lean (Json)

def run (cmd : String) (args : Array String) : IO String := do
  let out ← IO.Process.output { cmd, args }
  if out.exitCode != 0 then
    throw (IO.userError s!"{cmd} failed: {out.stderr}")
  return out.stdout

def ollama (prompt : String) (model : String := "qwen3.5:4b") :
    IO String := do
  let body := Json.mkObj [
    ("model", model), ("prompt", prompt),
    ("stream", false), ("think", false)]
  let raw ← run "curl" #["-s",
    "http://localhost:11434/api/generate", "-d", body.compress]
  IO.ofExcept do
    let json ← Json.parse raw
    (← json.getObjVal? "response").getStr?

def main : IO Unit := do
  IO.println (← ollama "what is 1 + 10?")
```

## How It Works

- `import Lean.Data.Json` loads the JSON library from the Lean distribution. `open Lean (Json)` lets the code write `Json` in place of `Lean.Json`.
- `run` starts a program and returns its output, or throws an error if the program fails. `{ cmd, args }` is short for `{ cmd := cmd, args := args }`.
- `Json.mkObj` builds a JSON object from a list of pairs. The values here are Lean strings and booleans. Lean converts each one to a `Json` value.
- `body.compress` renders the object as text with no extra spaces. The library adds the quotes and escapes, so a prompt can contain any characters.
- `Json.parse` and the accessor functions return `Except String`. The result is a value or an error message. `getObjVal?` reads a field of an object and `getStr?` reads a string.
- `IO.ofExcept` turns an `Except` into an `IO` action: it returns the value or throws the error.

## Lean 4 Notes

**Opening one name.** `open Lean` would make every name in the `Lean` namespace available without its prefix. `open Lean (Json)` opens only `Json`. Other names keep their prefix, which avoids clashes with your own definitions.

**How a string becomes JSON.** `Json` is an inductive type with a constructor for each JSON form: null, boolean, number, string, array, and object. `Json.mkObj` takes a list of pairs of `String` and `Json`. In `("model", model)`, `model` is a `String`. The JSON library defines coercions from `String`, `Bool`, and `Nat` to `Json`, and Lean inserts them, as it inserts the `Term` coercion in the triple store chapter.

**`Except`.** `Except String α` has two constructors: `ok` with a value of type `α`, and `error` with a `String`. It is `Option` with a reason for the failure. A `do` block in `Except` stops at the first `error` and returns it.

**One `do` inside another.** `ollama` is an `IO` function, so its outer `do` block is in `IO`. The inner block after `IO.ofExcept` is in `Except`, because that is the type `IO.ofExcept` expects. Inside it, `←` unwraps `Except` values. Lean picks the meaning of each block from its type.

**Names that end in `?`.** By convention a function whose name ends in `?` can fail and returns an `Option` or an `Except`. A name that ends in `!` stops the program on failure.

**Field shorthand.** `{ cmd, args }` builds a structure from two local variables whose names match the field names.

## Running It

Install Ollama from <https://ollama.com>, start it, and pull the model:

```bash
ollama pull qwen3.5:4b
```

```text
$ lean --run Ollama.lean
The sum of **1** and **10** is **11**.
```

## Using It

Pass a second argument to use another model: `ollama "your prompt" "llama3.2:3b"`. Run `ollama list` to see the models you have. The request sets `"think"` to `false` so that a reasoning model returns only its answer.
