-- Abstracts the filename filter, not Node's filesystem or races.
def visible (valid : α → Bool) : List α → List α
  | [] => []
  | x :: xs => if valid x then x :: visible valid xs else visible valid xs

theorem invalid_entry_ignored (valid : α → Bool) (x : α) (xs : List α)
    (h : valid x = false) : visible valid (x :: xs) = visible valid xs := by
  simp [visible, h]

theorem valid_entry_kept (valid : α → Bool) (x : α) (xs : List α)
    (h : valid x = true) : visible valid (x :: xs) = x :: visible valid xs := by
  simp [visible, h]

theorem all_visible_are_valid (valid : α → Bool) (xs : List α) :
    ∀ x ∈ visible valid xs, valid x = true := by
  induction xs with
  | nil => simp [visible]
  | cons a xs ih =>
    cases h : valid a with
    | false => simpa [visible, h] using ih
    | true =>
      intro x hx
      simp only [visible, h, Bool.true_eq, if_true, List.mem_cons] at hx
      rcases hx with e | e
      · simpa [e] using h
      · exact ih x e
