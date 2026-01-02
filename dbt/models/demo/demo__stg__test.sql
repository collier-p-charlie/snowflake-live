SELECT
    pk::VARCHAR(32) AS pk,
    column2::BIGINT AS column2,
    CASE
        WHEN column2 < 0  THEN false
        WHEN column2 >= 0 THEN true
    END             AS column3,
    updated_at
FROM
    {{ source('demo', 'test') }}
WHERE
    1 = 1
    {% if is_incremental() %}
        AND updated_at > (
            SELECT COALESCE(MAX(t.updated_at), 0) - 300  -- 5 minute time buffer, e.g. for streaming records
            FROM {{ this }} AS t
        )
    {% endif %}
