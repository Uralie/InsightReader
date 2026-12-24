# Transcribed from Figure 5 of the lab report. Not the keyboard demo.
import os
import time
import cv2
from collections import deque

CAM_INDEX = 0
SAVE_DIR = "captured_pages"
RESOLUTION = (1280, 720)
FPS_TARGET = 15
DIFF_THRESH = 4.0
STABLE_FRAMES_N = 10
MIN_INTERVAL = 1.0
EXTRA_DELAY = 0.2

os.makedirs(SAVE_DIR, exist_ok=True)
cap = cv2.VideoCapture(CAM_INDEX)
cap.set(cv2.CAP_PROP_FRAME_WIDTH, RESOLUTION[0])
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, RESOLUTION[1])
cap.set(cv2.CAP_PROP_FPS, FPS_TARGET)
for _ in range(10):
    cap.read()

def read_gray():
    ok, frame = cap.read()
    if not ok: return None, None
    gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (9, 9), 0)
    return frame, gray

def score(prev, curr):
    return cv2.absdiff(prev, curr).mean()

page = 0
last_ts = 0
queue = deque(maxlen=STABLE_FRAMES_N)
state = "moving"
prev_bgr, prev_gray = read_gray()

while True:
    bgr, gray = read_gray()
    if bgr is None: continue
    s = score(prev_gray, gray)
    stable = s < DIFF_THRESH
    queue.append(stable)
    new_state = "stable" if len(queue) == STABLE_FRAMES_N and all(queue) else "moving"
    cv2.imshow("Preview", bgr)
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break
    if state != "stable" and new_state == "stable":
        now = time.time()
        if now - last_ts > MIN_INTERVAL:
            time.sleep(EXTRA_DELAY)
            ok, still = cap.read()
            if ok:
                page += 1
                cv2.imwrite(os.path.join(SAVE_DIR, f"page_{page:04d}.jpg"), still)
                last_ts = now
                print(f"Saved page {page}")
    state = new_state
    prev_gray = gray

cap.release()
cv2.destroyAllWindows()
