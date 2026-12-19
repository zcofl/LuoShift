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


if __name__ == "__main__":
    unittest.main()
