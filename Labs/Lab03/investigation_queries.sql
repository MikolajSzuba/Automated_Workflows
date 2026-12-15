-- Write your own diagnostic SQL for the five new tables.
-- One worked example follows. Add your case queries below it.
SELECT r.run_id,r.command,a.item_id,a.asset_key,s.aoi_key,d.status,d.stage,
       d.network_bytes,d.http_status,d.error_code,d.error_message
FROM download_attempts d JOIN runs r ON r.run_id=d.run_id
JOIN subset_requests s ON s.subset_id=d.subset_id
JOIN assets a ON a.asset_id=s.asset_id
ORDER BY d.started_at,d.attempt_id;

SELECT
    a.item_id,
    a.asset_key,
    d.network_bytes AS http_bytes,
    ar.size_bytes AS file_bytes,
    ar.sha256,
    l.local_path,
    l.status AS location_status,
    l.checked_at
FROM subset_requests AS s
JOIN assets AS a
    ON a.asset_id = s.asset_id
JOIN artifacts AS ar
    ON ar.artifact_id = s.latest_artifact_id
    AND ar.subset_id = s.subset_id
JOIN download_attempts AS d
    ON d.attempt_id = ar.created_by_attempt_id
    AND d.subset_id = ar.subset_id
LEFT JOIN artifact_locations AS l
    ON l.artifact_id = ar.artifact_id
ORDER BY a.asset_key;

-- Case A: show failed band, partial success and the later recovery history.

-- Failure case A: state before recovery
SELECT
    r.run_id,
    r.status AS run_status,
    a.asset_key,
    d.status AS attempt_status,
    d.stage,
    d.network_bytes,
    d.error_code,
    d.error_message
FROM download_attempts AS d
JOIN runs AS r ON r.run_id = d.run_id
JOIN subset_requests AS s ON s.subset_id = d.subset_id
JOIN assets AS a ON a.asset_id = s.asset_id
ORDER BY d.started_at;

-- Case B: show successful historical acquisition but current missing/corrupt location.

SELECT
    r.run_id,
    r.command,
    r.status AS run_status,
    a.asset_key,
    d.status AS attempt_status,
    d.stage,
    d.network_bytes,
    d.artifact_id,
    d.error_code,
    d.error_message
FROM download_attempts AS d
JOIN runs AS r
    ON r.run_id = d.run_id
JOIN subset_requests AS s
    ON s.subset_id = d.subset_id
JOIN assets AS a
    ON a.asset_id = s.asset_id
ORDER BY d.started_at, d.attempt_id;

-- AOI identity: show one source band with separate requests for two AOIs.
