#!/usr/bin/env python3
"""
ForgeAI PyTorch & NumPy Weight Bridge
-------------------------------------
Converts weights between PyTorch state dicts / NumPy arrays and ForgeAI binary weight files (.bin / .meta).

Enables transfer learning: train models in Python (GPU/CPU), save weights to ForgeAI format,
and execute in MetaTrader 5 without DLLs or external Python runtimes.
"""

import sys
import os
import struct
import json
import argparse
from pathlib import Path

def export_numpy_to_forgeai(weights_dict, output_bin_path, output_meta_path=None):
    """
    Exports a dictionary of NumPy weight matrices to ForgeAI binary .bin format.

    weights_dict format:
    {
      "layer_1_weights": np.ndarray(rows, cols),
      "layer_1_biases": np.ndarray(size,),
      ...
    }
    """
    import numpy as np

    buffer = bytearray()
    layer_info = []

    for name, arr in weights_dict.items():
        arr_np = np.asarray(arr, dtype=np.float64)
        shape = list(arr_np.shape)

        # Flatten array into row-major order doubles
        flat = arr_np.flatten()
        count = len(flat)

        # Write count of elements (int32) and double values (float64)
        buffer.extend(struct.pack('<i', count))
        for val in flat:
            buffer.extend(struct.pack('<d', float(val)))

        layer_info.append({"name": name, "shape": shape, "count": count})

    with open(output_bin_path, "wb") as f:
        f.write(buffer)

    if output_meta_path:
        meta_data = {
            "format": "ForgeAI_Binary_v2",
            "layers": layer_info,
            "total_bytes": len(buffer)
        }
        with open(output_meta_path, "w", encoding="utf-8") as f:
            json.dump(meta_data, f, indent=2)

    print(f"[+] Successfully exported {len(weights_dict)} weight tensors to {output_bin_path} ({len(buffer)} bytes)")

def read_forgeai_to_numpy(input_bin_path, layer_shapes=None):
    """
    Reads a ForgeAI binary file into a list of NumPy arrays.
    """
    import numpy as np

    if not os.path.exists(input_bin_path):
        raise FileNotFoundError(f"Binary file not found: {input_bin_path}")

    tensors = []
    with open(input_bin_path, "rb") as f:
        data = f.read()

    pos = 0
    tensor_idx = 0
    while pos < len(data):
        if pos + 4 > len(data):
            break
        count = struct.unpack('<i', data[pos:pos+4])[0]
        pos += 4

        expected_bytes = count * 8
        if pos + expected_bytes > len(data):
            raise ValueError(f"Corrupted bin file at tensor index {tensor_idx}")

        doubles = struct.unpack(f'<{count}d', data[pos:pos+expected_bytes])
        pos += expected_bytes

        arr = np.array(doubles, dtype=np.float64)
        if layer_shapes and tensor_idx < len(layer_shapes):
            arr = arr.reshape(layer_shapes[tensor_idx])

        tensors.append(arr)
        tensor_idx += 1

    return tensors

def main():
    parser = argparse.ArgumentParser(description="ForgeAI PyTorch / NumPy Weight Bridge CLI")
    parser.add_argument("--action", choices=["export", "inspect"], required=True, help="Action to perform")
    parser.add_argument("--bin", required=True, help="Path to output/input .bin file")
    parser.add_argument("--meta", help="Path to output/input .meta file")

    args = parser.parse_args()

    if args.action == "inspect":
        tensors = read_forgeai_to_numpy(args.bin)
        print(f"[+] Inspected {args.bin}: Found {len(tensors)} tensors")
        for idx, t in enumerate(tensors):
            print(f"  Tensor {idx}: shape={t.shape}, dtype={t.dtype}, min={t.min():.4f}, max={t.max():.4f}")

if __name__ == "__main__":
    main()
