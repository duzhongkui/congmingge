"""Run with the optional tools/requirements-hints.txt environment."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from hint_audit import evaluate
from hint_cases import starting_points
from verify_solutions import solve


def move(digit=0, cases=0):
    kind = "single" if digit else ("contradiction" if cases else "lock")
    return [kind, 0, digit, {"0": [digit or 2]}, cases, 1, 0, False, False]


class HintAudit(unittest.TestCase):
    def test_unique_and_nonunique(self):
        self.assertEqual(solve(2, [["1", [0]], ["2", [1]], ["2÷", [2, 3]]]), [1, 2, 2, 1])
        with self.assertRaisesRegex(ValueError, "multiple solutions"):
            solve(2, [["3+", [0, 1]], ["2×", [2, 3]]])
        with self.assertRaisesRegex(ValueError, "no solution"):
            solve(2, [["1", [0]], ["1", [1]], ["1−", [2, 3]]])

    def test_division_must_be_exact(self):
        # 3 / 2 rounded down would incorrectly allow the first cage.
        cages = [["1÷", [2, 1]]] + [[str(d), [i]] for i, d in
                                      enumerate([1, 2, 3, 2, 3, 1, 3, 1, 2]) if i not in (1, 2)]
        with self.assertRaisesRegex(ValueError, "no solution"):
            solve(3, cages)

    def test_reject_wrong_fill_and_secondary_erasure(self):
        with self.assertRaisesRegex(ValueError, "invalid placement"):
            evaluate("test", [move(2)], True, [1, 2])
        bad = move()
        bad[3]["1"] = [2]
        with self.assertRaisesRegex(ValueError, "removed solution"):
            evaluate("test", [bad], True, [1, 2])

    def test_flag_run_and_jump_before_first_edit(self):
        moves = [move(), move(1), move(cases=2)] + [move()] * 5
        stats = evaluate("test", moves, False, [1])
        self.assertCountEqual(stats["flags"], ["stalled", "branches", "long_chain"])
        self.assertEqual(starting_points(moves), [2, 6, 2])


if __name__ == "__main__":
    unittest.main()
