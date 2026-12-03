extends TestCase
## Merge rules (section 3): same size merges, different sizes do not, chains
## score separately, and one contact never makes a triple merge.


func _rules() -> MergeRules:
	return MergeRules.new(Balance.load_default())


func test_same_size_merges_and_different_sizes_do_not() -> bool:
	var rules: MergeRules = _rules()
	assert_true(rules.can_merge(1, 1), "plankton + plankton")
	assert_true(rules.can_merge(10, 10), "whale + whale")
	assert_true(not rules.can_merge(1, 2), "plankton + shrimp")
	assert_true(not rules.can_merge(11, 11), "blue whales never meet")
	assert_eq(rules.result_size(3), 4, "crab makes clownfish")
	assert_true(rules.is_clear_size(11), "blue whale clears")
	assert_true(not rules.is_clear_size(10), "whale does not clear")
	return true


func test_no_triple_merge_from_one_contact() -> bool:
	var rules: MergeRules = _rules()
	# Piece 1 touches pieces 2 and 3 in the same physics step.
	assert_true(rules.try_merge(1, 2, 2, 2), "first contact merges")
	assert_true(not rules.try_merge(1, 2, 3, 2), "second contact of the same piece is ignored")
	assert_true(not rules.try_merge(3, 2, 2, 2), "the partner is taken too")
	assert_true(rules.is_consumed(1) and rules.is_consumed(2), "both consumed")
	assert_true(not rules.is_consumed(3), "the third piece is free")
	rules.release(1)
	rules.release(2)
	# The new piece (id 4) may now merge with piece 3: a chain.
	assert_true(rules.try_merge(4, 3, 3, 3), "chain merge after release")
	return true


func test_different_sizes_are_not_claimed() -> bool:
	var rules: MergeRules = _rules()
	assert_true(not rules.try_merge(1, 1, 2, 2), "plankton and shrimp do not merge")
	assert_true(not rules.is_consumed(1) and not rules.is_consumed(2), "nothing claimed")
	assert_true(not rules.try_merge(5, 3, 5, 3), "a piece cannot merge with itself")
	return true


func test_chain_scores_each_merge() -> bool:
	var rules: MergeRules = _rules()
	# plankton + plankton = shrimp (1), shrimp + shrimp = crab (3): 4 in total.
	var total: int = rules.score_for(rules.result_size(1)) + rules.score_for(rules.result_size(2))
	assert_eq(total, 4, "two chained merges score 1 + 3")
	return true


func test_midpoint_and_average_velocity() -> bool:
	assert_eq(MergeRules.midpoint(Vector2(0, 0), Vector2(10, 20)), Vector2(5, 10), "midpoint")
	assert_eq(MergeRules.average_velocity(Vector2(2, 0), Vector2(0, 4)), Vector2(1, 2), "velocity average")
	return true
