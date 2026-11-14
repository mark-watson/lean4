-- lean --run BM25.lean   (Okapi BM25 document ranking)

-- Lowercased runs of letters and digits. The fold carries the
-- finished words and the characters of the word in progress,
-- both in reverse order.
def tokenize (text : String) : List String :=
  let init : List String × List Char := ([], [])
  let (words, acc) := text.toList.foldl (init := init)
    fun (words, acc) ch =>
      if ch.isAlphanum then (words, ch.toLower :: acc)
      else if acc.isEmpty then (words, acc)
      else (String.ofList acc.reverse :: words, [])
  let words :=
    if acc.isEmpty then words else String.ofList acc.reverse :: words
  words.reverse

def fixed (x : Float) (d : Nat := 3) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

-- Returns (score, document) pairs, best first.
def bm25Search (corpus : List String) (query : String)
    (k1 : Float := 1.5) (b : Float := 0.75) : List (Float × String) :=
  let docs := corpus.map tokenize
  let n := corpus.length
  let avgdl := (docs.map List.length).sum.toFloat / (max 1 n).toFloat
  let qTerms := (tokenize query).eraseDups
  let idf (term : String) : Float :=
    let df := (docs.countP (·.contains term)).toFloat
    Float.log (1.0 + (n.toFloat - df + 0.5) / (df + 0.5))
  let scored := (docs.zip corpus).map fun (doc, raw) =>
    let len := doc.length.toFloat
    let score := qTerms.foldl (init := 0.0) fun acc term =>
      let tf := (doc.count term).toFloat
      if tf > 0 then
        let norm := k1 * (1.0 - b + b * len / avgdl)
        acc + idf term * (tf * (k1 + 1.0)) / (tf + norm)
      else acc
    (score, raw)
  (scored.filter (·.1 > 0.0)).mergeSort (fun a b => a.1 ≥ b.1)

def corpus : List String := [
  "Common Lisp is a general-purpose programming language " ++
  "with powerful macros.",
  "Python is an interpreted language known for data science " ++
  "and machine learning.",
  "Deep learning models require automatic differentiation " ++
  "and gradient optimization.",
  "Macros in Common Lisp enable syntactic metaprogramming " ++
  "and DSL design.",
  "Okapi BM25 is an information retrieval ranking function " ++
  "used in search engines."]

def main : IO Unit := do
  IO.println s!"Corpus size: {corpus.length} documents"
  for query in ["Common Lisp macros", "search ranking", "learning"] do
    IO.println s!"\nQuery: \"{query}\""
    for (score, doc) in bm25Search corpus query do
      IO.println s!"  [score: {fixed score}] {doc}"
