-- lean --run VectorStore.lean   (in-memory dense vector store)
import Std.Data.HashMap

abbrev Vec := Array Float

def dot (a b : Vec) : Float :=
  (a.zip b).foldl (fun acc (x, y) => acc + x * y) 0.0

def norm (a : Vec) : Float := (dot a a).sqrt

def cosine (a b : Vec) : Float :=
  let na := norm a
  let nb := norm b
  if na == 0.0 || nb == 0.0 then 0.0 else dot a b / (na * nb)

-- id -> (text, embedding)
abbrev VectorStore := Std.HashMap String (String × Vec)

-- The k most similar entries as (score, id, text)
def VectorStore.search (store : VectorStore) (queryVec : Vec)
    (k : Nat := 3) : List (Float × String × String) :=
  let scored := store.toList.map fun (id, text, vec) =>
    (cosine queryVec vec, id, text)
  (scored.mergeSort (fun a b => a.1 ≥ b.1)).take k

def fixed (x : Float) (d : Nat := 3) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

-- Demo: semantic vector search in a 4D concept space
def main : IO Unit := do
  let store : VectorStore := (∅ : VectorStore)
    |>.insert "item-1" ("queen",    #[0.90, 0.90, 0.05, 0.10])
    |>.insert "item-2" ("king",     #[0.95, 0.10, 0.05, 0.10])
    |>.insert "item-3" ("princess", #[0.80, 0.95, 0.05, 0.15])
    |>.insert "item-4" ("apple",    #[0.05, 0.10, 0.95, 0.30])
    |>.insert "item-5" ("banana",   #[0.05, 0.10, 0.90, 0.95])

  IO.println s!"Vector Store Entries: {store.size}"

  IO.println "\nQuery 1: Royal female concept #[0.85, 0.85, 0.05, 0.10]"
  for (score, id, text) in store.search #[0.85, 0.85, 0.05, 0.10] do
    IO.println s!"  [sim: {fixed score}] ({id}) \"{text}\""

  IO.println "\nQuery 2: Sweet fruit concept #[0.05, 0.10, 0.85, 0.90]"
  for (score, id, text) in store.search #[0.05, 0.10, 0.85, 0.90] do
    IO.println s!"  [sim: {fixed score}] ({id}) \"{text}\""
