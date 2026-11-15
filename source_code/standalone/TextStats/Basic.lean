import Std.Data.HashMap

namespace TextStats

-- Lowercased runs of letters and digits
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

-- The n most frequent words, ties broken alphabetically
def topWords (words : List String) (n : Nat := 5) : List (String × Nat) :=
  let counts : Std.HashMap String Nat :=
    words.foldl (init := ∅) fun m w => m.insert w (m.getD w 0 + 1)
  let sorted := counts.toList.mergeSort fun a b =>
    a.2 > b.2 || (a.2 == b.2 && a.1 ≤ b.1)
  sorted.take n

@[extern "ts_fnv1a"]
opaque fnv1a (s : @& String) : UInt64

@[extern "ts_hostname"]
opaque hostname : IO String

end TextStats
