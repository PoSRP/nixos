#!/usr/bin/env python3
import os
import sys
import subprocess
import argparse
from pathlib import Path

from PySide6.QtWidgets import QApplication, QWidget, QMessageBox, QDialog, QHBoxLayout, QPushButton
from PySide6.QtCore import Qt, QSize
from PySide6.QtGui import QPainter, QPixmap, QColor, QPen

RATIOS     = [("16x9", 16/9), ("16x10", 16/10)]
COLORS     = [QColor(255, 80, 80), QColor(80, 180, 255)]
CORNER_HIT = 12
NUDGE      = 10
MIN_W      = 100
IMG_EXTS   = {".jpg", ".jpeg", ".png"}
OPPOSITE   = {0: 2, 1: 3, 2: 0, 3: 1}


class Box:
    def __init__(self, tag, aspect_ratio):
        self.tag          = tag
        self.aspect_ratio = aspect_ratio
        self.w = self.h           = 0
        self.center_x = self.center_y = 0.0

    def reset(self, img_w, img_h):
        if img_w / img_h >= self.aspect_ratio:
            self.h = img_h; self.w = int(img_h * self.aspect_ratio)
        else:
            self.w = img_w; self.h = int(img_w / self.aspect_ratio)
        self.center_x, self.center_y = img_w / 2.0, img_h / 2.0

    def clamp(self, img_w, img_h):
        self.center_x = max(self.w / 2, min(img_w - self.w / 2, self.center_x))
        self.center_y = max(self.h / 2, min(img_h - self.h / 2, self.center_y))

    def crop_rect(self):
        return int(self.center_x - self.w / 2), int(self.center_y - self.h / 2), self.w, self.h

    def corners(self):
        x, y, w, h = self.crop_rect()
        return [(x, y), (x+w, y), (x+w, y+h), (x, y+h)]

    def to_display(self, scale, offset_x, offset_y):
        x, y, w, h = self.crop_rect()
        return int(x*scale)+offset_x, int(y*scale)+offset_y, int(w*scale), int(h*scale)


def is_output(path):
    return any(path.stem.endswith(f"_{tag}") for tag, _ in RATIOS)

def is_done(path):
    tag, _ = RATIOS[0]
    return (path.parent / f"{path.stem}_{tag}{path.suffix}").exists()

class PickTypeDialog(QDialog):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Wallpaper Crop")
        self.setWindowFlag(Qt.WindowType.Tool)
        self.choice = None
        layout = QHBoxLayout(self)
        self._buttons = []
        for label, value in [("File", "file"), ("Directory", "directory")]:
            button = QPushButton(label)
            button.clicked.connect(lambda checked, v=value: self._select(v))
            layout.addWidget(button)
            self._buttons.append(button)
        self.adjustSize()
        self.setFixedSize(self.sizeHint())
        self._buttons[0].setFocus()

    def _select(self, value):
        self.choice = value
        self.accept()

    def keyPressEvent(self, event):
        key = event.key()
        if key in (Qt.Key_Left, Qt.Key_Right):
            focused = self.focusWidget()
            index = self._buttons.index(focused) if focused in self._buttons else 0
            next_index = (index + (1 if key == Qt.Key_Right else -1)) % len(self._buttons)
            self._buttons[next_index].setFocus()
        elif key == Qt.Key_Escape:
            self.reject()
        else:
            super().keyPressEvent(event)


def build_queue(source_path, recrop):
    if source_path.is_file():
        return [source_path]
    paths = sorted(
        path for path in source_path.rglob("*")
        if path.suffix.lower() in IMG_EXTS and not is_output(path)
    )
    if not recrop:
        paths = [path for path in paths if not is_done(path)]
    return paths


class CropView(QWidget):
    def __init__(self, queue):
        super().__init__()
        self.queue    = queue
        self.idx      = 0
        self.boxes    = [Box(tag, aspect_ratio) for tag, aspect_ratio in RATIOS]
        self._scale   = 1.0
        self._offset_x = self._offset_y = 0
        self._drag    = None
        self._sel     = 0
        self._pending = []  # [(src, out, w, h, x, y), ...]
        self.setFocusPolicy(Qt.StrongFocus)
        self._load(0)

    def _load(self, idx):
        self.idx    = idx
        self.pixmap = QPixmap(str(self.queue[idx]))
        if self.pixmap.isNull():
            print(f"Skipping (failed to load): {self.queue[idx]}")
            self._advance()
            return
        self.img_w, self.img_h = self.pixmap.width(), self.pixmap.height()
        path = self.queue[idx]
        pending_by_tag = {
            entry[1].stem.rsplit("_", 1)[-1]: entry
            for entry in self._pending if entry[0] == path
        }
        for box in self.boxes:
            if box.tag in pending_by_tag:
                _, _, w, h, x, y = pending_by_tag[box.tag]
                box.w, box.h = w, h
                box.center_x, box.center_y = x + w / 2, y + h / 2
            else:
                box.reset(self.img_w, self.img_h)
        self.setWindowTitle(f"[{idx+1}/{len(self.queue)}]  {self.queue[idx].name}")
        self.update()

    def sizeHint(self):
        scale = min(1600 / self.img_w, 900 / self.img_h, 1.0)
        return QSize(int(self.img_w * scale), int(self.img_h * scale) + 28)

    def paintEvent(self, event):
        painter       = QPainter(self)
        display_w     = self.width()
        display_h     = self.height() - 28
        scaled        = self.pixmap.scaled(display_w, display_h, Qt.KeepAspectRatio, Qt.SmoothTransformation)
        offset_x      = (display_w - scaled.width())  // 2
        offset_y      = (display_h - scaled.height()) // 2
        painter.drawPixmap(offset_x, offset_y, scaled)
        scale         = scaled.width() / self.img_w
        self._scale   = scale
        self._offset_x = offset_x
        self._offset_y = offset_y

        for i, box in enumerate(self.boxes):
            x, y, w, h = box.to_display(scale, offset_x, offset_y)
            if i == self._sel:
                tint = QColor(COLORS[i]); tint.setAlpha(40)
                painter.fillRect(x, y, w, h, tint)
            line_width = 3 if i == self._sel else 2
            painter.setPen(QPen(COLORS[i], line_width))
            painter.setBrush(Qt.NoBrush)
            painter.drawRect(x, y, w, h)
            painter.drawText(x + 4, y + 16, box.tag)
            for corner_x, corner_y in box.corners():
                painter.fillRect(
                    int(corner_x*scale)+offset_x-5,
                    int(corner_y*scale)+offset_y-5,
                    10, 10, COLORS[i]
                )

        painter.fillRect(0, self.height()-28, self.width(), 28, QColor(20, 20, 20))
        painter.setPen(QColor(200, 200, 200))
        parts = [f"{box.tag}: {box.w}×{box.h} @({box.crop_rect()[0]},{box.crop_rect()[1]})" for box in self.boxes]
        painter.drawText(8, self.height()-8,
            "  |  ".join(parts) +
            "  |  1/2: select  |  arrows(+shift=1px)  |  Enter: accept  |  ,/.: back/forward  |  Esc: quit")

    def _hit(self, pos):
        box = self.boxes[self._sel]
        for corner_idx, (corner_x, corner_y) in enumerate(box.corners()):
            diff_x = int(corner_x*self._scale)+self._offset_x - pos.x()
            diff_y = int(corner_y*self._scale)+self._offset_y - pos.y()
            if abs(diff_x) < CORNER_HIT and abs(diff_y) < CORNER_HIT:
                return self._sel, corner_idx
        display_x, display_y, display_w, display_h = box.to_display(self._scale, self._offset_x, self._offset_y)
        if display_x <= pos.x() <= display_x+display_w and display_y <= pos.y() <= display_y+display_h:
            return self._sel, None
        return None

    def mousePressEvent(self, event):
        if event.button() != Qt.LeftButton:
            return
        hit = self._hit(event.position())
        if hit is not None:
            box_idx, corner_idx = hit
            self._drag = (box_idx, corner_idx, event.position(), self.boxes[box_idx].corners())

    def mouseMoveEvent(self, event):
        if self._drag is None:
            return
        box_idx, corner_idx, start, orig_corners = self._drag
        box     = self.boxes[box_idx]
        delta_x = (event.position().x() - start.x()) / self._scale
        delta_y = (event.position().y() - start.y()) / self._scale

        if corner_idx is None:
            orig_cx       = (orig_corners[0][0] + orig_corners[2][0]) / 2
            orig_cy       = (orig_corners[0][1] + orig_corners[2][1]) / 2
            box.center_x  = orig_cx + delta_x
            box.center_y  = orig_cy + delta_y
        else:
            fixed_x, fixed_y = orig_corners[OPPOSITE[corner_idx]]
            mouse_x = orig_corners[corner_idx][0] + delta_x
            new_w   = max(MIN_W, min(self.img_w, abs(mouse_x - fixed_x)))
            new_h   = int(new_w / box.aspect_ratio)
            if new_h > self.img_h:
                new_h = self.img_h; new_w = int(new_h * box.aspect_ratio)
            box.w   = new_w
            box.h   = new_h
            sign_x  = 1 if corner_idx in (1, 2) else -1
            sign_y  = 1 if corner_idx in (2, 3) else -1
            box.center_x = fixed_x + sign_x * new_w / 2
            box.center_y = fixed_y + sign_y * new_h / 2

        box.clamp(self.img_w, self.img_h)
        self.update()

    def mouseReleaseEvent(self, event):
        self._drag = None

    def keyPressEvent(self, event):
        key  = event.key()
        step = 1 if event.modifiers() & Qt.ShiftModifier else NUDGE

        if key in (Qt.Key_Return, Qt.Key_Enter):
            self._accept(); return
        if key in (Qt.Key_Period, Qt.Key_N, Qt.Key_Space):
            self._advance(); return
        if key in (Qt.Key_Comma, Qt.Key_P, Qt.Key_Backspace):
            self._back(); return
        if key == Qt.Key_Escape:
            self.close(); return
        if key == Qt.Key_1:
            self._sel = 0; self.update(); return
        if key == Qt.Key_2:
            self._sel = 1; self.update(); return

        deltas = {Qt.Key_Left: (-step, 0), Qt.Key_Right: (step, 0),
                  Qt.Key_Up: (0, -step),   Qt.Key_Down:  (0,  step)}
        if key in deltas:
            delta_x, delta_y = deltas[key]
            box = self.boxes[self._sel]
            box.center_x += delta_x; box.center_y += delta_y; box.clamp(self.img_w, self.img_h)
            self.update()

    def _back(self):
        if self.idx == 0:
            return
        self._load(self.idx - 1)

    def _accept(self):
        path = self.queue[self.idx]
        self._pending = [entry for entry in self._pending if entry[0] != path]
        for box in self.boxes:
            x, y, w, h = box.crop_rect()
            out = path.parent / f"{path.stem}_{box.tag}{path.suffix}"
            self._pending.append((path, out, w, h, x, y))
        self._advance()

    def _advance(self):
        if self.idx + 1 < len(self.queue):
            self._load(self.idx + 1)
        else:
            self._finish()

    def _finish(self):
        if not self._pending:
            self.close()
            return
        dialog = QMessageBox(self)
        dialog.setWindowTitle("Write crops?")
        dialog.setText(f"Write {len(self._pending)} crop(s) to disk?")
        dialog.setStandardButtons(QMessageBox.Ok | QMessageBox.Cancel)
        dialog.setStyleSheet("QDialogButtonBox { alignment: center; }")
        if dialog.exec() == QMessageBox.Ok:
            for src, out, w, h, x, y in self._pending:
                subprocess.run(
                    ["ffmpeg", "-loglevel", "error", "-y",
                     "-i", str(src), "-vf", f"crop={w}:{h}:{x}:{y}",
                     "-qscale:v", "2", str(out)],
                    check=True,
                )
                print(f"Saved: {out}")
        self.close()


parser = argparse.ArgumentParser(description="Wallpaper crop tool")
parser.add_argument("path", nargs="?", help="Image file or directory")
parser.add_argument("--recrop", action="store_true",
                    help="Include images that have already been cropped")
args = parser.parse_args()
app  = QApplication(sys.argv)

if args.path:
    source_path = Path(args.path)
else:
    type_dialog = PickTypeDialog()
    if not type_dialog.exec():
        sys.exit(0)

    if type_dialog.choice == "file":
        result = subprocess.run(
            ["kdialog", "--getopenfilename", str(Path.home()),
             "*.jpg *.jpeg *.png|Images"],
            capture_output=True, text=True)
    else:
        result = subprocess.run(
            ["kdialog", "--getexistingdirectory", str(Path.home())],
            capture_output=True, text=True)

    picked = result.stdout.strip()
    if not picked:
        sys.exit(0)
    source_path = Path(picked)

queue = build_queue(source_path, args.recrop)

if not queue:
    print("No images to process.")
    sys.exit(0)

print(f"{len(queue)} image(s) to process.")
widget = CropView(queue)
widget.show()
sys.exit(app.exec())
