# Symbolic Polynomial Calculus

File: `SymbolicMath.lean`

This program adds, scales, differentiates, and integrates polynomials in one variable. A polynomial is a list of terms, and each term is an exponent with a coefficient. Two rules do the calculus:

```$
\frac{d}{dx}\,c\,x^{e} = c\,e\,x^{e-1}, \qquad \int c\,x^{e}\,dx = \frac{c}{e+1}\,x^{e+1}
```

Integration divides, so the coefficients must be fractions. Lean has an exact rational type, `Rat`.

## The Code

```lean
-- lean --run SymbolicMath.lean   (symbolic polynomial calculus)

-- A polynomial is a list of (exponent, coefficient) terms with
-- descending exponents, like terms combined and zeros dropped.
-- 3x^2 - x + 5 = [(2, 3), (1, -1), (0, 5)]

abbrev Poly := List (Nat × Rat)

def normalize (terms : List (Nat × Rat)) : Poly :=
  let sorted := terms.mergeSort (fun a b => a.1 ≥ b.1)
  let merged := sorted.foldr (init := ([] : Poly)) fun (e, c) acc =>
    match acc with
    | (e', c') :: rest =>
      if e = e' then (e, c + c') :: rest else (e, c) :: acc
    | [] => [(e, c)]
  merged.filter (·.2 ≠ 0)

-- poly [3, -1, 5] is 3x^2 - x + 5
def poly (coefs : List Rat) : Poly :=
  normalize (coefs.reverse.zipIdx.map fun (c, e) => (e, c))

def Poly.add (p q : Poly) : Poly := normalize (p ++ q)

def Poly.scale (p : Poly) (k : Rat) : Poly :=
  normalize (p.map fun (e, c) => (e, k * c))

def Poly.sub (p q : Poly) : Poly := p.add (q.scale (-1))

-- none for the zero polynomial
def Poly.degree (p : Poly) : Option Nat := p.head?.map (·.1)

def Poly.eval (p : Poly) (x : Rat) : Rat :=
  p.foldl (fun acc (e, c) => acc + c * x ^ e) 0

def ratToFloat (r : Rat) : Float := Float.ofInt r.num / r.den.toFloat

def Poly.evalFloat (p : Poly) (x : Float) : Float :=
  p.foldl (fun acc (e, c) => acc + ratToFloat c * x ^ e.toFloat) 0.0

-- Power rule, applied n times
def Poly.deriv (p : Poly) : (n : Nat := 1) → Poly
  | 0 => p
  | n + 1 =>
    let d := p.filterMap fun (e, c) =>
      if e = 0 then none else some (e - 1, (e : Rat) * c)
    Poly.deriv d n

-- Reverse power rule, applied n times
def Poly.integ (p : Poly) : (n : Nat := 1) → Poly
  | 0 => p
  | n + 1 =>
    let i := p.map fun (e, c) => (e + 1, c / ((e + 1 : Nat) : Rat))
    Poly.integ i n

inductive Bound where
  | num (r : Rat)
  | pi
  | e

instance : OfNat Bound n := ⟨.num n⟩

def Bound.toFloat : Bound → Float
  | .num r => ratToFloat r
  | .pi => 3.141592653589793
  | .e => Float.exp 1.0

instance : ToString Bound where
  toString
    | .num r => toString r
    | .pi => "π"
    | .e => "e"

def Poly.definite (p : Poly) (a b : Bound) : Float :=
  let f := p.integ
  f.evalFloat b.toFloat - f.evalFloat a.toFloat

def Poly.isCriticalPoint (p : Poly) (x : Rat) : Bool :=
  p.deriv.eval x = 0

def Poly.toString (p : Poly) (v : String := "x") : String :=
  if p.isEmpty then "0"
  else " + ".intercalate (p.map fun (e, c) =>
    s!"{c}{if e > 0 then v else ""}{if e > 1 then s!"^{e}" else ""}")

def integralToString (p : Poly)
    (bounds : Option (Bound × Bound) := none) (v : String := "x") :
    String :=
  let range := match bounds with
    | some (a, b) => s!"[{a},{b}]"
    | none => ""
  s!"∫{range}({p.toString v}) d{v}"

def fixed (x : Float) (d : Nat := 4) : String :=
  let n := (x.abs * (10 ^ d).toFloat).round.toUInt64.toNat
  let frac := toString (n % 10 ^ d)
  let pad := "".pushn '0' (d - frac.length)
  s!"{if x < 0 then "-" else ""}{n / 10 ^ d}.{pad}{frac}"

def p : Poly := poly [3, -1, 5]   -- 3x^2 - x + 5
def q : Poly := poly [1, 2]       -- x + 2

-- Checked when the file compiles
example : p.eval 2 = 15 := by native_decide
example : p.deriv = poly [6, -1] := by native_decide
example : p.integ.deriv = p := by native_decide
example : p.isCriticalPoint (1 / 6) = true := by native_decide

def main : IO Unit := do
  let s (p : Poly) := p.toString
  IO.println s!"p          : {s p}"
  IO.println s!"p + q      : {s (p.add q)}"
  IO.println s!"p - q      : {s (p.sub q)}"
  IO.println s!"2p         : {s (p.scale 2)}"
  IO.println s!"degree, p(2): {p.degree.getD 0}, {p.eval 2}"
  IO.println
    s!"p', p'', p''': {s p.deriv} | {s (p.deriv 2)} | {s (p.deriv 3)}"
  IO.println s!"∫p, ∫∫p    : {s p.integ} | {s (p.integ 2)}"
  let i01 := integralToString p (some (0, 1))
  let i0pi := integralToString p (some (0, .pi))
  IO.println s!"{i01} = {fixed (p.definite 0 1)}"
  IO.println s!"{i0pi} = {fixed (p.definite 0 .pi)}"
  IO.println (s!"x=1/6 critical? {p.isCriticalPoint (1 / 6)}" ++
    s!"  x=0? {p.isCriticalPoint 0}")
```

## How It Works

- `normalize` sorts the terms by exponent, adds the coefficients of terms that share an exponent, and drops zero terms. Every operation ends with `normalize`, so two equal polynomials are always the same list. That lets `=` compare them.

`normalize` has an invariant: exponents descend, exponents are unique, and no coefficient is zero. The invariant implies `normalize (normalize terms) = normalize terms`; chapter 20 sketches a proof of that theorem. `Poly.degree` reads the head exponent, so an empty list has no degree (`none`).
- You can call the functions named `Poly.add`, `Poly.deriv`, and so on as `p.add q` and `p.deriv`.
- `deriv` and `integ` take a count `n` and match on it. `0` returns the polynomial. `n + 1` does one step and calls the function again with `n`. The `:= 1` in the type gives the count a default, so `p.deriv` is the first derivative and `p.deriv 2` is the second.

`integ` drops the constant of integration, so `p.integ.deriv` returns `p` and not the general antiderivative. The checked example uses that convention.
- `(e : Rat) * c` converts the natural number `e` to a rational before it multiplies.
- `Bound` is an inductive type for the limits of a definite integral: a rational number, π, or e. `instance : OfNat Bound n` lets a number literal such as `0` stand for a `Bound`.
- `eval` computes with `Rat` and gives exact answers. `evalFloat` computes with `Float` for the bounds π and e, which are not rational.
- `isCriticalPoint` tests if the derivative is exactly zero. The Common Lisp version compares a float with a tolerance.

Exact arithmetic finds rational roots only: for a polynomial with an irrational critical point, `isCriticalPoint` returns false. A numeric version would compare with a tolerance, as the Common Lisp program does.
- Lean checks the four `example` lines at compile time. The third states that the derivative of the integral of `p` is `p`. `native_decide` can check these because `Rat` arithmetic is exact. `Float` arithmetic is not: in Lean, as in most languages, `0.1 + 0.2 == 0.3` is false.

## Multiplication

Multiplication is the natural next operation. Multiply every term of `p` by every term of `q`, add the exponents, multiply the coefficients, and normalize:

```lean
def Poly.mul (p q : Poly) : Poly :=
  normalize (p.flatMap fun (e1, c1) =>
    q.map fun (e2, c2) => (e1 + e2, c1 * c2))

example : p.mul q = poly [3, 5, 3, 10] := by native_decide
example : (p.mul q).deriv = (p.deriv.mul q).add (p.mul q.deriv) := by
  native_decide
```

For `p = 3x^2 - x + 5` and `q = x + 2`, the product is `3x^3 + 5x^2 + 3x + 10`. The first example checks it at compile time. The second checks the product rule: the derivative of the product equals the derivative of `p` times `q` plus `p` times the derivative of `q`.

## Lean 4 Notes

**Number literals have no fixed type.** In `poly [3, -1, 5]` the literals are `Rat` values, because `poly` takes a `List Rat`. In `p.deriv 2` the `2` is a `Nat`. Lean reads a literal through the type class `OfNat`, and any type with an instance can use digits. The line `instance : OfNat Bound n := ⟨.num n⟩` adds `Bound` to those types. It takes the literal as a `Nat`, lets Lean convert it to a `Rat`, and wraps it in the `num` constructor. That is why `main` can write `p.definite 0 1`.

**Exact fractions.** `Rat` stores a numerator and a denominator in lowest terms. The fields `num` and `den` read them, and `ratToFloat` divides one by the other.

```lean
#eval (1/3 : Rat) + 1/6   -- (1 : Rat)/2
```

**Recursion on a number.** `Nat` is an inductive type with two forms: zero, and one more than another number. `deriv` matches on them as `0` and `n + 1`. The recursive call passes `n`, which is smaller, so Lean accepts the function.

**A default in a function type.** `def Poly.deriv (p : Poly) : (n : Nat := 1) → Poly` puts the count after the colon so that the lines below can match on it. The `:= 1` still gives it a default.

**`foldr`.** `normalize` uses `foldr`, which works from the right end of the list. Each step puts a term on the front of the result or merges it with the term already there. With `foldl` the result would come out reversed.

**`Option` helpers.** `p.head?` returns the first term or `none`. `.map (·.1)` applies a function inside the `Option`. `.getD 0` supplies a value for `none`. `filterMap` in `deriv` keeps the terms for which its function returns `some`, which drops the constant term.

**`match` as an expression.** In `integralToString`, `let range := match bounds with ...` names the result of a `match`.

**A statement as a `Bool`.** `isCriticalPoint` returns `Bool`, and its body is the statement `p.deriv.eval x = 0`. Lean can decide equality of `Rat` values, so it converts the statement.

## Running It

```text
$ lean --run SymbolicMath.lean
p          : 3x^2 + -1x + 5
p + q      : 3x^2 + 7
p - q      : 3x^2 + -2x + 3
2p         : 6x^2 + -2x + 10
degree, p(2): 2, 15
p', p'', p''': 6x + -1 | 6 | 0
∫p, ∫∫p    : 1x^3 + -1/2x^2 + 5x | 1/4x^4 + -1/6x^3 + 5/2x^2
∫[0,1](3x^2 + -1x + 5) dx = 5.5000
∫[0,π](3x^2 + -1x + 5) dx = 41.7794
x=1/6 critical? true  x=0? false
```

The integral from 0 to 1 is exactly 11/2. The program prints it as a `Float` because `definite` also accepts π and e as bounds.

The printed form `3x^2 + -1x + 5` comes from `Poly.toString`, which joins every term with ` + ` and prints the coefficient as it is. The output is correct but reads poorly. A sign-aware printer tests the sign of each coefficient and writes ` - x` instead of ` + -1x`; that is a small change to `Poly.toString` and a useful exercise.

## Using It

Add polynomial division, or a numeric version of `isCriticalPoint` that accepts a tolerance. Then change `Poly.toString` to test the sign of each coefficient and print `3x^2 - x + 5`.
