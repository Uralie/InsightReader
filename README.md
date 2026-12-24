# Insight Reader

A mechanical page turner and reading app for people who have trouble handling a printed book. A friction wheel pushes a sheet toward the spine. A servo arm catches the bend and sweeps the sheet across.

## Two prototypes

The first version used a fixed camera support. The second put the camera on a wheeled carriage that I could reposition along rails. I tested the camera and reading software separately from the turning mechanism.

Five 30-second trials produced eight missed or multiple-sheet turns. In a separate test, text recognition peaked at 91% at the middle camera exposure setting. Those results describe the original test setup.

## Source guide

- **button/** contains the button-triggered Arduino sketch with a missing semicolon corrected.
- **servo-motor-arduino/** and **Report/** contain transcriptions from the original screenshot and lab report. The two timing sketches show experiments. The exact sketch used during the recorded trials is unconfirmed.
- **pi/** contains Raspberry Pi capture, OCR and tests. The missing upload module was reconstructed with AI assistance after the experiments. The revised scripts save each session separately.
- **lib/** contains the Flutter interface, text processing, speech controls and word highlighting. The updated reader consumes a single ordered batch from the Pi.

## Try text recognition locally

Install Python 3 and the Tesseract command-line program with English language data. Place a few upright printed page images named image1.jpg, image2.jpg and so on in a folder called pages. Run from the project root.

    python3 pi/rawText_to_firebase.py pages

This command runs locally without a camera, account or network. Run the offline tests with the following command.

    python3 pi/test_reader.py

For a USB camera and desktop preview, install the packages in pi/requirements.txt and run python3 pi/main_code.py. C captures a frame, Space processes the batch, D starts a new folder and Q quits. The camera orientation assumes the original mount.

## Public source edition

This snapshot excludes private history, credentials, and captured pages. It includes the original logo and Flutter platform projects for Android, iOS, Linux, macOS, web and Windows. The camera workflow defaults to local OCR. Only configure FIREBASE_DATABASE_URL for a dedicated private database with appropriate access rules and server-side application default credentials. Uploading replaces the current batch at insightReader/current/rawText.

Run `flutter pub get` from the root. Supply your own matching Firebase configuration locally before launching the app. Android expects `android/app/google-services.json`. Run `flutter test` to check the splash screen without Firebase. The original project targeted Android. Other platforms have not been tested. The prototype lacks a full sign-in flow. Keep database rules restricted. The public version removes bundled key loading and direct provider authorization. Its analysis controls require a separately configured HTTPS READER_GATEWAY with a compatible chat completion response. The gateway, authentication and private configuration are excluded. The updated hardware-to-app workflow has not been tested end to end.
