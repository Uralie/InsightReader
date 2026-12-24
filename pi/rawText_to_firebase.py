"""Replacement for the missing Pi module. Uses Tesseract and Firebase Admin."""
from pathlib import Path
import re
import subprocess


def extract(directory):
    pages = []
    for path in Path(directory).iterdir():
        match = re.fullmatch(r'image([0-9]+)\.jpg', path.name, re.I)
        if match and path.is_file() and not path.is_symlink():
            pages.append((int(match[1]), path))
    if not pages:
        raise ValueError("Capture a page before running OCR.")
    result = []
    for _, path in sorted(pages):
        text = subprocess.run(
            ["tesseract", str(path.resolve()), "stdout", "-l", "eng"],
            capture_output=True, text=True, check=True, timeout=90
        ).stdout.strip()
        if not text:
            raise ValueError(f"No readable text in {path.name}. Check focus and exposure.")
        result.append(text)
    return "\n\n".join(result)


class OCRFirebaseUploader:
    def __init__(self, firebase_url):
        self.url = firebase_url
        self.app = None

    def process_directory_and_upload(self, directory):
        text = extract(directory)
        if not self.url:
            print(text)
            return False
        import firebase_admin
        from firebase_admin import db
        if self.app is None:
            self.app = firebase_admin.initialize_app(
                options={"databaseURL": self.url}, name="insight-reader")
        # Replace only this prototype's current scan. Keep page order in one string.
        db.reference("insightReader/current/rawText", app=self.app).set(text)
        return True


if __name__ == "__main__":
    import sys
    print(extract(sys.argv[1]))
