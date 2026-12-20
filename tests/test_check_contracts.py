"""Exercise fixture selection without modifying the checked-in examples."""
import unittest
from unittest.mock import patch

from jsonschema import ValidationError

import check_contracts


class DecisionFixturesTest(unittest.TestCase):
    def assert_rejects_swap(self, target, other):
        read = check_contracts.read

        def swapped(path):
            if path == f"fixtures/{target}.json":
                return read(f"fixtures/{other}.json")
            return read(path)

        with patch.object(check_contracts, "read", swapped):
            with self.assertRaises(ValidationError):
                check_contracts.main()

    def test_rejects_recovery_rows_in_probes(self):
        self.assert_rejects_swap("probes", "recovery")

    def test_rejects_probe_rows_in_recovery(self):
        self.assert_rejects_swap("recovery", "probes")

    def assert_rejects_recovery_rows(self, rows, problem, row):
        read = check_contracts.read

        def edited(path):
            if path == "fixtures/recovery.json":
                return rows
            return read(path)

        with patch.object(check_contracts, "read", edited):
            with self.assertRaises(ValueError) as error:
                check_contracts.main()

        message = str(error.exception)
        self.assertIn(problem, message)
        for key in ("automatic", "original", "current"):
            self.assertIn(f"{key}={row[key]}", message)

    def test_rejects_missing_recovery_inputs(self):
        rows = check_contracts.read("fixtures/recovery.json")
        missing = rows.pop(1)
        self.assert_rejects_recovery_rows(rows, "missing input triples", missing)

    def test_rejects_conflicting_recovery_results(self):
        rows = check_contracts.read("fixtures/recovery.json")
        original = rows[2]
        rows.append({**original, "change": not original["change"]})
        self.assert_rejects_recovery_rows(rows, "duplicate input triples", original)


if __name__ == "__main__":
    unittest.main()
