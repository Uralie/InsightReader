"""Offline tests for the replacement. No network or credentials needed."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch
from rawText_to_firebase import OCRFirebaseUploader, extract


class ReaderTests(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name)

    def test_empty_folder(self):
        with self.assertRaises(ValueError):
            extract(self.path)

    @patch("subprocess.run")
    def test_blank(self, run):
        (self.path / "image1.jpg").touch()
        run.return_value.stdout = " "
        with self.assertRaises(ValueError):
            extract(self.path)

    @patch("subprocess.run")
    def test_upload(self, run):
        for name in ["image10.jpg", "image2.jpg", "unrelated.jpg"]:
            (self.path / name).touch()
        run.side_effect = [Mock(stdout="Zebra"), Mock(stdout="Apple")]
        admin = Mock()
        with patch.dict("sys.modules", {"firebase_admin": admin}):
            reader = OCRFirebaseUploader("https://example.invalid")
            self.assertTrue(reader.process_directory_and_upload(self.path))
        self.assertEqual([Path(c.args[0][1]).name for c in run.call_args_list],
                         ["image2.jpg", "image10.jpg"])
        admin.db.reference.assert_called_once_with(
            "insightReader/current/rawText", app=reader.app)
        admin.db.reference.return_value.set.assert_called_once_with("Zebra\n\nApple")


if __name__ == "__main__":
    unittest.main()
