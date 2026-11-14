-- lean --run Summarizer.lean   (extractive text summarization)
import Std.Data.HashMap

def stopWords : List String :=
  ["the", "a", "an", "in", "on", "at", "to", "for", "of", "and", "or",
   "is", "are", "was", "were", "it", "that", "this", "with", "as", "by",
   "from", "be", "has", "have", "its"]

-- Lowercased runs of letters and digits
def words (text : String) : List String :=
  let init : List String × List Char := ([], [])
  let (res, acc) := text.toList.foldl (init := init)
    fun (res, acc) ch =>
      if ch.isAlphanum then (res, ch.toLower :: acc)
      else if acc.isEmpty then (res, acc)
      else (String.ofList acc.reverse :: res, [])
  let res :=
    if acc.isEmpty then res else String.ofList acc.reverse :: res
  res.reverse

-- Split after each '.', '!' or '?'
def splitSentences (text : String) : List String :=
  let init : List String × List Char := ([], [])
  let (res, acc) := text.toList.foldl (init := init)
    fun (res, acc) ch =>
      if ch == '.' || ch == '!' || ch == '?' then
        (String.ofList (ch :: acc).reverse :: res, [])
      else (res, ch :: acc)
  let all := (String.ofList acc.reverse :: res).reverse
  (all.map (·.trimAscii.toString)).filter (· ≠ "")

-- The n best sentences in their original order. A sentence scores the
-- mean document frequency of its words; stop words count as zero.
def summarize (text : String) (n : Nat := 2) : List String :=
  let sentences := splitSentences text
  let freqs : Std.HashMap String Nat :=
    sentences.foldl (init := ∅) fun freqs s =>
      (words s).foldl (init := freqs) fun freqs w =>
        if stopWords.contains w then freqs
        else freqs.insert w (freqs.getD w 0 + 1)
  let scored := sentences.zipIdx.map fun (s, idx) =>
    let ws := words s
    let score :=
      if ws.isEmpty then 0.0
      else (ws.foldl (· + freqs.getD · 0) 0).toFloat / ws.length.toFloat
    (score, idx, s)
  let top := (scored.mergeSort (fun a b => a.1 ≥ b.1)).take n
  (top.mergeSort (fun a b => a.2.1 ≤ b.2.1)).map (·.2.2)

def text : String :=
  "Lean 4 is a functional programming language and an interactive " ++
  "theorem prover with a rich dependent type system. " ++
  "It features type classes, hygienic macros, and a metaprogramming " ++
  "framework that allows programmers to create domain-specific " ++
  "languages. " ++
  "Extractive summarization algorithms score sentences based " ++
  "on significant word frequencies across a document. " ++
  "In this example, we calculate term frequencies and rank " ++
  "sentences to produce a concise summary. " ++
  "Lean 4 continues to empower developers to build " ++
  "verified programming and mathematical systems with high " ++
  "productivity."

def main : IO Unit := do
  let count := (splitSentences text).length
  IO.println s!"Original text: {count} sentences.\n"
  IO.println "Extractive 2-Sentence Summary:"
  for s in summarize text 2 do
    IO.println s!"  • {s}"
