"""Unit tests for the C7 Level 1 password policy (no database required)."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from policy import MAX_LENGTH, MIN_LENGTH, check_password  # noqa: E402

COMMON = {"password123", "qwertyuiop12"}
in_corpus = COMMON.__contains__


class PolicyTest(unittest.TestCase):

    def test_compliant_password_accepted(self):
        self.assertEqual(check_password("2402540@SIT.singaporetech.edu.sg",
                                        "admin", in_corpus), [])

    def test_too_short_rejected(self):
        self.assertTrue(check_password("a" * (MIN_LENGTH - 1), "u", in_corpus))

    def test_minimum_length_accepted(self):
        self.assertEqual(check_password("a" * MIN_LENGTH, "u", in_corpus), [])

    def test_maximum_length_accepted(self):
        self.assertEqual(check_password("a" * MAX_LENGTH, "u", in_corpus), [])

    def test_over_maximum_rejected(self):
        self.assertTrue(check_password("a" * (MAX_LENGTH + 1), "u", in_corpus))

    def test_common_password_rejected(self):
        self.assertTrue(check_password("password123", "u", in_corpus))

    def test_password_equal_to_username_rejected(self):
        self.assertTrue(check_password("Shakeel12345", "shakeel12345", in_corpus))

    def test_spaces_and_unicode_allowed(self):
        """C7 requires all printable characters, including spaces, to work."""
        self.assertEqual(check_password("correct horse battery", "u", in_corpus), [])
        self.assertEqual(check_password("passphrase-with-café", "u", in_corpus), [])

    def test_no_composition_rules(self):
        """A long all-lowercase passphrase must NOT be rejected."""
        self.assertEqual(check_password("thisisalllowercase", "u", in_corpus), [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
