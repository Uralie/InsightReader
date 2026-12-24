import cv2
import os
import time

import tempfile

def new_session():
    folder = tempfile.mkdtemp(prefix="scan-", dir=os.path.expanduser("~"))
    print("Saving pages in", folder)
    return folder


image_directory = new_session()

# Open the camera
cap = cv2.VideoCapture(0)

if not cap.isOpened():
    print("Error: Could not open camera.")
    exit()

# Create a named window for showing the preview
cv2.namedWindow("Camera Preview")

image_count = 0  # Initialize image counter
rotation_angle = 270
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
        else:
            # Increment the image counter
            image_count += 1

            # Save the frame as an image file
            filename = f"{image_directory}/image{image_count}.jpg"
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

# Release the camera and close all OpenCV windows
cap.release()
cv2.destroyAllWindows()
