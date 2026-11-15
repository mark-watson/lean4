# Extractive Summarization

File: `Summarizer.lean`

An extractive summarizer picks the most useful sentences from a text and returns them unchanged. This one counts how often each word appears in the whole text, ignores common words, and scores each sentence by the mean count of its words.

## The Code

```lean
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
```

## How It Works

- `import Std.Data.HashMap` loads the hash map from the standard library. An `import` must come before any other code in the file.
- `words` is the same function as `tokenize` in the BM25 chapter.
- `splitSentences` folds over the characters and closes a sentence at each `.`, `!`, or `?`. `trimAscii` removes spaces from both ends and returns a slice of the string. `toString` copies the slice to a new string.
- `freqs` is a `Std.HashMap String Nat`. The code builds it with two nested folds. `∅` is the empty map. `freqs.getD w 0` reads the count for `w` and returns 0 if the word is absent. `insert` returns a new map. Lean updates the map in place when no other code holds a reference to it.
- `zipIdx` pairs each sentence with its position.
- The last two lines sort twice. The first sort orders by score and keeps the top `n`. The second sort puts those sentences back in their order in the text.

`summarize` scores with document frequency, not tf-idf, and divides by the count of every word including stop words. A long sentence with common content words can therefore win. The two sorts are stable, so equal scores keep the earlier sentence in the final order. The bullet in the output is a plain Unicode character.

`splitSentences` closes a sentence at every period, so abbreviations such as Dr. and decimals split, and it keeps the punctuation in the sentence. It also emits a final piece with no delimiter; the empty-string filter removes it when the text ends with a period.

## Checking a Score

The first selected sentence has 13 words. Two of them, sentences and frequencies, appear twice in the document. Nine content words appear once, and on and a are stop words, so they count zero. The sum is 13 and the mean is 13/13 = 1.0. The second selected sentence scores 0.938, so it ranks second.

TextRank builds a graph of sentence similarities, and LSA uses a term-document matrix; both handle repetition and sentence similarity better than a mean frequency. For a short demonstration, this method is easier to check by hand.

Try this: add a length penalty (divide by the square root of the word count) or a lead bias (add a small bonus for early sentences), then compare the summary with the current output.

## Lean 4 Notes

**Imports and namespaces.** Lean loads a small core library into every file. Other parts of the standard library need an `import` line. Names have a namespace prefix: the hash map type is `Std.HashMap`. You can write the full name, as this file does, or write `open Std` once and then use `HashMap`.

**Immutable collections.** Every Lean value is immutable. `freqs.insert w n` does not change `freqs`. It returns a map that has the new entry. That sounds slow, but Lean counts the references to each value. When `insert` runs and no other reference to the map exists, Lean reuses the memory and changes it in place. The fold in `summarize` passes the map from step to step and never keeps an old copy, so each insert is an in-place update.

**Two dots.** `(· + freqs.getD · 0)` has two dots, so it is a function of two arguments: `fun acc w => acc + freqs.getD w 0`. The first dot is the first argument.

**The empty map.** `∅` is the empty value for any collection type. Lean picks the type from the context. Here the `let` line says `freqs` is a `Std.HashMap String Nat`.

**Nested tuples.** `(score, idx, s)` is a pair of `score` and the pair `(idx, s)`. So `a.1` is the score, `a.2.1` is the index, and `a.2.2` is the sentence. The last line of `summarize` uses all three.

**Statements where a `Bool` is expected.** `filter` takes a function that returns a `Bool`. `(· ≠ "")` is a statement about strings. Lean can decide it by computing, so it converts the statement to a `Bool` for you.

**Long string literals.** `text` joins twelve short strings with `++`, which keeps each source line short.

## Running It

```text
$ lean --run Summarizer.lean
Original text: 5 sentences.

Extractive 2-Sentence Summary:
  • Extractive summarization algorithms score sentences based on significant word frequencies across a document.
  • Lean 4 continues to empower developers to build verified programming and mathematical systems with high productivity.
```

## Using It

Change the `2` in `main` to get a longer summary. Add words to `stopWords` for your subject area. To summarize a file, read it with `IO.FS.readFile` and pass the text to `summarize`.
