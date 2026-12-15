-- Write and retain your diagnostic queries here. Use the notebook questions.
-- Enable enforcement when opening your own SQLite session:
PRAGMA foreign_keys = ON;

-- Q1. List requests with their number of attempts, grouped by outcome.

SELECT
    request.request_id,
    attempt.status,
    COUNT(attempt.attempt_id) AS attempt_count

FROM processing_requests AS request

LEFT JOIN processing_attempts AS attempt
    ON attempt.request_id = request.request_id

GROUP BY
    request.request_id,
    attempt.status

ORDER BY
    request.request_id,
    attempt.status;

-- Q2. Starting from an NDVI artifact ID, find its successful producing attempt,
-- normalized request, each input role, original Lab 3 subset, scene, band and AOI.

SELECT
    output_artifact.artifact_id AS ndvi_artifact_id,
    attempt.attempt_id AS producing_attempt_id,
    attempt.status AS attempt_status,
    request.request_id,
    request.normalized_json,

    input_link.role AS input_role,
    input_artifact.artifact_id AS input_artifact_id,
    input_artifact.sha256 AS input_sha256,

    source_artifact.artifact_id AS lab03_artifact_id,
    source_artifact.subset_id,

    subset.aoi_json,
    subset.recipe_version,

    asset.collection,
    asset.item_id,
    asset.asset_key,
    asset.source_url

FROM processing_artifacts AS output_artifact

JOIN processing_outputs AS output_link
    ON output_link.artifact_id = output_artifact.artifact_id

JOIN processing_attempts AS attempt
    ON attempt.attempt_id = output_link.attempt_id

JOIN processing_requests AS request
    ON request.request_id = attempt.request_id

JOIN processing_inputs AS input_link
    ON input_link.request_id = request.request_id

JOIN processing_artifacts AS input_artifact
    ON input_artifact.artifact_id = input_link.artifact_id

JOIN artifacts AS source_artifact
    ON source_artifact.artifact_id =
       input_artifact.source_artifact_id

JOIN subset_requests AS subset
    ON subset.subset_id = source_artifact.subset_id

JOIN assets AS asset
    ON asset.asset_id = subset.asset_id

WHERE output_artifact.artifact_id = ?
  AND attempt.status = 'succeeded'

ORDER BY input_link.role;

-- Q3. Find failed/interrupted attempts with stage and error; retain recovery rows.

SELECT
    attempt.attempt_id,
    attempt.status AS attempt_status,
    attempt.stage,
    attempt.error_code,
    input.role AS missing_role,
    artifact.artifact_id,
    location.local_path,
    location.status AS location_status

FROM processing_attempts AS attempt

JOIN processing_inputs AS input
    ON input.request_id = attempt.request_id

JOIN processing_artifacts AS artifact
    ON artifact.artifact_id = input.artifact_id

JOIN processing_artifact_locations AS location
    ON location.artifact_id = artifact.artifact_id

WHERE attempt.status = 'failed'
  AND location.status = 'missing';

-- Q4. Find succeeded attempts whose returned artifact has no available location.
-- Explain why SQL alone cannot prove current filesystem availability.

-- Q5. Find running attempts and inspect temp/final path, receipt and output links.

-- Q6. Compare original calibration metadata with the reviewed configuration.
