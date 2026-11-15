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
  let raw ← run "curl" #["-sS",
    "http://localhost:11434/api/generate", "-d", body.compress]
  IO.ofExcept do
    let json ← Json.parse raw
    (← json.getObjVal? "response").getStr?

def main : IO Unit := do
  IO.println (← ollama "what is 1 + 10?")
