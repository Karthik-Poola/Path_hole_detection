#!/usr/bin/env python3
"""
Monitor training progress
"""

import os
import time
from pathlib import Path

print("Training Progress Monitor")
print("="*60)

training_dir = Path("p:/pothole_app/yolo_runs/final_pothole_v2")

while True:
    if training_dir.exists():
        # Check for results.csv which gets updated during training
        results_file = training_dir / "results.csv"
        weights_dir = training_dir / "weights"
        
        if results_file.exists():
            # Count lines to get epoch progress
            try:
                with open(results_file) as f:
                    lines = f.readlines()
                epoch = len(lines) - 1  # -1 for header
                print(f"[TRAINING IN PROGRESS]")
                print(f"Current epoch: {epoch}/100")
                
                # Show latest metrics
                if epoch > 0:
                    last_line = lines[-1].strip()
                    metrics = last_line.split(',')
                    if len(metrics) > 2:
                        print(f"Latest loss (mbox): {metrics[1] if len(metrics) > 1 else 'N/A'}")
                
            except:
                pass
        
        if (weights_dir / "best.pt").exists():
            size_mb = (weights_dir / "best.pt").stat().st_size / (1024*1024)
            print(f"Best model saved: {size_mb:.1f} MB")
        
        if (weights_dir / "last.pt").exists():
            mtime = (weights_dir / "last.pt").stat().st_mtime
            age_sec = time.time() - mtime
            print(f"Last updated: {age_sec:.0f} seconds ago")
    else:
        print("Training directory not yet created. Starting soon...")
    
    print("-"*60)
    time.sleep(10)
