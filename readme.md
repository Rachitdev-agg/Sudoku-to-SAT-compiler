# Assignment 1: Expressions, Substitutions, and Predicates

This OCaml project implements a First-Order Logic system as specified in Assignment 1. It provides modules to handle logical signatures, variables, tree-based expressions, substitutions (both functional and in-place), and logical predicates.

## Project Structure

The code is organized into modular components using OCaml **Modules** and **Functors**:

1.  **`Signature`**: Handles the definition of symbols and their arities.
2.  **`Variable`**: Defines the representation of variables.
3.  **`Expression`**: A Functor parameterized by `Signature` and `Variable`. It implements the core term logic, including well-formedness checks, tree traversals, and substitutions.
4.  **`Predicate`**: A Functor parameterized by `Expression`. It implements logical formulas (AND, OR, NOT, etc.) using the terms defined in `Expression`.

---

## Design Decisions & Implementation Details

The following design choices were made to meet the assignment requirements while optimizing for simplicity and specific OCaml behaviors.

### 1. Type Representations
* **Symbols & Variables**: represented as `string`. This allows for human-readable identifiers without the overhead of complex variant types for identifiers.
* **Signatures**: Represented as `(symbol * arity) list`.
    * *Decision*: While a function type was an option, a **list** was chosen to allow for easier introspection (e.g., checking for duplicates) without needing a fixed domain of strings.
* **Positions**: Represented as `int list`.
    * *Decision*: This represents a path from the root. `[0; 1]` means "Go to the 0th child, then the 1st child". An empty list `[]` represents the root itself.

### 2. Expression Storage (`Array` vs `List`)
* The assignment required the use of the `Array` module.
* **Decision**: Children of a `Node` are stored as `expression array`.
    * *Reasoning*: Arrays provide $O(1)$ access time by index, which makes the `edit` function (replacing a sub-expression at a specific index) significantly more efficient than traversing a linked list.

### 3. Variable Sets (`vars`)
* The `vars` function returns a `list` rather than an OCaml `Set` type.
* **Decision**: A custom `search` helper is used to ensure uniqueness, effectively treating the list as a Set.
    * *Logic*: When traversing the expression tree via `Array.fold_left`, variables are only prepended to the accumulator list if they are not already present.

### 4. Substitutions & Composition
* **Representation**: Substitutions are `(variable * expression) list`.
* **Composition Logic**: The `composition` function implements $\sigma_1 \circ \sigma_2$ (applying $\sigma_2$ after $\sigma_1$).
    * *Step 1*: It applies $\sigma_2$ to all expressions mapped in $\sigma_1$.
    * *Step 2*: It merges bindings from $\sigma_2$ that strictly do not exist in the domain of $\sigma_1$ (to avoid shadowing).
    * *Shadowing*: The helper `remove_sub2` ensures that if a variable is defined in both, the definition in $\sigma_1$ (now transformed) takes precedence.

### 5. The `edit` Function (Hybrid Mutability)
* **Signature**: `val edit : position -> expression -> expression -> expression`
* **Decision**: The implementation utilizes OCaml's mutable arrays (`a.(i) <- ...`) but returns a `Node` wrapper.
    * *Note*: This is a **destructive** operation regarding the array of the input node. It modifies the underlying array of the parent node in the recursion stack to point to the new replacement. This satisfies the requirement for an "efficient" edit by avoiding a full deep copy of the tree structure, though it implies the data structure is not persistent.

### 6. In-Place Substitution
* **Implementation**: `inplace_subst` uses `Array.iteri` to walk through children.
* **Decision**: This function relies entirely on the side effects of array mutation (`a.(i) <- ...`). It modifies the expression tree directly in memory and returns the modified root pointer. This differs from the standard `subst` which creates a new expression tree.

### 7. Predicate Logic
* **Well-Formed Formulas (`wff`)**:
    * *Decision*: The implementation assumes that truth constants (`T`, `F`) are essentially 0-arity and always well-formed.
    * *Validation*: It validates that `Pred` nodes match their arity defined in the predicate signature, and recursively checks logical connectives (`Not`, `And`, `Or`).
* **Weakest Precondition (`wp`)**:
    * *Decision*: Implemented as a direct wrapper around `psubst`, creating a substitution list `[(x, e)]` and applying it to the predicate $p$.

---

## Technical Implementation Details & Edge Cases

This section documents specific algorithmic choices, error handling strategies, and trade-offs made to meet assignment constraints while maintaining OCaml idiomatic practices.

### 1. Error Handling Strategy ("Magic Number" Return Codes)
* **Symbol Lookup (`check_arity`)**:
    * **Implementation**: The function returns `-1` when a symbol is not found in the signature.
    * **Reasoning**: Instead of using an `Option` type (e.g., `Some int` / `None`) or raising an exception, `-1` serves as a lightweight error signal. Since a valid arity is strictly non-negative ($\ge 0$), `-1` effectively signals "invalid" without crashing the program.
    * **Impact**: In `wfexp`, if a symbol is unknown, `check_arity` returns `-1`. Since `Array.length` is always $\ge 0$, the equality check fails, and `wfexp` naturally returns `false`. This allows the system to treat "unknown symbol" and "wrong arity" uniformly as "ill-formed".

### 2. Mutability & In-Place
* **In-Place Substitution**:
    * **Implementation**: `inplace_subst` uses `Array.iteri` to walk through children and modify them via side effects.
    * **Difference**: Unlike the standard `subst` which returns a new tree, this modifies the expression tree directly in memory.

### 3. Exception Handling
* **Invalid Positions**:
    * **Implementation**: The `edit` function raises `failwith "Invalid position"` if the provided path (list of indices) does not correspond to a valid node in the tree or if the list is empty when a node is expected.
    * **Reasoning**: Editing a non-existent node is a structural violation that suggests a logic error in the caller. Halting execution via exception is safer than returning a default value, preventing silent data corruption.

### 4. Algorithmic Complexity of Set Operations
* **Variable Collection (`vars`)**:
    * **Implementation**: Uses a recursive helper with a `search` function ($O(N)$) and list consing, rather than the `Set` functor.

