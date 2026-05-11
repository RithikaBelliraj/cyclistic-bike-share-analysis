/* =========================================================
Cyclistic Bike Share Analysis
Objective: Analyze casual and member rider behavior to identify membership conversion opportunities.
SQL Queries: Data Cleaning, Transformation & Analysis
Analyst: Rithika
Tools Used: BigQuery SQL
========================================================= */

/* =========================================================
STEP 1 — DATA CLEANING (2020 DATA)
========================================================= */

-- Check for NULL values

SELECT
    COUNTIF(ride_id IS NULL) AS missing_ride_id,
    COUNTIF(rideable_type IS NULL) AS missing_rideable_type,
    COUNTIF(started_at IS NULL) AS missing_started_at,
    COUNTIF(ended_at IS NULL) AS missing_ended_at,
    COUNTIF(start_station_name IS NULL) AS missing_start_station_name,
    COUNTIF(start_station_id IS NULL) AS missing_start_station_id,
    COUNTIF(end_station_name IS NULL) AS missing_end_station_name,
    COUNTIF(end_station_id IS NULL) AS missing_end_station_id,
    COUNTIF(start_lat IS NULL) AS missing_start_lat,
    COUNTIF(start_lng IS NULL) AS missing_start_lng,
    COUNTIF(end_lat IS NULL) AS missing_end_lat,
    COUNTIF(end_lng IS NULL) AS missing_end_lng,
    COUNTIF(member_casual IS NULL) AS missing_member_casual
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data`;

-- NULL values were identified in a single row affecting end_station_name, end_station_id, end_lat, and end_lng.
-- Removed rows containing NULL geographic and station-related values.

/* =========================================================
   REMOVE DUPLICATES & NULL GEOGRAPHIC VALUES
========================================================= */

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean` AS

SELECT DISTINCT *
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data`
WHERE end_lat IS NOT NULL;

/* =========================================================
   DATA TYPE VALIDATION
========================================================= */

-- Validate latitude and longitude numeric data types

SELECT COUNT(*)
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean`
WHERE SAFE_CAST(start_lat AS FLOAT64) IS NULL
   OR SAFE_CAST(start_lng AS FLOAT64) IS NULL;


/* =========================================================
   REMOVE INVALID RIDE DURATIONS
========================================================= */

-- Remove rides shorter than 1 minute
-- and longer than 24 hours

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean_v2` AS

SELECT *
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean`
WHERE TIMESTAMP_DIFF(ended_at, started_at, MINUTE)
BETWEEN 1 AND 1440;

-- Validate membership categories

SELECT DISTINCT member_casual
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean_v2`;


/* =========================================================
   STEP 2 — DATA CLEANING (2019 DATA)
========================================================= */

-- Check for NULL values

SELECT
    COUNTIF(trip_id IS NULL) AS missing_trip_id,
    COUNTIF(start_time IS NULL) AS missing_start_time,
    COUNTIF(end_time IS NULL) AS missing_end_time,
    COUNTIF(bikeid IS NULL) AS missing_bike_id,
    COUNTIF(tripduration IS NULL) AS missing_tripduration,
    COUNTIF(from_station_id IS NULL) AS missing_from_station_id,
    COUNTIF(to_station_name IS NULL) AS missing_to_station_name,
    COUNTIF(to_station_id IS NULL) AS missing_to_station_id,
    COUNTIF(usertype IS NULL) AS missing_usertype,
    COUNTIF(gender IS NULL) AS missing_gender,
    COUNTIF(birthyear IS NULL) AS missing_birthyear,
    COUNTIF(from_station_name IS NULL) AS missing_from_station_name
FROM `peak-sunset-464115-p2.Cyclistics_project.2019_data`;

-- Observation:
-- NULL values were identified in gender and birthyear columns.
-- These fields were not required for the analysis.

/* =========================================================
   DATA TYPE VALIDATION
========================================================= */

-- Validate numeric data types

SELECT *
FROM `peak-sunset-464115-p2.Cyclistics_project.2019_data`
WHERE SAFE_CAST(from_station_id AS INT64) IS NULL
   OR SAFE_CAST(to_station_id AS INT64) IS NULL
   OR SAFE_CAST(tripduration AS FLOAT64) IS NULL;


/* =========================================================
   REMOVE INVALID TRIP DURATIONS
========================================================= */

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.2019_data_clean_v2` AS

SELECT *
FROM `peak-sunset-464115-p2.Cyclistics_project.2019_data`
WHERE tripduration BETWEEN 60 AND 86400;


/* =========================================================
   STEP 3 — DATA TRANSFORMATION & MERGING
========================================================= */

-- Standardize 2020 dataset structure

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean_v3` AS

SELECT
    rideable_type,
    start_lat,
    start_lng,
    end_lat,
    end_lng,
    ride_id AS trip_id,
    started_at AS start_time,
    ended_at AS end_time,
    start_station_name AS from_station_name,
    start_station_id AS from_station_id,
    end_station_name AS to_station_name,
    end_station_id AS to_station_id,
    TIMESTAMP_DIFF(ended_at, started_at, MINUTE) AS tripduration
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean_v2`;

-- Standardize 2019 dataset structure

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.2019_data_clean_v3` AS

SELECT
    CAST(trip_id AS STRING) AS trip_id,
    start_time,
    end_time,
    from_station_id,
    from_station_name,
    to_station_id,
    to_station_name,
    CASE
        WHEN usertype = 'Subscriber' THEN 'member'
        WHEN usertype = 'Customer' THEN 'casual'
    END AS member_casual,
    tripduration
FROM `peak-sunset-464115-p2.Cyclistics_project.2019_data_clean_v2`;

-- Merge 2019 and 2020 datasets

CREATE OR REPLACE TABLE `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean` AS

-- 2019 data
SELECT
    trip_id,
    start_time,
    end_time,
    from_station_id,
    from_station_name,
    to_station_id,
    to_station_name,
    member_casual,
    tripduration / 60 AS ride_length_min
FROM `peak-sunset-464115-p2.Cyclistics_project.2019_data_clean_v3`

UNION ALL

-- 2020 data
SELECT
    trip_id,
    start_time,
    end_time,
    from_station_id,
    from_station_name,
    to_station_id,
    to_station_name,
    member_casual,
    tripduration AS ride_length_min
FROM `peak-sunset-464115-p2.Cyclistics_project.2020_data_clean_v3`;

/* =========================================================
   STEP 4 — EXPLORATORY DATA ANALYSIS
========================================================= */

-- Compare overall usage between members and casual riders

SELECT
    member_casual,
    COUNT(trip_id) AS total_rides,
    MIN(ride_length_min) AS min_ride_length,
    MAX(ride_length_min) AS max_ride_length,
    AVG(ride_length_min) AS avg_ride_length
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
GROUP BY member_casual;

-- Key Insights:
-- Members take significantly more rides than casual riders, indicating stronger engagement and retention.
-- Casual riders have much longer average ride durations, suggesting leisure-oriented usage patterns.


-- Analyze day-of-week usage patterns

SELECT
    member_casual,
    FORMAT_TIMESTAMP('%A', start_time) AS day_of_week,
    COUNT(trip_id) AS total_rides,
    ROUND(AVG(ride_length_min), 2) AS avg_ride_length
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
GROUP BY member_casual, day_of_week
ORDER BY member_casual, total_rides DESC;

-- Key Insights:
-- Casual riders show strong weekend usage patterns, while annual members ride more frequently during weekdays.
-- This suggests casual riders primarily use bikes for leisure, whereas members use bikes for commuting and routine travel.


-- Analyze hourly ride distribution

SELECT
    member_casual,
    EXTRACT(HOUR FROM start_time) AS hour_of_day,
    COUNT(trip_id) AS ride_count
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
GROUP BY member_casual, hour_of_day
ORDER BY hour_of_day;

-- Key Insights:
-- Members show peak activity during commute hours (8–9 AM and 5–6 PM), indicating work-related usage.
-- Casual riders are more active during afternoons and weekends, supporting recreational and leisure riding behavior.


-- Ride duration quartiles

-- Analyze ride duration distribution using quartiles

SELECT
    member_casual,
    APPROX_QUANTILES(ride_length_min, 4) AS duration_quartiles
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
GROUP BY member_casual;

-- Key Insights:
-- Casual riders have significantly longer and more variable ride durations.
-- Members exhibit shorter and more consistent ride durations, indicating routine commuting behavior.


-- Monthly ride duration trends

-- Analyze monthly ride duration trends

SELECT
    member_casual,
    FORMAT_TIMESTAMP('%B', start_time) AS month,
    ROUND(AVG(ride_length_min), 2) AS avg_ride_duration
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
GROUP BY member_casual, month;

-- Key Insights:
-- Casual riders consistently take longer rides across all months.
-- Ride duration gradually increases toward spring months, indicating potential opportunities for seasonal marketing campaigns.


-- Top start stations used by casual riders

-- Identify top start stations used by casual riders

SELECT
    from_station_name,
    COUNT(trip_id) AS total_rides
FROM `peak-sunset-464115-p2.Cyclistics_project.all_trips_clean`
WHERE member_casual = 'casual'
GROUP BY from_station_name
ORDER BY total_rides DESC
LIMIT 10;

-- Key Insights:
-- Certain stations attract high volumes of casual riders, making them strong candidates for targeted marketing campaigns and membership conversion promotions.

/* =========================================================
   END OF ANALYSIS
========================================================= */
