# The amortization account of Section 8.3, registered

> Written 14 August 2026, BEFORE any amortization run and before any re scoring. Section 8.3
> of the manuscript registered the measurement in words: change the question, then report the
> additional simulator calls each route needs to answer it. This file fixes the three
> questions, the accounting rule, and what counts as an answer, so that none of the three can
> be chosen after seeing which route it favours. Every number the account prints will be an
> output of the released code, gated by the verifier like every other number in the paper.

## 1. The three questions, fixed now

Question 1 of the paper is the one already answered: maximize NPV under the declared deck of
`economics_deck.m`, over the design box of `coarse_ctx`, on the 23 step coarse evaluator.

The three re asked questions, each a single declared change from that:

- **Q2, a shifted price deck.** Oil falls from $70$ to $50$ USD/bbl. Nothing else moves.
  Chosen as a plain downside case, not tuned; the direction matters more than the size.
- **Q3, a tightened water handling limit.** Produced water handling doubles, from $1.50$ to
  $3.00$ USD/bbl. Nothing else moves. This is the "tightened water handling" of Section 8.3,
  priced rather than imposed as a constraint, because the objective is an NPV and a price is
  how an NPV feels a limit.
- **Q4, a new slug size bound.** The upper bound on slug size halves, from $2.4$ to $1.2$
  pore volumes, a facility restriction on chemical inventory. The deck is unchanged.

## 2. The accounting rule

For each route and each question, the account reports the **additional simulator calls**
needed to produce a VERIFIED answer to that question, counting from the state the route was
left in after Question 1. A verified answer is a design whose value under the new question
came out of the coarse evaluator, never out of a proxy or a surrogate.

Three rules make the count meaningful rather than rhetorical:

1. **A stored call is free to reuse, a new call is not.** If a route's answer to a new
   question is a design it already evaluated, it pays nothing. If the design is new, it pays
   one call per verification, capped as in Section 8.3 at `VER_CAP` nominees.
2. **Re scoring is free only where the route stores enough to re score.** A design's value
   under a shifted deck is a function of its rate trajectory. A route that stored the
   trajectory pays nothing to re score; a route that stored only the scalar value must
   re simulate. This is an honest cost of how a package is built, and the account will say
   which routes pay it and why.
3. **An adaptive search cannot be re scored at all.** A pattern search follows the objective
   it was given, so a new objective is a new search. Its additional cost is a full budget,
   and no bookkeeping trick reduces it.

## 3. What is expected, registered before the numbers exist

The proxy route should pay almost nothing on Q2 and Q3, because its ranking is computed from
its own trajectories and a deck change is a rescoring; it should pay a little on Q4, where
part of its candidate grid leaves the box. The library and surrogate route should pay nothing
on Q4, where its stored designs simply lose the members outside the new bound, and should pay
a rebuild on Q2 and Q3 for the reason of rule 2. The direct route should pay a full budget on
all three. If the account comes out otherwise, the account is what gets printed.

## 4. The known defect this measurement exposes

`coarse_eval.m` as released stores the design, the value, the produced oil, the polymer mass,
the wall clock and the step count, but not the rate trajectories that produced them. Under
rule 2 that makes every stored call unre scorable, and the library route pays a full rebuild
for a question that should have cost it nothing. The fix is one line of storage and it is
being applied now, before the runs, with the cost of the rebuild reported as part of the
account rather than hidden by it. The manuscript will state this plainly: the amortization
advantage of a sampling route is real but only collectable by a package that stores what it
simulated.
