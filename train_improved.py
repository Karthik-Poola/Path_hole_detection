
from ultralytics import YOLO

# Load pretrained YOLOv8s
model = YOLO("yolov8s.pt")

# Train on pothole dataset (with more epochs for better accuracy)
results = model.train(
    data="p:/pothole_app/synthetic_pothole_data/data.yaml",
    epochs=200,
    imgsz=640,
    batch=32,
    patience=30,
    device=0,
    project="p:/pothole_app/yolo_runs",
    name="improved_pothole",
    exist_ok=True,
    save=True,
    save_period=50,
    augment=True,
    mosaic=1.0,
    flipud=0.5,
    fliplr=0.5,
    degrees=10,
    translate=0.1,
    scale=0.5,
    hsv_h=0.015,
    hsv_s=0.7,
    hsv_v=0.4
)

print(f"Training complete! Best model at: {model.trainer.best}")

# Export to TFLite for mobile/edge deployment
print("Exporting to TFLite format...")
model = YOLO(model.trainer.best)
model.export(format="tflite", imgsz=640)

print("SUCCESS: Model exported to TFLite format!")
