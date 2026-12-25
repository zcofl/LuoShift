"""Exercise fixture selection without modifying the checked-in examples."""
import unittest
from unittest.mock import patch

from jsonschema import ValidationError

import check_contracts


class ProfileFixtureTest(unittest.TestCase):
    def setUp(self):
        self.schema = check_contracts.validator("profile")
        self.profile = check_contracts.read("fixtures/profile.json")

    def test_profile_name_is_nonblank_and_single_line(self):
        for name in ("Office\n", "Office\r\n", "Home\nOffice", " \t "):
            with self.subTest(name=name):
                self.assertFalse(self.schema.is_valid({**self.profile, "name": name}))
        self.schema.validate({**self.profile, "name": "Office 工位"})

    def test_vpn_alias_uses_the_entire_key(self):
        def profile(alias):
            return {**self.profile, "vpns": {alias: {"control": "observed", "action": "keep"}}}

        for alias in ("primary\n", "wifi\n", "wifi", "a b", "_office", "a" * 65):
            with self.subTest(alias=alias):
                self.assertFalse(self.schema.is_valid(profile(alias)))
        self.schema.validate(profile("A_2-" + "a" * 60))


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
