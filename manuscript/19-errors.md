# Four Errors You May See

These came up while I wrote the programs in this book.

## A reserved word as a name

```lean
def recall := 1
```

```text
error: unexpected token 'recall'; expected identifier
```

`recall` is a reserved word in Lean. Pick another name.

## A line that starts with a minus sign

```lean
def g : Int :=
  let a := (5 : Int)
  -1 * a
```

Lean reads this as `(5 : Int) - 1 * a` and then reports that a term is missing. Put the factors in another order, `a * -1`, or wrap the line in parentheses.

## A field of an unknown type

```lean
let avgdl := (docs.map (·.length)).sum.toFloat
```

In the BM25 program this line gave the error `Type of x is not known; cannot resolve field length`. Naming the function in full fixed it: `docs.map List.length`.

## A missing default value

`arr[i]!` must return some value when the index is out of range, before the program stops. Lean requires the element type to have an `Inhabited` instance. If you see `failed to synthesize instance of type class Inhabited`, add `deriving Inhabited` to your type.
