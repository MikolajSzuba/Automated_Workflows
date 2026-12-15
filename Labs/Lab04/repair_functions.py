"""Three plausible implementations to investigate and repair. No syntax puzzles."""
import hashlib
import json
import numpy as np

def make_request_spec(science, inputs, environment, runtime):
    """Return (normalized_spec, fingerprint). Read the contract before editing."""
    # It remembers enough to run once. Does it identify the calculation reliably?

    def normalize(x):
        if isinstance(x, dict):
            return {k: normalize(v) for k, v in x.items()}
        elif isinstance(x, list):
            return [normalize(i) for i in x]
        elif isinstance(x, float) and x.is_integer():
            return int(x)
        else:
            return x

    setings = {
        key: value
        for key, value in science.items()
        if key not in ('stage', 'inputs')
    }

    input_list = []

    for role in ("red", "nir"):
        record = inputs[role]
        input_list.append({
            "role": role,
            "artifact_id": record["artifact_id"],
            "sha256": record["sha256"],
            "size_bytes": record["size_bytes"],
            "raster": record["raster"],
            "lineage": record["lineage"],
        }
        )

    spec = {
        "equivalence_policy": "exact_environment_v1",
        'stage': science['stage'], 
        'settings': normalize(setings),
        'inputs': normalize(input_list),
        "environment": normalize(environment),
    }
    normalized_json = json.dumps(spec, sort_keys=True, separators=(',', ':'), allow_nan=False)

    fingerprint = hashlib.sha256(normalized_json.encode()).hexdigest()

    return spec, fingerprint

def validate_pair(red, nir):
    """Raise ValueError if metadata cannot justify a red/NIR calculation."""
    # Both arrays have the same size, so this seems safe at first glance.

    if red["lineage"]["asset_key"] != "red":
        raise ValueError("First input is not red")

    if nir["lineage"]["asset_key"] != "nir":
        raise ValueError("Second input is not nir")

    lineage_keys = (
        "collection",
        "item_id",
        "aoi_key",
        "aoi",
        "recipe_version",
    )
    for key in lineage_keys:
        if red["lineage"][key] != nir["lineage"][key]:
            raise ValueError(f"Different {key}")

    raster_keys = ("crs", "shape", "transform")
    for key in raster_keys:
        if red["raster"][key] != nir["raster"][key]:
            raise ValueError(f"Different raster {key}")

    for record in (red, nir):
        scale = record["raster"]["scale"]
        offset = record["raster"]["offset"]

        if not isinstance(scale, (int, float)):
            raise ValueError("Scale is not a number")

        if not np.isfinite(scale) or scale <= 0:
            raise ValueError("Scale must be finite and positive")

        if not isinstance(offset, (int, float)):
            raise ValueError("Offset is not a number")

        if not np.isfinite(offset):
            raise ValueError("Offset must be finite")
    
    if red['raster']['shape'] != nir['raster']['shape']:
        raise ValueError('Input shapes differ')


def calculate_ndvi(red, nir, red_meta, nir_meta, epsilon):
    """Return float32 NDVI; invalid pixels must be NaN. Inputs are stored DN."""
    # Shared scaling cancels in a ratio. Is that the whole calibration here?
    invalid = np.zeros(red.shape, dtype=bool)

    if red_meta["nodata"] is not None:
        invalid |= red == red_meta["nodata"]

    if nir_meta["nodata"] is not None:
        invalid |= nir == nir_meta["nodata"]

    red_float = red.astype("float64")
    nir_float = nir.astype("float64")

    red_reflectance = (
        red_float * red_meta["scale"]
        + red_meta["offset"]
    )

    nir_reflectance = (
        nir_float * nir_meta["scale"]
        + nir_meta["offset"]
    )

    denominator = nir_reflectance + red_reflectance

    invalid |= np.abs(denominator) <= epsilon

    invalid |= ~np.isfinite(denominator)

    result = np.full(
        red.shape,
        np.nan,
        dtype="float32",
    )

    valid = ~invalid

    result[valid] = (
        nir_reflectance[valid] - red_reflectance[valid]
    ) / denominator[valid]

    return result

