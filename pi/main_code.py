import cv2
import os
from rawText_to_firebase import OCRFirebaseUploader

import tempfile

def new_session():
    folder = tempfile.mkdtemp(prefix="scan-", dir=os.path.expanduser("~"))
    print("Saving pages in", folder)
    return folder


image_directory = new_session()
firebase_url = os.getenv("FIREBASE_DATABASE_URL")

# Create an instance of the OCRFirebaseUploader class
ocr_uploader = OCRFirebaseUploader(firebase_url)

# Open the camera
cap = cv2.VideoCapture(0)

if not cap.isOpened():
    print("Error: Could not open camera.")
    exit()

# Create a named window for showing the preview
cv2.namedWindow("Camera Preview")

image_count = 0  # Initialize image counter
rotation_angle = 180
scale_factor = 0.3  # Scale factor for reducing the preview size (0.5 = 50% of original size)

while True:
    # Capture frame-by-frame
    ret, frame = cap.read()

    if not ret:
        print("Error: Could not read frame.")
        break

    # Rotate the frame if needed
    if rotation_angle == 90:
        frame = cv2.rotate(frame, cv2.ROTATE_90_CLOCKWISE)
    elif rotation_angle == 180:
        frame = cv2.rotate(frame, cv2.ROTATE_180)
    elif rotation_angle == 270:
        frame = cv2.rotate(frame, cv2.ROTATE_90_COUNTERCLOCKWISE)

    # Resize the frame for the preview
    small_frame = cv2.resize(frame, None, fx=scale_factor, fy=scale_factor, interpolation=cv2.INTER_AREA)

    # Show the live preview
    cv2.imshow("Camera Preview", small_frame)

    # Check for key press
    key = cv2.waitKey(1) & 0xFF
    if key != 255:  # Check if any key is pressed
        if key == ord('q'):
            break
        elif key == ord('c'):
            # Increment the image counter
            image_count += 1

            # Save the frame as an image file
            filename = f"{image_directory}/image{image_count}.jpg"  # Adjust the path as needed
            if not cv2.imwrite(filename, frame):
                print("Could not save frame")
                continue
            print(f"Photo captured and saved as '{filename}'.")

            # Shutter black frame effect
            black_frame = frame.copy()
            black_frame[:, :] = 0  # Set all pixels to black
            cv2.imshow("Camera Preview", black_frame)
            cv2.waitKey(300)  # Display shutter effect for 300 milliseconds

            # Return and show live feed of camera
            cv2.imshow("Camera Preview", small_frame)

        elif key == ord(' '):  # If spacebar is pressed
            print("Running OCR on captured images...")
            try:
                sent = ocr_uploader.process_directory_and_upload(image_directory)
                print("Scan uploaded" if sent else "Local preview only")
            except Exception as exc:
                print("Scan failed", type(exc).__name__, "Check images and settings.")
        elif key == ord('d'):
            image_directory = new_session()
            image_count = 0

cap.release()
cv2.destroyAllWindows()
