USE airbnb;
GO

IF OBJECT_ID('dbo.DataQualityLog','U') IS NOT NULL
    DROP TABLE dbo.DataQualityLog;

CREATE TABLE dbo.DataQualityLog (
    step_no        INT,
    stage          VARCHAR(100),
    rows_remaining INT,
    rows_removed   INT,
    reason         VARCHAR(200)
);

INSERT INTO dbo.DataQualityLog
SELECT 1, 'Raw listings imported', COUNT(*), 0, 'Original import'
FROM dbo.Listings;

INSERT INTO dbo.DataQualityLog
SELECT 2, 'Valid price listings', COUNT(*),
       (SELECT COUNT(*) FROM dbo.Listings) - COUNT(*),
       'Invalid or non-positive prices removed'
FROM dbo.vw_AirbnbAnalytics;

INSERT INTO dbo.DataQualityLog
SELECT 3, 'Normal-price listings (modeling population)', COUNT(*),
       (SELECT COUNT(*) FROM dbo.vw_AirbnbAnalytics) - COUNT(*),
       'Above city 99th-percentile price excluded'
FROM dbo.vw_AirbnbAnalytics
WHERE price_category = 'Normal';
GO

INSERT INTO dbo.DataQualityLog
SELECT 4, 'Final segmented table', COUNT(*), 0, 'Loaded to AirbnbFinal'
FROM dbo.AirbnbFinal;

SELECT * FROM dbo.DataQualityLog ORDER BY step_no;