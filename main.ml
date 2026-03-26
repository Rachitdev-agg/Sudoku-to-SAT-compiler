open List

module Signature = struct
type symbol = string;;
type arity = int;;
type signature = (symbol*arity) list;;

let rec check_arity symbol signature = match signature with
  [] -> -1 |
  (s, a)::l -> if s=symbol then a
  else check_arity symbol l
;;

let rec check_sig signature =
let rec help signature checked = match signature with
  | [] -> true 
  |(s, a)::l -> 
    if mem s checked then false
    else 
      if a<0 then false
      else (help l (s::checked))
  in help signature []
;;

end;;

module Variable = struct
  type variable = string;;
  end;;

module Expression (Sig : sig 
  type symbol
  type signature
  val check_arity : symbol -> signature -> int
end) 
(V : sig
  type variable
end) 
= struct
  type variable = V.variable;;

type expression = V of V.variable | Node of (Sig.symbol * (expression array));;

let rec wfexp signature expression  = match expression with
  V _ -> true |
  Node (s, a) -> if (Sig.check_arity s signature) = Array.length a then
    Array.for_all (wfexp signature) a
  else false
;;

let rec ht expression = match expression with
  V _ -> 0 |
  Node(s, a) -> 1 + Array.fold_left max 0 (Array.map ht a)
;;

let rec size expression = match expression with
  V _ -> 1 |
  Node(s, a) -> 1 + Array.fold_left (fun acc current -> acc + current) 0 (Array.map size a)
;;

let rec search s x = match s with
  [] -> false |
  a::l -> if x=a then true
  else search l x
;;

let rec vars expression = 
  
  let rec help m expression = match expression with
  V v -> if (search m v) = true then m
  else v::m
  |
  Node(s, a) -> Array.fold_left (fun acc e -> help acc e) m a
in
help [] expression
;;

type substitution = (V.variable * expression) list;;

let rec lookup variable substitution = match substitution with
  [] -> V variable |
  (v, e)::l -> if variable = v then e
  else lookup variable l
;;

let rec subst substitution expression = match expression with
  V v -> lookup v substitution |
  Node(s, a) -> Node(s, Array.map (subst substitution) a)
;;

let rec composition sub1 sub2 = 
  let rec help sub1 sub2 s = match sub1 with
  | [] -> remove_sub2 sub2 s
  | (v, e)::l ->
      if (search s v) = true then
        help l sub2 s
      else
        let new_e = subst sub2 e in
        (v, new_e) :: (help l sub2 (v::s))

  and remove_sub2 sub2 s = match sub2 with
  | [] -> []
  | (v,e)::l ->
      if (search s v) = true then
        remove_sub2 l s
      else
        (v,e) :: (remove_sub2 l s)

  in
  help sub1 sub2 []
;;


let single_substitution x e = [(x, e)];;

type position = int list;;

let rec edit position expression replacement = match position, expression with
  [], _ -> replacement |
  i::l, Node(s, a)->  a.(i) <- edit l a.(i) replacement; Node(s, a) |
  _ -> failwith "Invalid position"
;;

let rec inplace_subst substitution expression = match expression with
  V v -> lookup v substitution |
  Node(s, a) ->  Array.iteri (fun i children -> a.(i) <- inplace_subst substitution children) a; expression
;;

end;;

module Predicate (Expr : sig
  type variable
  type expression
  type substitution = (variable * expression) list
  val subst : substitution -> expression -> expression
end) = struct

type expression = Expr.expression;;
type substitution = Expr.substitution;;
type pred_symbol = string;;
type arity_pred = int;;
type pred_signature = (pred_symbol*arity_pred) list;;

type pred = T | F  | Pred of pred_symbol * (Expr.expression array) |  Not of pred | And of pred * pred | Or of pred * pred;;

let rec pred_check_arity pred_symbol pred_signature = match pred_signature with
  [] -> -1 |
  (s, a)::l -> if s=pred_symbol then a
  else pred_check_arity pred_symbol l
;;

let rec wff pred_signature pred  = match pred with
T -> true |
F ->true |
Pred (s, a) -> if (pred_check_arity s pred_signature) = Array.length a then
  true
else false |
Not p -> wff pred_signature p |
And (p, q) -> (wff pred_signature p) && (wff pred_signature q) |
Or (p, q) -> (wff pred_signature p) && (wff pred_signature q)
;;

let rec psubst pred substitution = match pred with 
T -> pred |
F ->pred |
Pred (s, a) -> Pred(s, Array.map (Expr.subst substitution)  a)|
Not p -> Not (psubst p substitution) |
And (p, q) -> And (psubst p substitution, psubst q substitution) |
Or (p, q) -> Or(psubst p substitution,  psubst q substitution)
;;



let rec wp x e p = psubst p [(x, e)];;

end;;

module Sig = Signature;;
module Var = Variable;;
module Expr = Expression(Sig)(Var);;
module Pred = Predicate(Expr);;




